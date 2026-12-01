// the worker only packs immutable checkpoint text; the main thread owns commits.
importScripts('save_codec.js');
self.onmessage = ({data}) => {
  try {
    const packed = settlementSaveCodec.packRegion(data.text);
    self.postMessage({id:data.id, packed});
  } catch (_) { self.postMessage({id:data.id, error:true}); }
};
