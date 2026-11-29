// illustrative terrain only; cosmetic randomness never reads the region or its RNG.
(() => {
  const columns = 20, rows = 10, patch = 24;
  const palette = ['#526b45', '#2d513d', '#6e7765', '#3c6874', '#9a895b'];
  const names = ['grass0', 'oak', 'atlas-hills', 'water', 'atlas-desert'];
  let overlay, canvas, context, order, terrain, revealed = 0, timer, progress = 0;
  let atlas, frames;
  const reduced = window.matchMedia('(prefers-reduced-motion: reduce)');

  function draw() {
    if (!context) return;
    context.clearRect(0, 0, canvas.width, canvas.height);
    context.imageSmoothingEnabled = false;
    for (let i = 0; i < columns * rows; i++) {
      const x = (i % columns) * patch, y = Math.floor(i / columns) * patch;
      context.fillStyle = '#24372b';
      context.fillRect(x, y, patch - 1, patch - 1);
    }
    for (const cell of order.slice(0, revealed)) {
      const x = (cell % columns) * patch, y = Math.floor(cell / columns) * patch;
      const kind = terrain[cell], rect = frames?.[names[kind]];
      context.fillStyle = palette[kind];
      context.fillRect(x, y, patch - 1, patch - 1);
      if (atlas && rect) {
        // each symbol keeps its native 12×12 source footprint inside a broad patch.
        context.globalAlpha = .4;
        context.drawImage(atlas, ...rect, x + 6, y + 6, rect[2], rect[3]);
        context.globalAlpha = 1;
      }
    }
  }

  function stop() { clearInterval(timer); timer = undefined; }
  function start() {
    if (overlay?.isConnected) return;
    overlay = document.getElementById('loading') || document.createElement('div');
    overlay.id = 'loading';
    overlay.setAttribute('aria-labelledby', 'loading-title');
    overlay.setAttribute('aria-busy', 'true');
    overlay.innerHTML = '<section class="landscape-loading"><h1 id="loading-title">Building your landscape</h1><canvas width="480" height="240" aria-label="An illustrative patchwork landscape"></canvas><div class="loading-status"><span id="loading-stage" role="status">Opening landscape…</span><span id="loading-percent" aria-hidden="true"></span></div><progress id="loading-progress" max="1" aria-label="Terrain preparation" hidden></progress><p>An illustrative region. Unexplored places stay hidden.</p></section>';
    if (!overlay.isConnected) document.body.append(overlay);
    canvas = overlay.querySelector('canvas');
    context = canvas.getContext('2d');
    order = Array.from({length: columns * rows}, (_, i) => i);
    for (let i = order.length - 1; i > 0; i--) {
      const j = Math.floor(Math.random() * (i + 1));
      [order[i], order[j]] = [order[j], order[i]];
    }
    const phase = Math.random() * Math.PI * 2;
    terrain = order.map((_, i) => {
      const x = i % columns, y = Math.floor(i / columns);
      if (Math.abs(x - (10 + Math.sin(y * .5 + phase) * 3)) < 1.3) return 3;
      if (x > 14 && y < 5) return 2;
      if (x < 5 && y > 6) return 4;
      return (Math.sin(x * .6 + phase) + Math.cos(y * .8)) > .4 ? 1 : 0;
    });
    revealed = reduced.matches ? 40 : 8;
    progress = 0;
    draw();
    if (!reduced.matches) timer = setInterval(() => {
      if (document.hidden) return;
      revealed = Math.min(40, revealed + 3);
      draw();
      if (revealed === 40 || reduced.matches) stop();
    }, 160);
  }

  function update(value) {
    if (!overlay?.isConnected || !Number.isFinite(value)) return;
    stop();
    progress = Math.max(progress, Math.min(1, Math.max(0, value)));
    overlay.querySelector('#loading-stage').textContent = 'Preparing unexplored land…';
    overlay.querySelector('#loading-percent').textContent = `${Math.floor(progress * 100)}%`;
    const bar = overlay.querySelector('progress');
    bar.hidden = false;
    bar.value = progress;
    revealed = Math.max(revealed, Math.floor(40 + progress * 160));
    draw();
  }

  function finish() {
    stop();
    overlay?.remove();
    overlay = canvas = context = undefined;
  }
  window.settlementLoading = Object.freeze({start, update, finish});
  start();
  // reuse the game's retained atlas and generated coordinates; no extra sprite set.
  fetch('assets/assets/manifest.json').then(response => {
    if (!response.ok) throw Error('Loading illustration unavailable');
    return response.json();
  }).then(manifest => {
    frames = manifest.runtime_atlas.frames;
    const image = new Image();
    image.onload = () => { atlas = image; draw(); };
    image.src = `assets/assets/${manifest.runtime_atlas.file}`;
  }).catch(() => { /* terrain colours remain usable if the optional illustration fails. */ });
})();
