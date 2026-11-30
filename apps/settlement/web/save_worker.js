// the worker only packs immutable checkpoint text; the main thread owns commits.
importScripts('save_codec.js');
self.onmessage = ({data}) => {
  try {
    const started = performance.now(), packed = settlementSaveCodec.packRegion(data.text);
    self.postMessage({id:data.id, packed, packMs:performance.now() - started});
  } catch (_) { self.postMessage({id:data.id, error:true}); }
};
