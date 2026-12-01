// Install with T3 preview_evaluate on a disposable, focused ?profile=1 tab.
// Records timings and counts only; never exports landscape or resident data.
(() => {
  if (window.roagLiveProfile) throw Error('Live profiler is already installed.');
  const stats = values => {
    if (!values.length) return {count: 0};
    const a = [...values].sort((x, y) => x - y);
    return {count: a.length, mean: a.reduce((x, y) => x + y, 0) / a.length,
      p50: a[Math.floor(a.length * .5)], p95: a[Math.floor(a.length * .95)], max: a.at(-1)};
  };
  const metadata = () => {
    const r = JSON.parse(window.settlementPlatform.load());
    const t = r.towns.find(t => t.site === r.active), c = t.colony.colony;
    const villages = (r.frontier?.finds || []).filter(f => f.kind === 'village');
    return {width: t.colony.width, height: t.colony.height,
      population: c.residents.length, speed: c.speed, clock: c.clock,
      towns: r.towns.length, introductionVisible: !!window.settlementMetrics?.introductionVisible, discoveryVisible: !!window.settlementMetrics?.discoveryVisible, villages: villages.length,
      visitedVillages: villages.filter(f => f.claimedAt != null).length};
  };
  let sampling = false;
  window.roagLiveProfile = Object.freeze({
    metadata,
    async sample(label, milliseconds = 20000) {
      if (!Number.isFinite(milliseconds) || milliseconds < 1000 || milliseconds > 60000)
        throw Error('Sample duration must be 1000–60000 ms.');
      if (!window.settlementMetrics || document.hidden || !document.hasFocus())
        throw Error('Sampling requires visible, focused ?profile=1 game.');
      if (sampling) throw Error('A sample is already running.');
      const meta = metadata(), start = structuredClone(window.settlementMetrics);
      sampling = true;
      const frames = [], longTasks = [], longTaskEvents = [], metricEvents = [], heaps = [], saves = [], reports = [];
      let lastBuilds = start.terrainViewBuilds;
      let focusLost = 0, hidden = 0, mutations = 0, raf, previous = null, maxBacklog = 0;
      const platform = window.settlementPlatform, save = platform.save, report = platform.reportMetrics;
      platform.save = function (text) {
        const at = performance.now();
        try { return save.call(this, text); }
        finally { saves.push({elapsedMs: at - startedAt, ms: performance.now() - at, characters: text.length}); }
      };
      platform.reportMetrics = function (text) {
        const at = performance.now();
        try { return report.call(this, text); }
        finally {
          reports.push(performance.now() - at);
          const m = window.settlementMetrics;
          if (m.terrainViewBuilds !== lastBuilds) {
            metricEvents.push({elapsedMs: performance.now() - startedAt, clock: m.clock,
              terrainViewBuilds: m.terrainViewBuilds, modelCalls: m.modelCalls});
            lastBuilds = m.terrainViewBuilds;
          }
        }
      };
      const lostFocus = () => { focusLost++; };
      const visibility = () => { if (document.hidden) hidden++; };
      window.addEventListener('blur', lostFocus);
      document.addEventListener('visibilitychange', visibility);
      const mutationObserver = new MutationObserver(records => { mutations += records.length; });
      mutationObserver.observe(document.body, {subtree: true, childList: true, attributes: true, characterData: true});
      const observer = PerformanceObserver.supportedEntryTypes.includes('longtask')
        ? new PerformanceObserver(list => { for (const e of list.getEntries()) {
          longTasks.push(e.duration);
          longTaskEvents.push({elapsedMs: e.startTime - startedAt, durationMs: e.duration});
        } }) : null;
      observer?.observe({type: 'longtask'});
      const longAnimationFrames = [];
      const animationObserver = PerformanceObserver.supportedEntryTypes.includes('long-animation-frame')
        ? new PerformanceObserver(list => {
          for (const frame of list.getEntries()) {
            longAnimationFrames.push({
              elapsedMs: frame.startTime - startedAt,
              durationMs: frame.duration,
              blockingMs: frame.blockingDuration,
              renderMs: frame.renderStart ? frame.startTime + frame.duration - frame.renderStart : null,
              inputMs: frame.firstUIEventTimestamp ? frame.firstUIEventTimestamp - startedAt : null,
            });
          }
        }) : null;
      animationObserver?.observe({type: 'long-animation-frame'});
      const memory = () => {
        if (performance.memory) heaps.push(performance.memory.usedJSHeapSize);
        maxBacklog = Math.max(maxBacklog, window.settlementMetrics.planningBacklog);
      };
      memory();
      const timer = setInterval(memory, 500);
      const tick = now => {
        if (previous !== null) frames.push(now - previous);
        previous = now; raf = requestAnimationFrame(tick);
      };
      const startedAt = performance.now();
      raf = requestAnimationFrame(tick);
      try { await new Promise(resolve => setTimeout(resolve, milliseconds)); }
      finally {
        cancelAnimationFrame(raf); clearInterval(timer);
        platform.save = save; platform.reportMetrics = report;
        observer?.disconnect(); animationObserver?.disconnect(); mutationObserver.disconnect();
        window.removeEventListener('blur', lostFocus);
        document.removeEventListener('visibilitychange', visibility);
        sampling = false;
      }
      const elapsedMs = performance.now() - startedAt, end = structuredClone(window.settlementMetrics);
      const calls = end.modelCalls - start.modelCalls, delta = {};
      for (const key of ['standingSlotRefreshes', 'modelCalls', 'worldRenders', 'coveredRenders', 'objectViewportBuilds', 'terrainViewBuilds', 'terrainViewHits',
        'routeSearches', 'expansions', 'fieldsBuilt', 'cacheHits', 'cacheEvictions', 'planned', 'discardedPlans', 'hazardTicks',
        'activeModelUs', 'backgroundModelUs', 'tradeUs', 'regionalSchedulingUs'])
        delta[key] = key in end && key in start ? end[key] - start[key] : null;
      const advancedSeconds = end.clock - start.clock;
      const components = {};
      for (const [name, counter] of Object.entries(end.timings || {})) {
        const before = start.timings?.[name] || {calls:0,totalUs:0};
        const calls = counter.calls - before.calls, totalUs = counter.totalUs - before.totalUs;
        components[name] = {calls,totalUs,meanUs:calls?totalUs/calls:null,
          lifetimeMaxUs:counter.maxUs,lastUs:counter.lastUs};
      }
      const valid = !focusLost && !hidden && document.hasFocus() && !document.hidden &&
        ((meta.speed === 0 || meta.introductionVisible || meta.discoveryVisible) ? advancedSeconds === 0 : advancedSeconds > 0);
      return {label, metadata: meta, elapsedMs, advancedSeconds, valid, focusLost, hidden, maxBacklog, components,
        viewport: {width: innerWidth, height: innerHeight, dpr: devicePixelRatio},
        frameMs: stats(frames), framesOver33ms: frames.filter(x => x > 33.4).length,
        framesOver50ms: frames.filter(x => x > 50).length,
        longTaskMs: stats(longTasks), longTaskTotalMs: longTasks.reduce((a, b) => a + b, 0),
        longTaskEvents, metricEvents,
        longAnimationFrames: animationObserver ? longAnimationFrames : null,
        modelUs: stats(calls ? end.modelMicros.slice(-calls) : []),
        presentationUs: stats(calls ? end.presentationMicros.slice(-calls) : []),
        timingWindowTruncated: calls > end.modelMicros.length,
        saveBridgeMs: stats(saves.map(s => s.ms)), saveCharacters: saves.map(s => s.characters),
        saveEvents: saves,
        metricsBridgeMs: stats(reports), semanticsMutationRecords: mutations,
        heapBytes: heaps.length ? {start: heaps[0], end: heaps.at(-1), min: Math.min(...heaps), max: Math.max(...heaps),
          decreases: heaps.slice(1).filter((x, i) => x < heaps[i]).length} : null,
        delta, end: Object.fromEntries(Object.entries(end).filter(([k]) => !k.endsWith('Micros')))};
    },
  });
})();
