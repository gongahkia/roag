// shared by the storage bridge and its packing worker; exports remain ordinary JSON.
(() => {
  function packRegion(text) {
    const root = JSON.parse(text);
    if (root.schema !== 7) return text;
    const keys = [], ids = new Map();
    const pack = value => {
      if (Array.isArray(value)) return value.map(pack);
      if (value && typeof value === 'object') {
        const entries = [];
        for (const key of Object.keys(value)) {
          if (!ids.has(key)) { ids.set(key, keys.length); keys.push(key); }
          entries.push(ids.get(key), pack(value[key]));
        }
        return {$: entries};
      }
      return value;
    };
    const value = pack(root);
    return JSON.stringify({storageFormat: 'roag-region-dictionary-v1', keys, value});
  }
  function unpackRegion(text) {
    if (!text) return '';
    const root = JSON.parse(text);
    if (root.storageFormat !== 'roag-region-dictionary-v1') return text;
    if (!Array.isArray(root.keys) || root.keys.length > 2048 ||
        root.keys.some(k => typeof k !== 'string' || k.length > 256) || new Set(root.keys).size !== root.keys.length) throw Error('Invalid packed region keys.');
    let count = 0;
    const unpack = (value, depth = 0) => {
      if (++count > 2000000 || depth > 64) throw Error('Packed region is too large.');
      if (Array.isArray(value)) return value.map(v => unpack(v, depth + 1));
      if (value && typeof value === 'object') {
        if (Object.keys(value).length !== 1 || !Array.isArray(value.$) || value.$.length % 2) throw Error('Invalid packed region object.');
        const result = Object.create(null), seen = new Set();
        for (let i = 0; i < value.$.length; i += 2) {
          const id = value.$[i];
          if (!Number.isInteger(id) || id < 0 || id >= root.keys.length || seen.has(id)) throw Error('Invalid packed region field.');
          seen.add(id); result[root.keys[id]] = unpack(value.$[i + 1], depth + 1);
        }
        return result;
      }
      return value;
    };
    return JSON.stringify(unpack(root.value));
  }
  globalThis.settlementSaveCodec = Object.freeze({packRegion, unpackRegion});
})();
