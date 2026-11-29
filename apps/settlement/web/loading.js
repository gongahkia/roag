// cosmetic patchwork uses game sprites without reading the region or its RNG.
(() => {
  const columns = 20, rows = 10, patch = 24;
  const palette = ['#2e4032', '#293c30', '#46504b', '#294d57', '#9a895b'];
  const tints = ['#344a36', '#83a66c', '#a0aaa1', '#3b6670', '#b2a06a'];
  const names = ['grass1', 'oak', 'boulder', 'water', 'dirt'];
  let overlay, canvas, context, order, terrain, revealed = 0, timer, progress = 0;
  let tiles = [];
  const reduced = window.matchMedia('(prefers-reduced-motion: reduce)');

  function draw() {
    if (!context) return;
    context.clearRect(0, 0, canvas.width, canvas.height);
    context.imageSmoothingEnabled = false;
    for (let i = 0; i < columns * rows; i++) {
      const x = (i % columns) * patch, y = Math.floor(i / columns) * patch;
      context.fillStyle = '#24372b';
      context.fillRect(x, y, patch, patch);
    }
    for (const cell of order.slice(0, revealed)) {
      const x = (cell % columns) * patch, y = Math.floor(cell / columns) * patch;
      const kind = terrain[cell], tile = tiles[kind];
      context.fillStyle = palette[kind];
      context.fillRect(x, y, patch, patch);
      if (tile) {
        // full native tiles at integer scale; no font glyphs or miniature symbols.
        context.drawImage(tile, 0, 0, 12, 12, x, y, patch, patch);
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
    overlay.innerHTML = '<section class="landscape-loading"><h1 id="loading-title">Building your landscape</h1><canvas width="480" height="240" aria-label="Patchwork landscape"></canvas><div class="loading-status"><span id="loading-stage" role="status">Opening landscape…</span><span id="loading-percent" aria-hidden="true"></span></div><progress id="loading-progress" max="1" aria-label="Terrain preparation" hidden></progress></section>';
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
    if (!response.ok) throw Error('Loading sprites unavailable');
    return response.json();
  }).then(manifest => {
    const frames = manifest.runtime_atlas.frames;
    const image = new Image();
    image.onload = () => {
      // use the same source masks and palette as the game's terrain renderer.
      tiles = names.map((name, i) => {
        const tile = document.createElement('canvas');
        tile.width = tile.height = 12;
        const paint = tile.getContext('2d');
        paint.drawImage(image, ...frames[name], 0, 0, 12, 12);
        paint.globalCompositeOperation = 'source-in';
        paint.fillStyle = tints[i];
        paint.fillRect(0, 0, 12, 12);
        return tile;
      });
      draw();
    };
    image.src = `assets/assets/${manifest.runtime_atlas.file}`;
  }).catch(() => { /* terrain colours remain usable if the optional sprite atlas fails. */ });
})();
