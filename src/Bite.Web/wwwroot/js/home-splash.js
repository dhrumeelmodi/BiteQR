(function () {
    'use strict';

    var splash = document.getElementById('bite-splash');
    if (!splash) return;

    var STORAGE_KEY = 'bite.welcomeSplashShown';
    var dismissed = false;
    var autoDismissTimer = null;
    var hideTimer = null;

    // Remove legacy flag so older tabs never skip the splash
    try { sessionStorage.removeItem(STORAGE_KEY); } catch (_) { }

    function clearTimers() {
        if (autoDismissTimer !== null) {
            window.clearTimeout(autoDismissTimer);
            autoDismissTimer = null;
        }
        if (hideTimer !== null) {
            window.clearTimeout(hideTimer);
            hideTimer = null;
        }
    }

    function hideImmediately() {
        splash.classList.add('is-hidden');
        document.body.style.overflow = '';
    }

    function dismiss() {
        if (dismissed) return;
        dismissed = true;
        clearTimers();
        splash.classList.add('is-leaving');
        hideTimer = window.setTimeout(hideImmediately, 540);
    }

    function startSplash() {
        clearTimers();
        dismissed = false;
        splash.classList.remove('is-hidden', 'is-leaving');
        document.body.style.overflow = 'hidden';

        // Restart CSS animations cleanly when restored from bfcache
        var animated = splash.querySelectorAll('.splash-logo-card, .splash-wordmark, .splash-welcome-kicker, .splash-tagline, .splash-progress-track, .splash-progress-bar, .splash-food-pills, .splash-ripple, .splash-steam, .splash-orbit-ring, .splash-tap-hint');
        for (var i = 0; i < animated.length; i++) {
            animated[i].style.animation = 'none';
        }
        void splash.offsetWidth;
        for (var j = 0; j < animated.length; j++) {
            animated[j].style.animation = '';
        }

        // Smooth auto-reveal right after the progress bar fills
        autoDismissTimer = window.setTimeout(dismiss, 2100);
    }

    var skipBtn = document.getElementById('bite-splash-skip');
    if (skipBtn) {
        skipBtn.addEventListener('click', function (e) {
            e.stopPropagation();
            dismiss();
        });
    }
    splash.addEventListener('click', dismiss);

    // Always play on every load / refresh of /
    startSplash();

    // Also replay if browser restores / from back-forward cache (bfcache)
    window.addEventListener('pageshow', function (e) {
        if (e.persisted) {
            startSplash();
        }
    });
})();

