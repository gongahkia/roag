'use strict';

const display = id => document.getElementById(id);
const format = new Intl.NumberFormat('en');
let groups = [
  'Animals & pets', 'People & visitors', 'Work & production', 'Gathering & leisure',
  'Buildings & landmarks', 'Growing & habitats', 'Boats & shore', 'Terrain & routes',
  'Other props & items', 'Effects & components', 'Other vehicles', 'Interface & lettering',
  'Variants of used art', 'Extra review sheets',
];
const viewDetails = {
  recommended: ['What fits next', 'Ranked by the next coherent gameplay slices. Roles are proposals; click a sprite to choose it.'],
  inventory: ['All unused sprites', 'Current Settlement usage checked. Recommended groups come first; additional review sheets are labelled separately.'],
  variants: ['Variants of used art', 'These match the pixels or silhouette of used art. Review separately if you want another visual variant.'],
  shortlist: ['Your shortlist', 'Picks are saved on this computer. Click a picked sprite to remove it.'],
};
const statuses = {
  unbound: 'Unused by Settlement',
  exact_pixels_already_bound: 'Same pixels as a sprite already in Settlement',
  silhouette_matches_bound: 'Silhouette matches a sprite already in Settlement',
  review_only: 'Additional review-sheet crop without a canonical catalogue ID',
};
const pageSize = 70;
const initialLimit = view => view === 'recommended' ? Infinity : pageSize;
let inventory = [], selected = new Set(), view = 'recommended', group = '', search = '', limit = initialLimit(view);
let writes = Promise.resolve(), round = 2;

function refreshCounts() {
  display('pick-count').textContent = format.format(selected.size);
  display('pick-label').textContent = 'new picks · no limit';
  display('shortlist-total').textContent = format.format(selected.size);
  display('download').disabled = selected.size === 0;
}

function persist() {
  const snapshot = [...selected];
  display('save-status').textContent = 'Saving picks…';
  display('save-status').classList.remove('error');
  writes = writes.catch(() => {}).then(async () => {
    const response = await fetch('/api/shortlist', {
      method: 'PUT',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(snapshot),
    });
    if (!response.ok) throw new Error('Shortlist save failed');
  });
  const pending = writes;
  pending.then(() => {
    if (writes === pending) display('save-status').textContent = 'Round ' + round + ' picks saved locally. Codex can read this shortlist when you’re ready.';
  }, () => {
    if (writes === pending) {
      display('save-status').textContent = 'Could not save locally. Export your picks to keep a copy.';
      display('save-status').classList.add('error');
    }
  });
}

function switchView(next) {
  view = next;
  group = '';
  limit = initialLimit(view);
  for (const b of display('views').querySelectorAll('button')) {
    b.setAttribute('aria-pressed', String(b.dataset.view === view));
  }
  render();
}

function element(tag, className, text) {
  const node = document.createElement(tag);
  if (className) node.className = className;
  if (text != null) node.textContent = text;
  return node;
}

function spriteCard(item) {
  const button = element('button', 'card');
  button.type = 'button';
  button.setAttribute('aria-pressed', String(selected.has(item.id)));
  button.setAttribute('aria-label', item.name + ' · ' + item.id);
  button.title = [item.name, item.id, item.original, statuses[item.status], 'Source identity: ' + item.confidence, item.source, item.rect.join(', ')].join('\n');

  const sprite = element('span', 'sprite');
  const [sheet, x, y, width, height] = item.thumb;
  sprite.style.backgroundImage = 'url(/atlases/' + sheet + '.png)';
  const scale = item.pack === 'urizen' ? 5 : 3;
  const inset = (24 * scale - 72) / 2;
  sprite.style.backgroundPosition = (-x * scale - inset) + 'px ' + (-y * scale - inset) + 'px';
  sprite.style.backgroundSize = (width * scale) + 'px ' + (height * scale) + 'px';
  const art = element('span', 'art');
  art.append(sprite);
  art.setAttribute('aria-hidden', 'true');
  const check = element('span', 'check', '✓');
  if (item.rank) button.append(element('span', 'rank', '#' + item.rank));
  check.setAttribute('aria-hidden', 'true');
  button.append(art, check, element('span', 'card-name', item.name),
    element('span', 'card-detail', item.idea || item.id));
  button.addEventListener('click', () => {
    if (selected.has(item.id)) selected.delete(item.id);
    else selected.add(item.id);
    button.setAttribute('aria-pressed', String(selected.has(item.id)));
    refreshCounts();
    persist();
    if (view === 'shortlist') render();
  });
  return button;
}

