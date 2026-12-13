// Browser capabilities only. Landscape rules and saved-world validation live in Dart.
(() => {
  const key = 'roag.settlement.landscape.v1';
  let stopWatching;
  // repeated resident field names dominate regional saves; dictionary packing
  // retains localStorage's single-key atomic write and keeps exports ordinary JSON.
  const {packRegion, unpackRegion} = settlementSaveCodec;
  let saveGeneration = 0, packWorker, packTimeout, workerFailed = false, activePack, queuedPack;
  const workerURL = typeof Worker === 'function'
    ? new URL('save_worker.js', document.currentScript?.src || window.location.href) : null;
  function completePack(task, packed) {
    try {
      if (task.id !== saveGeneration) { task.resolve(false); return; }
      localStorage.setItem(key, packed);
      task.resolve(true);
    } catch (error) { task.reject(error); }
  }
  function failPack(task, error) {
    if (task.id !== saveGeneration) task.resolve(false);
    else task.reject(error);
  }
  function startPack(task) {
    if (task.id !== saveGeneration) {
      task.resolve(false); advancePack(); return;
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
            else completePack(current, data.packed);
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
      task.resolve(false); return;
    }
    try { completePack(task, packRegion(task.text)); } catch(error) {failPack(task, error);}
  }
  function advancePack() {
    clearTimeout(packTimeout);
    activePack = null;
    if (queuedPack) {const next = queuedPack; queuedPack = null; startPack(next);}
  }
  window.settlementPlatform = {
    buildUsage() { return localStorage.getItem(key + '.build-usage') || '{}'; },
    saveBuildUsage(value) { localStorage.setItem(key + '.build-usage', value); },
    showLoading() { window.settlementLoading?.start(); },
    loadingProgress(value) { window.settlementLoading?.update(value); },
    hideLoading() {
      window.settlementLoading?.finish();
      document.getElementById('loading')?.remove();
    },
    watchActivity(callback) {
      stopWatching?.();
      const desktop=window.settlementDesktop;
      const update=()=>callback(!document.hidden && document.hasFocus() && (desktop?.matches ?? true));
      desktop?.addEventListener('change',update);
      const leaving=()=>callback(false);
      window.addEventListener('blur',update);window.addEventListener('focus',update);
      document.addEventListener('visibilitychange',update);
      window.addEventListener('pagehide',leaving);
      stopWatching=()=>{
        desktop?.removeEventListener('change',update);
        window.removeEventListener('blur',update);window.removeEventListener('focus',update);
        document.removeEventListener('visibilitychange',update);window.removeEventListener('pagehide',leaving);
      };
      update();
    },
    unwatchActivity() { stopWatching?.();stopWatching=null; },
    load() { return unpackRegion(localStorage.getItem(key) || ''); },
    restore() { return unpackRegion(localStorage.getItem(key) || '', true); },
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
    backupRecovery() {
      const original = localStorage.getItem(key);
      if (!original) throw new Error('Missing recovery source.');
      const base = key + '.before-recovery-v1';
      for (let i = 1; ; i++) {
        const slot = i === 1 ? base : base + '.' + i;
        const prior = localStorage.getItem(slot);
        if (prior === original) return;
        if (prior === null) return localStorage.setItem(slot, original);
      }
    },
    backupLiving(text) {
      const backup = key + '.before-living-v4';
      if (localStorage.getItem(backup) === null) localStorage.setItem(backup, text);
    },
    save(text) { ++saveGeneration; localStorage.setItem(key, packRegion(text)); },
    saveAsync(text) {
      const id = ++saveGeneration;
      return new Promise((resolve, reject) => {
        const task = {id, text, resolve, reject};
        if (activePack) {
          queuedPack?.resolve(false);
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
    mute(value) { globalThis.settlementAudio?.mute(value); },
    sound(kind) { globalThis.settlementAudio?.play(kind); }
  };
  document.addEventListener('contextmenu', e => e.preventDefault());
})();
