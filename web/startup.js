(() => {
  const panel = document.getElementById('startup');
  const message = document.getElementById('startup-message');
  const retry = document.getElementById('retry');

  function offerRetry() {
    message.textContent = navigator.onLine
      ? 'Le chargement prend du temps. Patientez ou ouvrez ce lien dans Safari ou Chrome.'
      : 'Vérifiez votre connexion Internet, puis réessayez.';
    retry.hidden = false;
  }

  function resourceFailed(event) {
    if (event.target instanceof HTMLScriptElement) offerRetry();
  }

  const timeout = setTimeout(offerRetry, 15000);
  window.addEventListener('error', resourceFailed, true);
  window.addEventListener('offline', offerRetry);
  window.addEventListener('flutter-first-frame', () => {
    clearTimeout(timeout);
    window.removeEventListener('error', resourceFailed, true);
    window.removeEventListener('offline', offerRetry);
    panel.remove();
  }, { once: true });
})();
