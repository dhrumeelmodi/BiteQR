/* Production-Level Persistent Enter / Exit Fullscreen Shell (100% offline, CSP-safe)
   Once the user clicks Enter Full Screen, the outer document stays in TRUE native
   fullscreen while all in-app navigation (Sidebar, Live Orders, Tables, Menu, Cart, etc.)
   happens inside a zero-border same-origin app frame.
   Fullscreen exits ONLY when the user clicks Exit Full Screen (or presses Esc). */
(function () {
    'use strict';

    var FRAME_ID = 'bite-fs-frame';
    var exiting = false;
    var deferredInstallPrompt = null;
    var TOAST_TIP_KEY = 'bite_fs_pwa_tip_shown';

    // Capture Android Chrome PWA install prompt so users can install Bite as a standalone
    // full-screen app with ZERO Chrome address bar and ZERO "exit full screen" OS toast.
    window.addEventListener('beforeinstallprompt', function (e) {
        e.preventDefault();
        deferredInstallPrompt = e;
    });
    window.addEventListener('appinstalled', function () {
        deferredInstallPrompt = null;
    });

    function isMobileViewport() {
        return window.innerWidth < 992
            || (window.matchMedia && window.matchMedia('(hover: none) and (pointer: coarse)').matches);
    }

    function isInsideFsShell() {
        try {
            return window.self !== window.top
                && window.top.document
                && !!window.top.document.getElementById(FRAME_ID);
        } catch (_) {
            return false;
        }
    }

    function getFullscreenElement() {
        return document.fullscreenElement
            || document.webkitFullscreenElement
            || document.mozFullScreenElement
            || document.msFullscreenElement
            || null;
    }

    function isFullscreenActive() {
        if (isInsideFsShell()) return true;
        return !!getFullscreenElement();
    }

    function canRequestFullscreen() {
        var docEl = document.documentElement;
        var hasMethod = !!(docEl.requestFullscreen
            || docEl.webkitRequestFullscreen
            || docEl.mozRequestFullScreen
            || docEl.msRequestFullscreen);
        var enabled = document.fullscreenEnabled !== false
            && document.webkitFullscreenEnabled !== false;
        return hasMethod && enabled;
    }

    function requestNativeFullscreen() {
        var el = document.documentElement;
        var fn = el.requestFullscreen
            || el.webkitRequestFullscreen
            || el.mozRequestFullScreen
            || el.msRequestFullscreen;
        if (!fn) return Promise.reject(new Error('unsupported'));
        try {
            var res = fn.call(el, { navigationUI: 'hide' });
            return res && typeof res.then === 'function' ? res : Promise.resolve();
        } catch (_) {
            try {
                var resFallback = fn.call(el);
                return resFallback && typeof resFallback.then === 'function' ? resFallback : Promise.resolve();
            } catch (fallbackErr) {
                return Promise.reject(fallbackErr);
            }
        }
    }

    function exitNativeFullscreen() {
        var fn = document.exitFullscreen
            || document.webkitExitFullscreen
            || document.mozCancelFullScreen
            || document.msExitFullscreen;
        if (!fn) return Promise.resolve();
        try {
            var res = fn.call(document);
            return res && typeof res.then === 'function' ? res : Promise.resolve();
        } catch (err) {
            return Promise.reject(err);
        }
    }

    function isStandalonePwa() {
        return !!(window.matchMedia && window.matchMedia('(display-mode: standalone)').matches)
            || window.navigator.standalone === true;
    }

    function notify(msg, type, title) {
        if (window.GlassAlert && typeof window.GlassAlert[type] === 'function') {
            window.GlassAlert[type](msg, { title: title, duration: 3600 });
        }
    }

    function syncButtons() {
        var active = isFullscreenActive();
        var btns = document.querySelectorAll('[data-fullscreen-toggle]');
        for (var i = 0; i < btns.length; i++) {
            var btn = btns[i];
            btn.setAttribute('aria-pressed', active ? 'true' : 'false');
            btn.setAttribute('aria-label', active ? 'Exit full screen' : 'Enter full screen');
            btn.setAttribute('title', active ? 'Exit full screen' : 'Enter full screen');
            btn.classList.toggle('is-fullscreen', active);
            var icon = btn.querySelector('i');
            if (icon) {
                icon.className = active ? 'fa-solid fa-compress' : 'fa-solid fa-expand';
            }
        }
        document.documentElement.classList.toggle('is-app-fullscreen', active);
    }

    function teardownShellAndNavigate(targetUrl) {
        if (exiting) return;
        exiting = true;
        var frame = document.getElementById(FRAME_ID);
        var nextUrl = targetUrl || window.location.href;
        if (frame) {
            try {
                if (frame.contentWindow && frame.contentWindow.location && frame.contentWindow.location.href) {
                    nextUrl = frame.contentWindow.location.href;
                }
            } catch (_) { }
        }
        var go = function () {
            window.location.replace(nextUrl);
        };
        if (getFullscreenElement()) {
            exitNativeFullscreen().then(go).catch(go);
        } else {
            go();
        }
    }

    function mountPersistentFrame() {
        if (document.getElementById(FRAME_ID)) return;
        var startUrl = window.location.href;
        var startedOnLogin = /\/admin\/login/i.test(window.location.pathname || '');

        var frame = document.createElement('iframe');
        frame.id = FRAME_ID;
        frame.src = startUrl;
        frame.setAttribute('title', 'Bite Full Screen View');
        frame.setAttribute('allow', 'fullscreen; autoplay');
        frame.style.cssText = 'position:fixed;inset:0;width:100vw;height:100vh;height:100dvh;border:0;margin:0;padding:0;z-index:2147483647;background:#F5F2EC;';

        frame.addEventListener('load', function () {
            try {
                var loc = frame.contentWindow.location;
                var path = loc.pathname || '';
                // If user logged out or session expired inside fullscreen, cleanly exit to login page
                if (!startedOnLogin && /\/admin\/login/i.test(path)) {
                    teardownShellAndNavigate(loc.href);
                    return;
                }
                if (loc.href && loc.href !== window.location.href) {
                    window.history.replaceState({}, '', loc.href);
                }
                if (frame.contentDocument && frame.contentDocument.title) {
                    document.title = frame.contentDocument.title;
                }
            } catch (_) { }
        });

        // Suspend outer window API polling so only the fullscreen frame polls
        try {
            if (window.AppAjax && window.jQuery && typeof window.jQuery.Deferred === 'function') {
                window.AppAjax.postJson = function () { return window.jQuery.Deferred().promise(); };
            }
            var highestTimer = window.setTimeout(function () { }, 0);
            for (var tid = 1; tid <= highestTimer; tid++) {
                window.clearTimeout(tid);
                window.clearInterval(tid);
            }
        } catch (_) { }

        // Clear outer page nodes so old modals/toasts never sit behind the frame
        var docBody = document.body;
        if (docBody) {
            docBody.style.margin = '0';
            docBody.style.padding = '0';
            docBody.style.overflow = 'hidden';
            while (docBody.firstChild) {
                docBody.removeChild(docBody.firstChild);
            }
            docBody.appendChild(frame);
        }
    }

    function enterShell() {
        if (isStandalonePwa()) {
            notify('You are already viewing Bite in full-screen app mode.', 'info', 'Full Screen');
            return;
        }
        if (!canRequestFullscreen()) {
            notify('On iPhone Safari, tap Share → Add to Home Screen for full-screen view with no exit bar.', 'info', 'Full Screen');
            return;
        }
        // Call requestFullscreen() synchronously inside the tap gesture so Android Chrome never blocks it
        requestNativeFullscreen()
            .then(function () {
                // Mount persistent same-origin shell on BOTH desktop and mobile so sidebar/page
                // navigation NEVER exits native full screen automatically.
                mountPersistentFrame();
                if (isMobileViewport()) {
                    try {
                        if (!sessionStorage.getItem(TOAST_TIP_KEY)) {
                            sessionStorage.setItem(TOAST_TIP_KEY, '1');
                            window.setTimeout(function () {
                                try {
                                    var frame = document.getElementById(FRAME_ID);
                                    var win = frame && frame.contentWindow;
                                    if (win && win.GlassAlert && typeof win.GlassAlert.info === 'function') {
                                        win.GlassAlert.info('Chrome controls the bottom exit banner. For full screen with no banner, tap menu (⋮) → Add to Home Screen.', { title: 'Tip: No Exit Banner', duration: 4000 });
                                    }
                                } catch (_) { }
                            }, 900);
                        }
                    } catch (_) { }
                }
            })
            .catch(function () {
                syncButtons();
                notify('Your browser blocked full-screen mode. Please tap again to allow.', 'info', 'Full Screen');
            });
    }

    function installPwa() {
        if (!deferredInstallPrompt) return Promise.resolve(false);
        var p = deferredInstallPrompt;
        deferredInstallPrompt = null;
        return p.prompt().then(function () { return true; }).catch(function () { return false; });
    }

    function toggleFullscreen(e) {
        if (e) e.preventDefault();

        // When inside the persistent fullscreen iframe, delegate exit cleanly to outer shell
        if (isInsideFsShell()) {
            try {
                if (window.top && window.top.BiteFullscreen && typeof window.top.BiteFullscreen.exit === 'function') {
                    window.top.BiteFullscreen.exit();
                    return;
                }
            } catch (_) { }
            window.location.href = window.location.href;
            return;
        }

        if (getFullscreenElement()) {
            teardownShellAndNavigate();
            return;
        }

        enterShell();
    }

    document.addEventListener('click', function (e) {
        var btn = e.target && e.target.closest ? e.target.closest('[data-fullscreen-toggle]') : null;
        if (btn) toggleFullscreen(e);
    });

    // If user presses Esc or swipes out of native fullscreen, cleanly restore the exact page they are on
    ['fullscreenchange', 'webkitfullscreenchange', 'mozfullscreenchange', 'MSFullscreenChange'].forEach(function (evt) {
        document.addEventListener(evt, function () {
            if (!isInsideFsShell() && !getFullscreenElement() && document.getElementById(FRAME_ID)) {
                teardownShellAndNavigate();
                return;
            }
            syncButtons();
        });
    });

    if (document.readyState === 'loading') {
        document.addEventListener('DOMContentLoaded', syncButtons);
    } else {
        syncButtons();
    }

    window.BiteFullscreen = {
        enter: enterShell,
        exit: teardownShellAndNavigate,
        toggle: toggleFullscreen,
        installPwa: installPwa,
        isActive: isFullscreenActive
    };
})();
