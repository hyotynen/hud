(function () {
  const DISMISS_KEY = 'hudInstallDismissed';
  const standaloneQuery = window.matchMedia('(display-mode: standalone)');
  const fullscreenQuery = window.matchMedia('(display-mode: fullscreen)');
  const promptEl = document.getElementById('installPrompt');
  const acceptBtn = document.getElementById('installAccept');
  const dismissBtn = document.getElementById('installDismiss');
  const installBtn = document.getElementById('installBtn');
  const installNote = document.getElementById('installNote');
  let deferredPrompt = null;
  let installedByEvent = false;

  function isInstalled() {
    return installedByEvent ||
      standaloneQuery.matches ||
      fullscreenQuery.matches ||
      window.navigator.standalone === true;
  }

  function setNote(text) {
    if (installNote) installNote.textContent = text;
  }

  function updateSettings() {
    if (!installBtn) return;
    if (isInstalled()) {
      installBtn.disabled = true;
      installBtn.textContent = 'Installed';
      setNote('HUD is already installed on this device.');
      return;
    }
    installBtn.disabled = false;
    installBtn.textContent = 'Install HUD';
    setNote(deferredPrompt
      ? 'Install HUD as a fullscreen app.'
      : 'If no install dialog opens, use the browser menu and choose "Install app" or "Add to Home screen".');
  }

  function hidePrompt() {
    if (promptEl) promptEl.classList.remove('visible');
  }

  function showPrompt() {
    if (!promptEl || !deferredPrompt || isInstalled()) return;
    try {
      if (localStorage.getItem(DISMISS_KEY) === '1') return;
    } catch (e) {}
    promptEl.classList.add('visible');
  }

  async function triggerInstall() {
    if (isInstalled()) {
      updateSettings();
      return;
    }
    if (!deferredPrompt) {
      setNote('Use the browser menu and choose "Install app" or "Add to Home screen".');
      return;
    }
    const event = deferredPrompt;
    deferredPrompt = null;
    hidePrompt();
    let note;
    try {
      event.prompt();
      const choice = await event.userChoice;
      note = choice && choice.outcome === 'accepted'
        ? 'HUD installation started.'
        : 'Installation dismissed. You can install later from the browser menu.';
    } catch (e) {
      note = 'Installation is not available right now. Use the browser menu instead.';
    }
    updateSettings();
    setNote(note);
  }

  function dismissPrompt() {
    try { localStorage.setItem(DISMISS_KEY, '1'); } catch (e) {}
    hidePrompt();
  }

  window.addEventListener('beforeinstallprompt', function (event) {
    event.preventDefault();
    deferredPrompt = event;
    updateSettings();
    showPrompt();
  });

  window.addEventListener('appinstalled', function () {
    deferredPrompt = null;
    installedByEvent = true;
    hidePrompt();
    try { localStorage.removeItem(DISMISS_KEY); } catch (e) {}
    updateSettings();
  });

  if (acceptBtn) acceptBtn.addEventListener('click', triggerInstall);
  if (dismissBtn) dismissBtn.addEventListener('click', dismissPrompt);
  if (installBtn) installBtn.addEventListener('click', triggerInstall);
  if (standaloneQuery.addEventListener) standaloneQuery.addEventListener('change', updateSettings);
  if (fullscreenQuery.addEventListener) fullscreenQuery.addEventListener('change', updateSettings);
  window.addEventListener('pageshow', updateSettings);
  updateSettings();
})();
