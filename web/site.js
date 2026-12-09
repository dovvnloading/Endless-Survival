/* Browser shell only. The Godot simulation remains the state authority. */
'use strict';

(() => {
  const byId = (id) => document.getElementById(id);
  const canvas = byId('canvas');
  const stage = byId('stage');
  const entry = byId('entry');
  const begin = byId('begin');
  const progress = byId('download-progress');
  const status = byId('watch-status');
  const fileInput = byId('watch-file');
  const actionButtons = [...document.querySelectorAll('[data-action]'), byId('import-watch')];
  const allowedActions = new Set(['save', 'load', 'export', 'import', 'help']);
  let gameCallback = null;
  let started = false;
  let engineStarted = false;
  let preparingScene = false;
  let bridgeReady = false;
  let failed = false;
  let busy = false;
  let toastTimer = null;
  let focusLossEpoch = 0;
  const revision = document.querySelector('meta[name="game-revision"]').content;
  const sourceDirty = document.querySelector('meta[name="game-source-dirty"]')?.content === 'true';
  byId('build-revision').textContent = revision === 'development' ? '' : revision.slice(0, 7) + (sourceDirty ? ' · modified' : '');
  document.body.dataset.revision = revision;
  document.body.dataset.sourceDirty = String(sourceDirty);

  canvas.addEventListener('focus', () => { delete document.body.dataset.tools; });

  // Retain short focus losses even when no game frame runs between blur and
  // refocus. The engine only reads this observation; it remains the authority
  // for pausing and explicit resume. Loading losses are absorbed by its gate.
  const recordFocusLoss = () => { focusLossEpoch += 1; };
  window.addEventListener('blur', recordFocusLoss);
  canvas.addEventListener('blur', recordFocusLoss);
  document.addEventListener('visibilitychange', () => {
    if (document.hidden) recordFocusLoss();
  });

  function resizeCanvas() {
    // The stage fills the viewport. Session controls overlay only paused play.
    // Cap backing pixels on high-density displays; CSS dimensions stay intact.
    const scale = Math.min(window.devicePixelRatio || 1, 1.5);
    const bounds = stage.getBoundingClientRect();
    const width = Math.max(1, Math.round(bounds.width * scale));
    const height = Math.max(1, Math.round(bounds.height * scale));
    if (canvas.width !== width) canvas.width = width;
    if (canvas.height !== height) canvas.height = height;
  }

  function notify(message) {
    const toast = byId('toast');
    toast.textContent = String(message);
    toast.hidden = false;
    window.clearTimeout(toastTimer);
    toastTimer = window.setTimeout(() => { toast.hidden = true; }, 7000);
  }

  function refreshTools() {
    actionButtons.forEach((button) => { button.disabled = !bridgeReady || failed || busy; });
  }

  function prepareScene() {
    if (preparingScene || failed) return;
    preparingScene = true;
    progress.removeAttribute('value');
    byId('load-status').textContent = 'Opening the Rill Basin…';
    byId('load-detail').textContent = 'Preparing the landscape and your expedition.';
  }

  function revealGame() {
    if (!engineStarted || !bridgeReady || failed) return;
    entry.hidden = true;
    document.body.dataset.game = 'ready';
    refreshTools();
    resizeCanvas();
    canvas.focus({preventScroll: true});
  }

  function fail(message) {
    failed = true;
    document.body.dataset.game = 'failed';
    entry.hidden = false;
    begin.hidden = true;
    byId('loading').hidden = true;
    byId('failure').hidden = false;
    byId('failure-reason').textContent = String(message);
    refreshTools();
  }

  function request(action, text = '') {
    if (!allowedActions.has(action) || !gameCallback || !bridgeReady || failed) return;
    if (busy) {
      notify('Wait for the current action to finish, then try the watch control again.');
      return;
    }
    gameCallback(action, text);
    canvas.focus({preventScroll: true});
  }

  // A narrow UI bridge: no arbitrary commands, time edits or mutable state API.
  // Import validation and live-state replacement are exclusively in ExpeditionStore.
  window.endlessSurvival = Object.freeze({
    get focusLossEpoch() { return focusLossEpoch; },
    ready(callback, persistent) {
      if (typeof callback !== 'function') return;
      gameCallback = callback;
      bridgeReady = true;
      byId('storage-status').textContent = persistent
        ? 'Save in this browser · Export to keep a portable copy'
        : 'Browser storage is unavailable · Export your watch to keep it';
      revealGame();
    },
    update(json) {
      let summary;
      try { summary = JSON.parse(String(json)); } catch (_) { return; }
      if (!summary || !Number.isInteger(summary.minute) || !Number.isInteger(summary.turn)) return;
      busy = Boolean(summary.busy);
      document.body.dataset.paused = String(Boolean(summary.paused));
      document.body.dataset.pauseKind = String(summary.pause_kind || '');
      status.textContent = `DAY ${String(summary.day).padStart(2, '0')} · ${summary.clock} · ${summary.alive ? (summary.paused ? 'PAUSED' : 'EXPLORING') : 'WATCH ENDED'}`;
      status.setAttribute('aria-label', `${status.textContent}. Water ${summary.carried_water}. Cistern ${summary.cistern_water}. Condition ${Math.floor(summary.health / 10)} percent.`);
      // The same read-only status is exposed for accessible inspection and QA.
      for (const key of ['minute', 'turn', 'cell', 'health', 'hydration', 'nutrition', 'carried_water', 'cistern_water', 'roof_repaired', 'alive', 'busy', 'paused', 'pause_kind', 'mode', 'weather', 'position', 'graphics_quality', 'sun_shadows_enabled']) {
        status.setAttribute('data-' + key.replaceAll('_', '-'), String(summary[key]));
      }
      refreshTools();
    },
    notify,
    downloadWatch(text) {
      const blob = new Blob([String(text)], {type: 'application/json'});
      const url = URL.createObjectURL(blob);
      const link = document.createElement('a');
      link.href = url;
      link.download = 'endless-survival-expedition.json';
      document.body.appendChild(link);
      link.click();
      link.remove();
      window.setTimeout(() => URL.revokeObjectURL(url), 1000);
    },
  });

  // Godot's canvas handlers prevent all key defaults. Leave browser reload keys
  // to the browser before those handlers run, without cancelling the default.
  for (const kind of ['keydown', 'keyup']) {
    window.addEventListener(kind, (event) => {
      if (event.key === 'Tab' && event.shiftKey && event.target === canvas) {
        event.preventDefault();
        event.stopImmediatePropagation();
        if (kind === 'keydown') {
          document.body.dataset.tools = 'open';
          const firstTool = document.querySelector('.watch-bar button:not(:disabled)');
          if (firstTool) firstTool.focus();
        }
        return;
      }
      if (event.key === 'Escape' && event.target !== canvas && document.body.dataset.game === 'ready') {
        event.preventDefault();
        event.stopImmediatePropagation();
        if (kind === 'keydown') canvas.focus({preventScroll: true});
        return;
      }
      if (event.key === 'F5' || event.key === 'F9' || ((event.ctrlKey || event.metaKey) && event.key.toLowerCase() === 'r')) {
        event.stopImmediatePropagation();
      }
    }, {capture: true});
  }

  begin.addEventListener('click', async () => {
    if (started) return;
    started = true;
    begin.hidden = true;
    byId('loading').hidden = false;
    byId('load-status').textContent = 'Downloading the game…';
    byId('load-detail').textContent = 'Loading the engine and original assets. First load may take a moment.';
    document.body.dataset.game = 'loading';
    resizeCanvas();
    try {
      if (typeof Engine === 'undefined') throw new Error('The game engine could not download. Check your connection and reload.');
      const missing = Engine.getMissingFeatures({threads: GODOT_THREADS_ENABLED});
      if (missing.length) throw new Error('This browser is missing: ' + missing.join(', ') + '. Try an up-to-date desktop browser with hardware acceleration enabled.');
      const engine = new Engine(GODOT_CONFIG);
      await engine.startGame({
        canvas,
        canvasResizePolicy: 0,
        focusCanvas: false,
        onProgress(current, total) {
          // Byte progress ends at engine startup; it cannot measure scene work.
          if (preparingScene || failed) return;
          if (total > 0) {
            const percent = Math.min(100, Math.floor(current * 100 / total));
            progress.value = percent;
            byId('load-status').textContent = percent === 100 ? 'Download complete. Starting the game…' : `Downloading the game… ${percent}%`;
            byId('load-detail').textContent = `${(current / 1048576).toFixed(1)} / ${(total / 1048576).toFixed(1)} MB · First load may take a moment.`;
          } else {
            progress.removeAttribute('value');
            byId('load-status').textContent = 'Downloading the game…';
          }
        },
        onPrint(...args) {
          console.log(...args);
          // The pinned engine prints this after its engine and pack are loaded.
          if (args.some((arg) => typeof arg === 'string' && arg.includes('Godot Engine v'))) prepareScene();
        },
        onPrintError(...args) { console.error(...args); },
        onExit(code) { fail(`The game stopped (code ${code}). Export your watch regularly, then reload to open a new session.`); },
      });
      engineStarted = true;
      prepareScene();
      revealGame();
    } catch (error) {
      console.error(error);
      fail(error instanceof Error ? error.message : String(error));
    }
  });

  document.querySelectorAll('[data-action]').forEach((button) => {
    button.addEventListener('click', () => request(button.dataset.action));
  });
  byId('import-watch').addEventListener('click', () => fileInput.click());
  fileInput.addEventListener('change', async () => {
    const file = fileInput.files[0];
    fileInput.value = '';
    if (!file) return;
    if (file.size > 262144) { notify('This file is too large for a watch. Choose a valid exported JSON file under 256 KiB.'); return; }
    try {
      const text = await file.text();
      request('import', text);
    } catch (_) { notify('The file could not be read. Your current watch is unchanged.'); }
  });
  byId('fullscreen').addEventListener('click', async () => {
    try {
      if (document.fullscreenElement) await document.exitFullscreen();
      else await byId('game-shell').requestFullscreen();
      if (bridgeReady) canvas.focus({preventScroll: true});
    } catch (_) { notify('Fullscreen is unavailable here. You can maximize the browser window.'); }
  });
  document.addEventListener('fullscreenchange', () => {
    byId('fullscreen').textContent = document.fullscreenElement ? 'Exit fullscreen' : 'Fullscreen';
    resizeCanvas();
  });
  byId('retry').addEventListener('click', () => window.location.reload());
  canvas.addEventListener('webglcontextlost', () => fail('The graphics context was lost. Reload to start again, then Load your last saved watch.'), false);
  new ResizeObserver(resizeCanvas).observe(stage);
  window.addEventListener('resize', resizeCanvas);
  resizeCanvas();
})();
