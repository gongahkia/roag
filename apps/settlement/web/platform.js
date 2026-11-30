// Browser capabilities only. Landscape rules and saved-world validation live in Dart.
(() => {
  const key = 'roag.settlement.landscape.v1';
  let context, muted = false, stopWatching;
  // repeated resident field names dominate regional saves; dictionary packing
  // retains localStorage's single-key atomic write and keeps exports ordinary JSON.
  const {packRegion, unpackRegion} = settlementSaveCodec;
  let saveGeneration = 0, packWorker, packTimeout, workerFailed = false, activePack, queuedPack;
  const asyncSaveStats = {submitted:0, packed:0, committed:0, superseded:0, fallback:0,
    workerPackMs:0, mainCommitMs:0, roundtripMs:0};
  const workerURL = typeof Worker === 'function'
    ? new URL('save_worker.js', document.currentScript?.src || window.location.href) : null;
  function completePack(task, packed, packMs = 0) {
    try {
      if (task.id !== saveGeneration) { asyncSaveStats.superseded++; task.resolve(false); return; }
      const start = performance.now();
      localStorage.setItem(key, packed);
      asyncSaveStats.mainCommitMs += performance.now() - start;
      asyncSaveStats.workerPackMs += packMs;
      asyncSaveStats.roundtripMs += performance.now() - task.started;
      asyncSaveStats.committed++;
      task.resolve(true);
    } catch (error) { task.reject(error); }
  }
  function failPack(task, error) {
    if (task.id !== saveGeneration) { asyncSaveStats.superseded++; task.resolve(false); }
    else task.reject(error);
  }
  function startPack(task) {
    if (task.id !== saveGeneration) {
      asyncSaveStats.superseded++; task.resolve(false); advancePack(); return;
    }
    activePack = task;
    if (!workerFailed && workerURL) {
      try {
        if (!packWorker) {
          packWorker = new Worker(workerURL);
          packWorker.onmessage = ({data}) => {
            const current = activePack;
            if (!current || data.id !== current.id) return;
            if (data.error) failPack(current, Error('Save packing failed.'));
            else { asyncSaveStats.packed++; completePack(current, data.packed, data.packMs); }
            advancePack();
          };
          packWorker.onerror = (event) => {
            event?.preventDefault?.();
            workerFailed = true; packWorker.terminate(); packWorker = null;
            const current = activePack;
            if (current) fallbackPack(current);
            advancePack();
          };
        }
        packWorker.onmessageerror = packWorker.onerror;
        packWorker.postMessage({id:task.id, text:task.text});
        packTimeout = setTimeout(() => packWorker?.onerror(), 10000);
        return;
      } catch (_) { workerFailed = true; packWorker?.terminate(); packWorker = null; }
    }
    fallbackPack(task);
    advancePack();
  }
  function fallbackPack(task) {
    if (task.id !== saveGeneration) {
      asyncSaveStats.superseded++; task.resolve(false); return;
    }
    asyncSaveStats.fallback++;
    try { completePack(task, packRegion(task.text)); } catch(error) {failPack(task, error);}
  }
  function advancePack() {
    clearTimeout(packTimeout);
    activePack = null;
    if (queuedPack) {const next = queuedPack; queuedPack = null; startPack(next);}
  }
  window.settlementPlatform = {
    registerDebug(read, command) {
      ++saveGeneration;
      window.settlementDebug = Object.freeze({
        snapshot: () => JSON.parse(read()),
        command: value => JSON.parse(command(JSON.stringify(value))),
      });
    },
    unregisterDebug() { delete window.settlementDebug; },
    reportMetrics(text) { window.settlementMetrics = {...JSON.parse(text), asyncSave: {...asyncSaveStats}}; },
    showLoading() { window.settlementLoading?.start(); },
    loadingProgress(value) { window.settlementLoading?.update(value); },
    hideLoading() {
      window.settlementLoading?.finish();
      document.getElementById('loading')?.remove();
    },
    watchActivity(callback) {
      stopWatching?.();
      const update=()=>callback(!document.hidden && document.hasFocus());
      const leaving=()=>callback(false);
      window.addEventListener('blur',update);window.addEventListener('focus',update);
      document.addEventListener('visibilitychange',update);
      window.addEventListener('pagehide',leaving);
      stopWatching=()=>{window.removeEventListener('blur',update);window.removeEventListener('focus',update);document.removeEventListener('visibilitychange',update);window.removeEventListener('pagehide',leaving);};
      update();
    },
    unwatchActivity() { stopWatching?.();stopWatching=null; },
    load() { return unpackRegion(localStorage.getItem(key) || ''); },
    backupLegacy(text) {
      const backup = key + '.before-colony-v3';
      if (localStorage.getItem(backup) === null) localStorage.setItem(backup, text);
    },
    backupIncidents(text) {
      const backup = key + '.before-incidents-v5';
      if (localStorage.getItem(backup) === null) localStorage.setItem(backup, text);
    },
    backupStories(text) {
      const backup = key + '.before-stories-v6';
      if (localStorage.getItem(backup) === null) localStorage.setItem(backup, text);
    },
    backupRegion(text) {
      const backup = key + '.before-region-v7';
      if (localStorage.getItem(backup) === null) localStorage.setItem(backup, text);
    },
    backupDiscoveries(text) {
      const backup = key + '.before-discoveries-v1';
      if (localStorage.getItem(backup) === null) localStorage.setItem(backup, localStorage.getItem(key) ?? text);
    },
    backupLiving(text) {
      const backup = key + '.before-living-v4';
      if (localStorage.getItem(backup) === null) localStorage.setItem(backup, text);
    },
    save(text) { ++saveGeneration; localStorage.setItem(key, packRegion(text)); },
    saveAsync(text) {
      const id = ++saveGeneration;
      asyncSaveStats.submitted++;
      return new Promise((resolve, reject) => {
        const task = {id, text, resolve, reject, started:performance.now()};
        if (activePack) {
          if (queuedPack) { asyncSaveStats.superseded++; queuedPack.resolve(false); }
          queuedPack = task;
        } else startPack(task);
      });
    },
    exportFile(text) {
      const url = URL.createObjectURL(new Blob([text], {type:'application/json'}));
      const a = document.createElement('a');
      a.href = url; a.download = 'roag-landscape.json'; a.click();
      setTimeout(() => URL.revokeObjectURL(url), 1000);
    },
    importFile() {
      return new Promise((resolve, reject) => {
        const input = document.createElement('input');
        input.type = 'file'; input.accept = '.json,application/json';
        input.onchange = async () => {
          const file = input.files[0];
          if (!file) return resolve('');
          if (file.size > 16000000) return reject(Error('File exceeds the 16 MB regional import limit.'));
          try { resolve(await file.text()); } catch(e) { reject(e); }
        };
        input.oncancel = () => resolve('');
        input.click();
      });
    },
    mute(value) { muted = value; },
    sound(kind) {
      if (muted) return;
      try {
        context ||= new AudioContext();
        context.resume();
        const t = context.currentTime;
        if (kind === 'unlock') {
          for (const [i, frequency] of [659.25, 987.77, 1318.51].entries()) {
            const voice = context.createOscillator(), volume = context.createGain();
            const start = t + i * .065;
            voice.type = 'triangle';
            voice.frequency.setValueAtTime(frequency, start);
            volume.gain.setValueAtTime(.0001, start);
            volume.gain.exponentialRampToValueAtTime(.045, start + .008);
            volume.gain.exponentialRampToValueAtTime(.0001, start + .24);
            voice.connect(volume).connect(context.destination);
            voice.start(start); voice.stop(start + .25);
          }
          return;
        }
        const osc = context.createOscillator(), gain = context.createGain();
        const notes = {place:[440,660], path:[280,420], remove:[230,110], invalid:[130,100], undo:[320,260]};
        const pair = notes[kind] || notes.place;
        osc.type = 'triangle'; osc.frequency.setValueAtTime(pair[0], t);
        osc.frequency.exponentialRampToValueAtTime(pair[1], t + .065);
        gain.gain.setValueAtTime(.0001,t); gain.gain.linearRampToValueAtTime(.035,t+.008);
        gain.gain.exponentialRampToValueAtTime(.0001,t+.11);
        osc.connect(gain).connect(context.destination); osc.start(t); osc.stop(t+.12);
      } catch (_) { /* audio is optional; never block a landscape edit */ }
    }
  };
  document.addEventListener('contextmenu', e => e.preventDefault());
})();
