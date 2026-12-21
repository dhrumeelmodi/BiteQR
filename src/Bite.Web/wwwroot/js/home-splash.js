(function () {
    'use strict';

    var splash = document.getElementById('bite-splash');
    if (!splash) return;

    var STORAGE_KEY = 'bite.welcomeSplashShown';
    var dismissed = false;

    function hideImmediately() {
        splash.classList.add('is-hidden');
        document.body.style.overflow = '';
    }

    function dismiss() {
        if (dismissed) return;
        dismissed = true;
        try { sessionStorage.setItem(STORAGE_KEY, '1'); } catch (_) { }
        splash.classList.add('is-leaving');
        window.setTimeout(hideImmediately, 540);
    }

    // Play once per browser session so navigating back to / feels instant
    var alreadyShown = false;
    try { alreadyShown = sessionStorage.getItem(STORAGE_KEY) === '1'; } catch (_) { }
    if (alreadyShown) {
        hideImmediately();
        return;
    }

    document.body.style.overflow = 'hidden';

    var skipBtn = document.getElementById('bite-splash-skip');
    if (skipBtn) {
        skipBtn.addEventListener('click', function (e) {
            e.stopPropagation();
            dismiss();
        });
    }
    splash.addEventListener('click', dismiss);

    // Smooth auto-reveal right after the progress bar fills
    window.setTimeout(dismiss, 1720);
})();

