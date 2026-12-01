// cosmetic patchwork uses game sprites without reading the region or its RNG.
(() => {
  const columns = 20, rows = 10, patch = 24;
  // ground, vegetation, rock, water and path, with a base color and tinted sprite mask.
  const biomes = [
    { // woodlands
      background: '#24372b', vegetation: [3, 2], rock: [1, 1], channel: [1, 2],
      art: [ ['#2e4032', 'grass1', '#344a36'], ['#293c30', 'oak', '#83a66c'],
        ['#46504b', 'boulder', '#a0aaa1'], ['#294d57', 'water', '#3b6670'],
        ['#9a895b', 'dirt', '#b2a06a'] ]
    },
    { // wetlands
      background: '#273d3a', vegetation: [4, 2], rock: [1, 1], channel: [2, 3],
      art: [ ['#3e574d', 'swamp-ground', '#557263'], ['#445c51', 'shore-cane', '#b5ae79'],
        ['#486257', 'shore-willow', '#92ad86'], ['#29545d', 'water', '#488087'],
        ['#806e51', 'dirt', '#a6916f'] ]
    },
    { // tundra
      background: '#52676f', vegetation: [1, 1], rock: [2, 2], channel: [1, 2],
      art: [ ['#7e9091', 'arctic-ground', '#9aa9a8'], ['#6d8585', 'spruce', '#375951'],
        ['#637f8e', 'glacier', '#b5cbd4'], ['#3f647a', 'water', '#628b9e'],
        ['#aba998', 'dirt', '#c4bfad'] ]
    },
    { // painted badlands
      background: '#5c4434', vegetation: [1, 1], rock: [3, 2], channel: [1],
      art: [ ['#84694a', 'badlands-crossed-wash', '#947858'], ['#796748', 'habitat-cactus', '#b8bb77'],
        ['#704132', 'badlands-layered-face', '#bf7f5c'], ['#435a56', 'water', '#5e7971'],
        ['#a47e53', 'dirt', '#c79e69'] ]
    }
  ];
  let overlay, canvas, context, biome, order, terrain, revealed = 0, timer, progress = 0;
  const reduced = window.matchMedia('(prefers-reduced-motion: reduce)');

  function generateTerrain({vegetation, rock, channel: widths}) {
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
    fillPatches(1, vegetation[0] + pick(3), vegetation[1]);
    fillPatches(2, rock[0] + pick(2), rock[1]);

    const horizontal = pick(2) === 0;
    const length = horizontal ? columns : rows, breadth = horizontal ? rows : columns;
    const index = (along, across) => horizontal ? across * columns + along : along * columns + across;
    const width = widths[pick(widths.length)], bank = pick(2), farBank = breadth - width - 2;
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
    context.fillStyle = biome.background;
    context.fillRect(0, 0, canvas.width, canvas.height);
    for (let i = 0; i < revealed; i++) {
      const cell = order[i];
      const x = (cell % columns) * patch, y = Math.floor(cell / columns) * patch;
      const kind = terrain[cell], tile = biome.tiles?.[kind];
      context.fillStyle = biome.art[kind][0];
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
    biome = biomes[Math.floor(Math.random() * biomes.length)];
    order = Array.from({length: columns * rows}, (_, i) => i);
    for (let i = order.length - 1; i > 0; i--) {
      const j = Math.floor(Math.random() * (i + 1));
      [order[i], order[j]] = [order[j], order[i]];
    }
    terrain = generateTerrain(biome);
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
      for (const biome of biomes) {
        biome.tiles = biome.art.map(([, name, tint]) => {
          const tile = document.createElement('canvas');
          tile.width = tile.height = 12;
          const paint = tile.getContext('2d');
          paint.drawImage(image, ...frames[name], 0, 0, 12, 12);
          paint.globalCompositeOperation = 'source-in';
          paint.fillStyle = tint;
          paint.fillRect(0, 0, 12, 12);
          return tile;
        });
      }
      draw();
    };
    image.src = `assets/assets/${manifest.runtime_atlas.file}`;
  }).catch(() => { /* terrain colours remain usable if the optional sprite atlas fails. */ });
})();
