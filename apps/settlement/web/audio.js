// Audio starts on a player gesture. All buffers are local and loaded on demand.
(() => {
  const root = new URL('audio/', document.currentScript.src);
  const effects = {
    build: .32, path: .3, bridge: .28, clear: .26, cut: .27, remove: .26,
    invalid: .16, unlock: .28, season: .20, letter: .24, trade: .22, warning: .22,
    door: .21, deck: .22, repair: .24, find: .24, charter: .22,
    tech: .20, people: .19, almanac: .20, map: .18, follow: .13, gate: .19,
  };
  const beds = {
    birds: .10, shore: .12, rain: .12, fire: .08, wind: .10,
    cave: .11, river: .10, night: .08,
  };
  const buffers = new Map(), lastEffect = new Map();
  const syllableDuration = .12;
  let context, master, speech, muted = false, wanted, current, voices = 0, pending = 0;
  let revision = 0;

  function buffer(name) {
    if (!buffers.has(name)) {
      const loading = fetch(new URL(name + '.ogg', root))
        .then(response => {
          if (!response.ok) throw Error('Audio unavailable');
          return response.arrayBuffer();
        })
        .then(data => context.decodeAudioData(data));
      buffers.set(name, loading);
    }
    return buffers.get(name);
  }

  async function refreshBed() {
    const request = ++revision;
    const next = document.hidden || muted ? null : wanted;
    if (!context || context.state !== 'running' || current?.name === next) return;
    if (!next && !current) return;
    try {
      const track = next ? await buffer(next) : null;
      if (request !== revision) return;
      const now = context.currentTime;
      if (current) {
        const volume = current.gain.gain;
        const from = volume.value;
        volume.cancelScheduledValues(now);
        volume.setValueAtTime(from, now);
        volume.linearRampToValueAtTime(0, now + .45);
        current.source.stop(now + .46);
        current = null;
      }
      if (track) {
        const source = context.createBufferSource(), gain = context.createGain();
        source.buffer = track;
        source.loop = true;
        source.connect(gain).connect(master);
        gain.gain.setValueAtTime(0, now);
        gain.gain.linearRampToValueAtTime(beds[next], now + .45);
        source.onended = () => { source.disconnect(); gain.disconnect(); };
        source.start();
        current = {name: next, source, gain};
      }
    } catch (_) { /* optional background audio */ }
  }

  function unlock() {
    if (document.hidden || muted) return;
    try {
      if (!context) {
        context = new AudioContext();
        master = context.createGain();
        master.gain.value = 0.75;
        master.connect(context.destination);
        buffer('speech').then(track => { speech = track; }).catch(() => {});
      }
      if (context.state !== 'running') context.resume().then(refreshBed).catch(() => {});
      else if (!current) refreshBed();
    } catch (_) { /* browsers may disable playback */ }
  }
  document.addEventListener('pointerdown', unlock, {capture: true});
  document.addEventListener('keydown', unlock, {capture: true});
  document.addEventListener('visibilitychange', refreshBed);

  function speak(tone) {
    if (!Number.isInteger(tone) || tone < 0 || tone >= 12 || !speech || muted ||
        document.hidden || context?.state !== 'running' || voices + pending >= 5) return;
    const now = context.currentTime;
    if (now - (lastEffect.get('speech') ?? -1) < .08) return;
    lastEffect.set('speech', now);
    const source = context.createBufferSource(), level = context.createGain();
    source.buffer = speech;
    level.gain.value = .105;
    source.connect(level).connect(master);
    voices++;
    source.onended = () => { voices--; source.disconnect(); level.disconnect(); };
    source.start(now, tone * syllableDuration, syllableDuration);
  }

  globalThis.settlementAudio = {
    mute(value) {
      muted = value;
      if (master) master.gain.value = muted ? 0 : .75;
      refreshBed();
    },
    async play(name) {
      if (name.startsWith('speech/')) {
        speak(Number(name.slice('speech/'.length)));
        return;
      }
      if (name.startsWith('ambience/')) {
        const bed = name.slice('ambience/'.length);
        wanted = Object.hasOwn(beds, bed) ? bed : null;
        refreshBed();
        return;
      }
      if (!Object.hasOwn(effects, name) || muted || document.hidden) return;
      if (!context || context.state !== 'running') unlock();
      if (!context || voices + pending >= 5) return;
      const trigger = context.currentTime;
      if (trigger - (lastEffect.get(name) ?? -1) < .10) return;
      lastEffect.set(name, trigger);
      pending++;
      try {
        const track = await buffer(name);
        if (context.state !== 'running' || muted || document.hidden) return;
        const source = context.createBufferSource(), gain = context.createGain();
        source.buffer = track;
        gain.gain.value = effects[name];
        source.connect(gain).connect(master);
        voices++;
        source.onended = () => { voices--; source.disconnect(); gain.disconnect(); };
        source.start();
      } catch (_) {
        // A failed load never interrupts a game action.
      } finally {
        pending--;
      }
    },
  };
})();
