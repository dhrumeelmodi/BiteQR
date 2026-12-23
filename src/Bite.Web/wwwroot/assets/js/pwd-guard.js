/* Strict Password Clipboard Guard (100% offline, zero dependencies, CSP-safe)
   Blocks copy, cut, paste, drag/drop, context menu, Ctrl/Cmd+C/V/X, Shift+Insert,
   and mobile clipboard paste chips on ALL password fields (even when eye-toggled),
   and displays a clear warning toast + inline validation message. */
(function () {
    'use strict';

    var BLOCK_MSG = 'Copy and paste are not allowed in password fields.';
    var lastAlertAt = 0;

    function isGuardedField(el) {
        return !!(el && el.nodeType === 1 && el.tagName === 'INPUT' &&
            (el.type === 'password' || el.getAttribute('data-no-copy-paste') === '1'));
    }

    function notifyBlocked() {
        var now = Date.now();
        if (now - lastAlertAt < 1200) return;
        lastAlertAt = now;
        if (window.GlassAlert && typeof window.GlassAlert.warning === 'function') {
            window.GlassAlert.warning(BLOCK_MSG, { title: 'Not Allowed', duration: 2800 });
        }
    }

    function markPasswordFields(root) {
        var scope = root && root.querySelectorAll ? root : document;
        var fields = scope.querySelectorAll('input[type="password"]');
        for (var i = 0; i < fields.length; i++) {
            fields[i].setAttribute('data-no-copy-paste', '1');
            fields[i].setAttribute('autocomplete', 'off');
        }
    }

    function blockEvent(e) {
        if (!isGuardedField(e.target)) return;
        e.preventDefault();
        e.stopPropagation();
        if (typeof e.stopImmediatePropagation === 'function') e.stopImmediatePropagation();
        if (e.type !== 'dragover' && e.type !== 'dragstart') {
            notifyBlocked();
        }
        return false;
    }

    // Mark fields immediately, on DOM ready, and for dynamically injected modals
    if (document.readyState === 'loading') {
        document.addEventListener('DOMContentLoaded', function () { markPasswordFields(document); });
    } else {
        markPasswordFields(document);
    }

    // Only observe DOM mutations on pages that can actually contain password forms/modals
    // (avoids expensive subtree scans on every Live Orders poll, chart draw, or menu filter).
    var mayHavePasswords = /\/(admin\/login|account|forgot)/i.test(window.location.pathname || '')
        || !!document.querySelector('input[type="password"]');
    if (mayHavePasswords && typeof MutationObserver === 'function') {
        var mo = new MutationObserver(function (mutations) {
            for (var i = 0; i < mutations.length; i++) {
                var nodes = mutations[i].addedNodes;
                for (var j = 0; j < nodes.length; j++) {
                    var n = nodes[j];
                    if (n && n.nodeType === 1) {
                        if (n.tagName === 'INPUT' && n.type === 'password') {
                            n.setAttribute('data-no-copy-paste', '1');
                        } else if (n.childElementCount > 0 && n.querySelectorAll) {
                            markPasswordFields(n);
                        }
                    }
                }
            }
        });
        mo.observe(document.documentElement, { childList: true, subtree: true });
    }

    // Tag the field right before focus so toggling type="text" via eye button stays guarded
    document.addEventListener('focusin', function (e) {
        if (e.target && e.target.tagName === 'INPUT' && e.target.type === 'password') {
            e.target.setAttribute('data-no-copy-paste', '1');
        }
    }, true);

    // Block clipboard, drag/drop, and right-click context menu in capture phase
    ['copy', 'cut', 'paste', 'drop', 'dragstart', 'dragover', 'contextmenu'].forEach(function (evtName) {
        document.addEventListener(evtName, blockEvent, true);
    });

    // Block mobile keyboard paste chips & drop input types
    document.addEventListener('beforeinput', function (e) {
        if (!isGuardedField(e.target)) return;
        var t = e.inputType || '';
        if (t === 'insertFromPaste' || t === 'insertFromPasteAsQuotation' || t === 'insertFromDrop' || t === 'deleteByCut') {
            e.preventDefault();
            e.stopPropagation();
            notifyBlocked();
        }
    }, true);

    // Block Ctrl/Cmd + C / V / X and Shift+Insert / Ctrl+Insert
    document.addEventListener('keydown', function (e) {
        if (!isGuardedField(e.target)) return;
        var key = String(e.key || '').toLowerCase();
        var isMod = !!(e.ctrlKey || e.metaKey);
        if (isMod && (key === 'c' || key === 'v' || key === 'x')) {
            e.preventDefault();
            e.stopPropagation();
            notifyBlocked();
            return false;
        }
        if ((e.shiftKey || e.ctrlKey) && key === 'insert') {
            e.preventDefault();
            e.stopPropagation();
            notifyBlocked();
            return false;
        }
    }, true);
})();
