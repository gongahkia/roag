// Wait for room to play before starting Flutter or opening a saved world.
(() => {
  const desktop = window.settlementDesktop =
    window.matchMedia('(min-width: 768px) and (min-height: 480px)');
  const message = document.getElementById('desktop');
  let started = false;
  function resize() {
    if (!desktop.matches) {
      if (!message.open) message.showModal();
      return;
    }
    message.close();
    if (started) return;
    started = true;
    for (const src of ['loading.js', 'flutter_bootstrap.js']) {
      const script = document.createElement('script');
      script.async = false;
      script.src = src;
      document.body.append(script);
    }
  }
  message.addEventListener('cancel', event => event.preventDefault());
  desktop.addEventListener('change', resize);
  resize();
})();