function render() {
  const words = search.split(/\s+/);
  const scoped = inventory.filter(item =>
    (view !== 'recommended' || item.rank > 0) &&
    (view !== 'inventory' || item.status === 'unbound' || item.status === 'review_only') &&
    (view !== 'variants' || ['exact_pixels_already_bound', 'silhouette_matches_bound'].includes(item.status)) &&
    (view !== 'shortlist' || selected.has(item.id)) &&
    words.every(word => item.search.includes(word)));
  const grouped = new Map();
  for (const item of scoped) {
    if (!grouped.has(item.group)) grouped.set(item.group, []);
    grouped.get(item.group).push(item);
  }
  const activeGroups = group ? [group] : groups;
  const count = group ? (grouped.get(group)?.length || 0) : scoped.length;

  const filters = document.createDocumentFragment();
  const options = document.createDocumentFragment();
  function filter(name, label, amount) {
    const option = element('option', '', label + ' · ' + format.format(amount));
    option.value = name;
    options.append(option);
    const button = element('button');
    button.type = 'button';
    button.setAttribute('aria-pressed', String(group === name));
    button.append(element('span', '', label), element('span', 'category-count', format.format(amount)));
    button.addEventListener('click', () => {
      group = name;
      limit = initialLimit(view);
      render();
      display('groups').querySelector('[aria-pressed="true"]')?.focus({ preventScroll: true });
    });
    filters.append(button);
  }
  filter('', 'All categories', scoped.length);
  for (const name of groups) {
    if (grouped.has(name) || group === name) filter(name, name, grouped.get(name)?.length || 0);
  }
  display('groups').replaceChildren(filters);
  display('category-select').replaceChildren(options);
  display('category-select').value = group;

  const [heading, description] = viewDetails[view];
  display('title').textContent = group || heading;
  display('description').textContent = description;
  display('results').textContent = format.format(Math.min(limit, count)) + ' of ' + format.format(count) + ' shown';
  display('more').hidden = count <= limit;
  display('empty').hidden = count > 0;
  display('empty').textContent = view === 'shortlist' && !selected.size
    ? 'Your shortlist is empty. Pick sprites from the browsing views.'
    : 'No sprites match this search.';

  const gallery = document.createDocumentFragment();
  let left = limit;
  for (const name of activeGroups) {
    if (!left) break;
    const available = grouped.get(name);
    if (!available?.length) continue;
    const section = element('section', 'family');
    const title = element('h3', '', name);
    title.append(element('span', '', format.format(available.length)));
    const grid = element('div', 'grid');
    for (const item of available.slice(0, left)) grid.append(spriteCard(item));
    left -= grid.childElementCount;
    section.append(title, grid);
    gallery.append(section);
  }
  display('gallery').replaceChildren(gallery);
}

display('views').addEventListener('click', event => {
  const button = event.target.closest('button[data-view]');
  if (button) switchView(button.dataset.view);
});
display('category-select').addEventListener('change', event => {
  group = event.target.value;
  limit = initialLimit(view);
  render();
});
display('query').addEventListener('input', event => {
  search = event.target.value.toLowerCase().trim();
  group = '';
  limit = initialLimit(view);
  render();
});
display('more').addEventListener('click', () => {
  const oldLimit = limit;
  limit += pageSize;
  render();
  display('gallery').querySelectorAll('button')[oldLimit]?.focus({ preventScroll: true });
});
display('download').addEventListener('click', () => {
  const byId = new Map(inventory.map(row => [row.id, row]));
  const rows = [...selected].map(id => {
    const { name, source, rect, group, idea, status, confidence, hash } = byId.get(id);
    return { id, name, source, rect, group, idea, status, identityConfidence: confidence, rgbaSha256: hash };
  });
  const url = URL.createObjectURL(new Blob([JSON.stringify({ schema: 2, round, count: rows.length, sprites: rows }, null, 2) + '\n'],
    { type: 'application/json' }));
  const anchor = element('a');
  anchor.href = url;
  anchor.download = 'roag-sprite-picks-round-' + String(round).padStart(2, '0') + '.json';
  anchor.click();
  setTimeout(() => URL.revokeObjectURL(url), 1000);
});

async function start() {
  const get = async url => {
    const response = await fetch(url);
    if (!response.ok) throw new Error('Cannot load ' + url);
    return response.json();
  };
  const [rows, saved, summary] = await Promise.all([get('/sprites.json'), get('/api/shortlist'), get('/summary.json')]);
  round = summary.round || 2;
  document.title = 'Settlement Sprite Picker · Round ' + round;
  display('round-name').textContent = 'Round ' + round;
  display('round-intro').textContent = 'Your previous ' + summary.integratedCount + ' selections are integrated. Choose what you want next.';
  groups = [...new Set([...summary.groups, ...groups])];
  display('views').querySelector('[data-view="recommended"]').hidden = summary.recommended === 0;
  if (round >= 3 && summary.recommended > 0) {
    viewDetails.recommended = ['Top ' + summary.recommended + ' recommendations',
      'Curated for useful gameplay additions, distinct art and fit with existing systems. Roles are proposals; choose the ones you want. Your earlier picks remain in Shortlist.'];
  }
  if (summary.recommended === 0) {
    viewDetails.inventory[1] = 'Browse remaining sprites by category or search; additional review sheets are labelled separately.';
  }
  display('audit-summary').textContent = summary.integratedCount + '/' + summary.previousCount + ' previous picks integrated · ' + format.format(summary.unusedCanonical) + ' unused catalogue sprites · ' + format.format(summary.extraReview) + ' extra review crops. Your new shortlist starts separately and saves automatically.';
  inventory = rows.map(item => ({
    ...item, search: [item.id, item.name, item.original, item.group, item.pack, item.type, item.idea].join(' ').toLowerCase(),
  }));
  const ids = new Set(inventory.map(row => row.id));
  selected = new Set(saved.filter(id => ids.has(id)));
  display('recommended-total').textContent = format.format(inventory.filter(item => item.rank).length);
  display('inventory-total').textContent = format.format(inventory.filter(item => item.status === 'unbound' || item.status === 'review_only').length);
  display('variants-total').textContent = format.format(summary.variants);
  refreshCounts();
  switchView(summary.initialView || 'recommended');
}

start().catch(error => {
  console.error(error);
  display('description').textContent = 'The local sprite inventory could not be loaded. Reload the page to try again.';
});
