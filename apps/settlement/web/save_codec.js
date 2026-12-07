// Shared by the storage bridge and its packing worker. Portable exports use ordinary JSON.
(() => {
  const dictionary = 'roag-region-dictionary-v1';
  const terrainDictionary = 'roag-region-dictionary-v2';
  const maxTownTiles = 120 * 110;
  const maxRegionTiles = 32 * maxTownTiles;

  function hasTilePalette(value) {
    return value && !Array.isArray(value) && Object.hasOwn(value, '$tiles');
  }

  function packRegion(text) {
    const root = JSON.parse(text);
    if (root.schema !== 7) return text;
    const keys = [], ids = new Map();
    let terrain = false;
    function pack(value, field) {
      if (field === 'lots' && hasTilePalette(value)) {
        terrain = true;
        return value;
      }
      if (Array.isArray(value)) return value.map(child => pack(child));
      if (value && typeof value === 'object') {
        const entries = [];
        for (const key of Object.keys(value)) {
          if (!ids.has(key)) {
            ids.set(key, keys.length);
            keys.push(key);
          }
          entries.push(ids.get(key), pack(value[key], key));
        }
        return {$: entries};
      }
      return value;
    }
    const value = pack(root);
    return JSON.stringify({storageFormat: terrain ? terrainDictionary : dictionary, keys, value});
  }

  function unpackRegion(text, keepPalettes = false) {
    if (!text) return '';
    const root = JSON.parse(text);
    const terrain = root.storageFormat === terrainDictionary;
    if (!terrain && root.storageFormat !== dictionary) return text;
    if (!Array.isArray(root.keys) || root.keys.length > 2048 ||
        root.keys.some(k => typeof k !== 'string' || k.length > 256) ||
        new Set(root.keys).size !== root.keys.length) {
      throw Error('Invalid packed region keys.');
    }
    let count = 0, tileCount = 0, expandedTileChars = 0;
    function tiles(value) {
      const table = value.$tiles;
      if (Object.keys(value).length !== 1 || !Array.isArray(table) || table.length !== 2) {
        throw Error('Invalid packed terrain.');
      }
      const [palette, encoded] = table;
      if (!Array.isArray(palette) || palette.length === 0 || palette.length > maxTownTiles ||
          typeof encoded !== 'string' || encoded.length === 0 ||
          encoded.length > 4 * Math.ceil(maxTownTiles * 2 / 3)) {
        throw Error('Invalid packed terrain size.');
      }
      const bytes = atob(encoded);
      const size = bytes.length / 2;
      tileCount += size;
      if (!Number.isInteger(size) || size > maxTownTiles || size < palette.length ||
          tileCount > maxRegionTiles) {
        throw Error('Invalid packed terrain dimensions.');
      }
      if (keepPalettes) return value; // Dart validates the indices and lot contents on restore.
      const lengths = palette.map(lot => {
        if (!Array.isArray(lot) || ![8, 9, 11].includes(lot.length) ||
            lot.some(field => field !== null && typeof field !== 'boolean' &&
                (typeof field !== 'string' || field.length > 256))) {
          throw Error('Invalid packed terrain lot.');
        }
        return JSON.stringify(lot).length + 1;
      });
      const lots = new Array(size);
      for (let i = 0; i < size; i++) {
        const index = bytes.charCodeAt(i * 2) * 256 + bytes.charCodeAt(i * 2 + 1);
        if (index >= palette.length) throw Error('Invalid packed terrain index.');
        expandedTileChars += lengths[index];
        if (expandedTileChars > 32000000) throw Error('Expanded terrain is too large.');
        lots[i] = palette[index];
      }
      return lots;
    }
    function unpack(value, depth = 0, field) {
      if (++count > 2000000 || depth > 64) throw Error('Packed region is too large.');
      if (terrain && field === 'lots' && hasTilePalette(value)) return tiles(value);
      if (Array.isArray(value)) return value.map(child => unpack(child, depth + 1));
      if (value && typeof value === 'object') {
        if (Object.keys(value).length !== 1 || !Array.isArray(value.$) || value.$.length % 2) {
          throw Error('Invalid packed region object.');
        }
        const result = Object.create(null), seen = new Set();
        for (let i = 0; i < value.$.length; i += 2) {
          const id = value.$[i];
          if (!Number.isInteger(id) || id < 0 || id >= root.keys.length || seen.has(id)) {
            throw Error('Invalid packed region field.');
          }
          seen.add(id);
          const key = root.keys[id];
          result[key] = unpack(value.$[i + 1], depth + 1, key);
        }
        return result;
      }
      return value;
    }
    return JSON.stringify(unpack(root.value));
  }
  globalThis.settlementSaveCodec = Object.freeze({packRegion, unpackRegion});
})();
