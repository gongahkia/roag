// cosmetic patchwork uses game sprites without reading the region or its RNG.
(() => {
  const columns = 20, rows = 10, patch = 24;
  const palette = ['#2e4032', '#293c30', '#46504b', '#294d57', '#9a895b'];
  const tints = ['#344a36', '#83a66c', '#a0aaa1', '#3b6670', '#b2a06a'];
  const names = ['grass1', 'oak', 'boulder', 'water', 'dirt'];
  let overlay, canvas, context, order, terrain, revealed = 0, timer, progress = 0;
  let tiles = [];
  const reduced = window.matchMedia('(prefers-reduced-motion: reduce)');

  function generateTerrain() {
    const map = new Uint8Array(columns * rows);
    const pick = limit => Math.floor(Math.random() * limit);
    const fillPatches = (kind, count, radius) => {
      for (let i = 0; i < count; i++) {
        const cx = pick(columns), cy = pick(rows);
        const rx = radius + pick(3), ry = radius + pick(2);
        for (let y = Math.max(0, cy - ry); y <= Math.min(rows - 1, cy + ry); y++) {
          for (let x = Math.max(0, cx - rx); x <= Math.min(columns - 1, cx + rx); x++) {
            const distance = ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2;
            if (distance < .7 + Math.random() * .45) map[y * columns + x] = kind;
          }
        }
      }
    };
    fillPatches(1, 3 + pick(3), 2);
    fillPatches(2, 1 + pick(2), 1);

    const horizontal = pick(2) === 0;
    const length = horizontal ? columns : rows, breadth = horizontal ? rows : columns;
    const index = (along, across) => horizontal ? across * columns + along : along * columns + across;
    const width = 1 + pick(2), bank = pick(2), farBank = breadth - width - 2;
    const trailLength = Math.floor(length / 2) + pick(Math.floor(length / 3));
    const trailStart = pick(length - trailLength + 1);
    let channel = 2 + pick(farBank - 1), lastTrail;
    for (let along = 0; along < length; along++) {
      const previous = channel, bend = pick(5);
      channel = Math.max(2, Math.min(farBank, channel + (bend === 0 ? -1 : bend === 1 ? 1 : 0)));
      const first = Math.min(previous, channel), last = Math.max(previous, channel) + width - 1;
      for (let across = first; across <= last; across++) map[index(along, across)] = 3;
      if (along < trailStart || along >= trailStart + trailLength) continue;
      const trail = bank === 0 ? first - 2 : last + 2;
      map[index(along, trail)] = 4;
      if (lastTrail !== undefined) map[index(along, lastTrail)] = 4;
      lastTrail = trail;
    }
    return map;
  }

  function draw() {
    if (!context) return;
    context.imageSmoothingEnabled = false;
    context.fillStyle = '#24372b';
    context.fillRect(0, 0, canvas.width, canvas.height);
    for (let i = 0; i < revealed; i++) {
      const cell = order[i];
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
    terrain = generateTerrain();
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
