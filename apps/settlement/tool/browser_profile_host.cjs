const fs = require('node:fs');
const os = require('node:os');

function hostSnapshot() {
  try {
    const mem = Object.fromEntries(
      fs.readFileSync('/proc/meminfo', 'utf8').trim().split('\n').map(line => {
        const [key, value] = line.split(':');
        return [key, Number(value.trim().split(/\s+/)[0])];
      }),
    );
    const pressure = {};
    for (const resource of ['cpu', 'memory', 'io']) {
      const lines = fs.readFileSync('/proc/pressure/' + resource, 'utf8').trim().split('\n');
      pressure[resource] = Object.fromEntries(lines.map(line => {
        const [kind, ...fields] = line.split(/\s+/);
        return [kind, Object.fromEntries(fields.map(field => {
          const [key, value] = field.split('=');
          return [key, Number(value)];
        }))];
      }));
    }
    return {
      timestamp: Date.now(),
      memKiB: {total: mem.MemTotal, available: mem.MemAvailable, swapUsed: mem.SwapTotal - mem.SwapFree},
      loadAverage: os.loadavg(),
      pressure,
    };
  } catch {
    return null;
  }
}

function stallPercent(before, after) {
  const elapsedUs = ((after?.timestamp ?? 0) - (before?.timestamp ?? 0)) * 1000;
  if (!before || !after || elapsedUs <= 0) return {};
  const result = {};
  for (const resource of ['cpu', 'memory', 'io']) {
    for (const kind of ['some', 'full']) {
      const start = before.pressure[resource]?.[kind]?.total;
      const end = after.pressure[resource]?.[kind]?.total;
      if (start !== undefined && end !== undefined) {
        result[resource + '_' + kind] = (end - start) * 100 / elapsedUs;
      }
    }
  }
  return result;
}

async function browserProcesses(cdp) {
  const {processInfo} = await cdp.send('SystemInfo.getProcessInfo');
  return processInfo.map(process => {
    let pssKiB = null, swapPssKiB = null, anonymousPssKiB = null;
    try {
      const memory = fs.readFileSync(`/proc/${process.id}/smaps_rollup`, 'utf8');
      const readKiB = name => {
        const match = memory.match(new RegExp(`^${name}:\\s+(\\d+)`, 'm'));
        return match ? Number(match[1]) : null;
      };
      pssKiB = readKiB('Pss');
      swapPssKiB = readKiB('SwapPss');
      anonymousPssKiB = readKiB('Pss_Anon');
    } catch {
      // The process can exit between CDP enumeration and the kernel read.
    }
    return {...process, pssKiB, swapPssKiB, anonymousPssKiB};
  });
}

module.exports = {hostSnapshot, stallPercent, browserProcesses};
