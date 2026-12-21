/**
 * Custom iOS Frosted-Glass Notification & Dialog Engine (Zero external libraries).
 * Provides:
 *   GlassAlert.toast(message, type, options)
 *   GlassAlert.success(message) / error(message) / warning(message) / info(message)
 *   GlassAlert.alert({ title, message, type, okText }) -> Promise<void>
 *   GlassAlert.confirm({ title, message, type, confirmText, cancelText, destructive }) -> Promise<boolean>
 *   GlassAlert.prompt({ title, message, placeholder, defaultValue, confirmText, cancelText }) -> Promise<string|null>
 */
window.GlassAlert = (function () {
    'use strict';

    var MAX_TOASTS = 3;
    var stackEl = null;

    function escapeHtml(value) {
        if (value === null || value === undefined) return '';
        return String(value)
            .replace(/&/g, '&amp;')
            .replace(/</g, '&lt;')
            .replace(/>/g, '&gt;')
            .replace(/"/g, '&quot;')
            .replace(/'/g, '&#39;');
    }

    function normalizeType(type) {
        var t = String(type || 'info').toLowerCase();
        if (t === 'danger' || t === 'error' || t === 'fail') return 'error';
        if (t === 'warn' || t === 'warning') return 'warning';
        if (t === 'ok' || t === 'success') return 'success';
        return 'info';
    }

    function metaFor(type) {
        var map = {
            success: { icon: 'fa-check', title: 'Success', role: 'status', live: 'polite', duration: 3800 },
            error: { icon: 'fa-xmark', title: 'Action Required', role: 'alert', live: 'assertive', duration: 5500 },
            warning: { icon: 'fa-exclamation', title: 'Attention', role: 'alert', live: 'assertive', duration: 4800 },
            info: { icon: 'fa-info', title: 'Notification', role: 'status', live: 'polite', duration: 4200 }
        };
        return map[type] || map.info;
    }

    function ensureStack() {
        if (!stackEl || !document.body.contains(stackEl)) {
            stackEl = document.createElement('div');
            stackEl.className = 'glass-toast-stack';
            stackEl.setAttribute('aria-label', 'Notifications');
            document.body.appendChild(stackEl);
        }
        return stackEl;
    }

    function dismissToast(el) {
        if (!el || el.dataset.dismissed === '1') return;
        el.dataset.dismissed = '1';
        el.classList.remove('show');
        el.classList.add('hide');
        window.setTimeout(function () {
            if (el.parentNode) el.parentNode.removeChild(el);
        }, 280);
    }

    function toast(message, type, options) {
        options = options || {};
        var norm = normalizeType(type);
        var meta = metaFor(norm);
        var duration = typeof options.duration === 'number' ? options.duration : meta.duration;
        var title = options.title || meta.title;
        var container = ensureStack();

        while (container.children.length >= MAX_TOASTS) {
            container.removeChild(container.firstChild);
        }

        var el = document.createElement('div');
        el.className = 'glass-toast glass-toast-' + norm;
        el.setAttribute('role', meta.role);
        el.setAttribute('aria-live', meta.live);

        el.innerHTML =
            '<span class="glass-toast-icon" aria-hidden="true"><i class="fa-solid ' + meta.icon + '"></i></span>' +
            '<div class="glass-toast-body">' +
            '<div class="glass-toast-title">' + escapeHtml(title) + '</div>' +
            '<div class="glass-toast-msg">' + escapeHtml(message) + '</div>' +
            '</div>' +
            '<button type="button" class="glass-toast-close" aria-label="Dismiss notification">' +
            '<i class="fa-solid fa-xmark" aria-hidden="true"></i></button>' +
            (duration > 0 ? '<span class="glass-toast-progress" style="animation: glassShrink ' + duration + 'ms linear forwards;"></span>' : '');

        container.appendChild(el);

        var timer = duration > 0 ? window.setTimeout(function () { dismissToast(el); }, duration) : null;

        el.querySelector('.glass-toast-close').addEventListener('click', function () {
            if (timer) window.clearTimeout(timer);
            dismissToast(el);
        });

        el.addEventListener('pointerenter', function () {
            if (timer) { window.clearTimeout(timer); timer = null; }
            var bar = el.querySelector('.glass-toast-progress');
            if (bar) bar.style.animationPlayState = 'paused';
        });

        window.requestAnimationFrame(function () {
            window.requestAnimationFrame(function () {
                el.classList.add('show');
            });
        });

        return el;
    }

    function openDialog(mode, opts) {
        opts = opts || {};
        return new Promise(function (resolve) {
            var norm = normalizeType(opts.type || (opts.destructive ? 'error' : 'info'));
            var dialogClass = opts.destructive ? 'danger' : norm;
            var icon = opts.icon || (dialogClass === 'danger' ? 'fa-triangle-exclamation' :
                dialogClass === 'warning' ? 'fa-exclamation' :
                dialogClass === 'success' ? 'fa-check' : 'fa-circle-question');
            var title = opts.title || (mode === 'confirm' ? 'Please Confirm' : mode === 'prompt' ? 'Enter Details' : 'Notice');
            var message = opts.message || '';
            var previousFocus = document.activeElement;

            var backdrop = document.createElement('div');
            backdrop.className = 'glass-dialog-backdrop';
            backdrop.setAttribute('role', 'dialog');
            backdrop.setAttribute('aria-modal', 'true');
            backdrop.setAttribute('aria-labelledby', 'glass-dlg-title');

            var inputHtml = mode === 'prompt'
                ? '<input type="text" class="glass-dialog-input" id="glass-dlg-input" autocomplete="off" ' +
                  'placeholder="' + escapeHtml(opts.placeholder || '') + '" value="' + escapeHtml(opts.defaultValue || '') + '" />'
                : '';

            var buttonsHtml = mode === 'alert'
                ? '<button type="button" class="glass-dialog-btn glass-dialog-btn-primary" data-action="ok">' + escapeHtml(opts.okText || 'OK') + '</button>'
                : '<button type="button" class="glass-dialog-btn" data-action="cancel">' + escapeHtml(opts.cancelText || 'Cancel') + '</button>' +
                  '<button type="button" class="glass-dialog-btn ' + (opts.destructive ? 'glass-dialog-btn-danger' : 'glass-dialog-btn-primary') + '" data-action="ok">' +
                  escapeHtml(opts.confirmText || 'Confirm') + '</button>';

            backdrop.innerHTML =
                '<div class="glass-dialog glass-dialog-' + dialogClass + '">' +
                '<div class="glass-dialog-content">' +
                '<div class="glass-dialog-icon" aria-hidden="true"><i class="fa-solid ' + icon + '"></i></div>' +
                '<h2 class="glass-dialog-title" id="glass-dlg-title">' + escapeHtml(title) + '</h2>' +
                (message ? '<p class="glass-dialog-message">' + escapeHtml(message) + '</p>' : '') +
                inputHtml +
                '</div>' +
                '<div class="glass-dialog-actions">' + buttonsHtml + '</div>' +
                '</div>';

            document.body.appendChild(backdrop);

            var closed = false;
            function close(result) {
                if (closed) return;
                closed = true;
                document.removeEventListener('keydown', onKeyDown);
                backdrop.classList.remove('show');
                window.setTimeout(function () {
                    if (backdrop.parentNode) backdrop.parentNode.removeChild(backdrop);
                    if (previousFocus && typeof previousFocus.focus === 'function') {
                        try { previousFocus.focus(); } catch (_) { }
                    }
                    resolve(result);
                }, 200);
            }

            function onKeyDown(e) {
                if (e.key === 'Escape') {
                    e.preventDefault();
                    close(mode === 'prompt' ? null : false);
                } else if (e.key === 'Enter' && mode !== 'prompt') {
                    e.preventDefault();
                    close(mode === 'alert' ? undefined : true);
                }
            }

            document.addEventListener('keydown', onKeyDown);

            var okBtn = backdrop.querySelector('[data-action="ok"]');
            var cancelBtn = backdrop.querySelector('[data-action="cancel"]');
            var inputEl = backdrop.querySelector('#glass-dlg-input');

            if (okBtn) {
                okBtn.addEventListener('click', function () {
                    if (mode === 'prompt') close(inputEl ? inputEl.value : '');
                    else if (mode === 'confirm') close(true);
                    else close(undefined);
                });
            }
            if (cancelBtn) {
                cancelBtn.addEventListener('click', function () {
                    close(mode === 'prompt' ? null : false);
                });
            }
            if (inputEl) {
                inputEl.addEventListener('keydown', function (e) {
                    if (e.key === 'Enter') {
                        e.preventDefault();
                        close(inputEl.value);
                    }
                });
            }

            backdrop.addEventListener('click', function (e) {
                if (e.target === backdrop && mode !== 'alert') {
                    close(mode === 'prompt' ? null : false);
                }
            });

            window.requestAnimationFrame(function () {
                window.requestAnimationFrame(function () {
                    backdrop.classList.add('show');
                    if (inputEl) inputEl.focus();
                    else if (okBtn) okBtn.focus();
                });
            });
        });
    }

    // Automatically display server-side flash/error messages marked with data-glass-message
    document.addEventListener('DOMContentLoaded', function () {
        document.querySelectorAll('[data-glass-message]').forEach(function (node) {
            var msg = node.getAttribute('data-glass-message');
            var type = node.getAttribute('data-glass-type') || 'info';
            var title = node.getAttribute('data-glass-title') || undefined;
            if (msg) toast(msg, type, { title: title });
        });
    });

    return {
        toast: toast,
        success: function (msg, opts) { return toast(msg, 'success', opts); },
        error: function (msg, opts) { return toast(msg, 'error', opts); },
        warning: function (msg, opts) { return toast(msg, 'warning', opts); },
        info: function (msg, opts) { return toast(msg, 'info', opts); },
        alert: function (opts) { return openDialog('alert', typeof opts === 'string' ? { message: opts } : opts); },
        confirm: function (opts) { return openDialog('confirm', typeof opts === 'string' ? { message: opts } : opts); },
        prompt: function (opts) { return openDialog('prompt', typeof opts === 'string' ? { message: opts } : opts); }
    };
})();

