/**
 * Shared jQuery AJAX helper with CSRF (RequestVerificationToken) header injection,
 * safe HTML encoding, accessible alert rendering, and Web Audio chime notifications.
 */
window.AppAjax = (function ($) {
    'use strict';

    function getCsrfToken() {
        return $('meta[name="csrf-token"]').attr('content') || '';
    }

    function escapeHtml(value) {
        if (value === null || value === undefined) return '';
        return String(value)
            .replace(/&/g, '&amp;')
            .replace(/</g, '&lt;')
            .replace(/>/g, '&gt;')
            .replace(/"/g, '&quot;')
            .replace(/'/g, '&#39;');
    }

    function formatCurrency(amount, symbol) {
        var num = Number(amount || 0);
        return (symbol || '₹') + num.toLocaleString('en-IN', { minimumFractionDigits: 2, maximumFractionDigits: 2 });
    }

    function formatUtcDateTime(iso) {
        if (!iso) return '-';
        var raw = String(iso);
        // Ensure ISO timestamps without timezone suffix are parsed as UTC before converting to IST
        if (/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}/.test(raw) && !/[Z+-]\d{2}:?\d{2}$/i.test(raw) && !/Z$/i.test(raw)) {
            raw += 'Z';
        }
        var d = new Date(raw);
        if (isNaN(d.getTime())) return escapeHtml(iso);
        try {
            return d.toLocaleString('en-IN', {
                timeZone: 'Asia/Kolkata',
                day: '2-digit',
                month: 'short',
                year: 'numeric',
                hour: '2-digit',
                minute: '2-digit',
                hour12: true
            }) + ' IST';
        } catch (_) {
            return d.toLocaleString('en-IN', { dateStyle: 'medium', timeStyle: 'short' }) + ' IST';
        }
    }

    function showAlert(message, type, options) {
        if (window.GlassAlert && typeof window.GlassAlert.toast === 'function') {
            return window.GlassAlert.toast(message, type || 'info', options);
        }
        return null;
    }

    function confirmDialog(opts) {
        return window.GlassAlert.confirm(opts);
    }

    function promptDialog(opts) {
        return window.GlassAlert.prompt(opts);
    }

    function alertDialog(opts) {
        return window.GlassAlert.alert(opts);
    }

    function setLoading(show) {
        $('#global-loading-overlay').toggleClass('d-none', !show);
    }

    function postJson(url, data, options) {
        options = options || {};
        if (!options.silent) setLoading(true);

        return $.ajax({
            url: url,
            type: 'POST',
            contentType: 'application/json; charset=utf-8',
            dataType: 'json',
            headers: {
                'RequestVerificationToken': getCsrfToken(),
                'X-Requested-With': 'XMLHttpRequest'
            },
            data: JSON.stringify(data || {})
        }).always(function () {
            if (!options.silent) setLoading(false);
        });
    }

    function statusMeta(statusValue) {
        var map = {
            1: { label: 'Pending', icon: 'fa-clock' },
            2: { label: 'Accepted', icon: 'fa-thumbs-up' },
            3: { label: 'Preparing', icon: 'fa-fire-burner' },
            4: { label: 'Ready', icon: 'fa-bell-concierge' },
            5: { label: 'Completed', icon: 'fa-circle-check' },
            6: { label: 'Cancelled', icon: 'fa-ban' }
        };
        return map[Number(statusValue)] || { label: 'Unknown', icon: 'fa-circle-question' };
    }

    function renderStatusPill(statusValue) {
        var s = Number(statusValue) || 0;
        var meta = statusMeta(s);
        return '<span class="status-pill status-' + s + '">' +
               '<i class="fa-solid ' + meta.icon + '" aria-hidden="true"></i>' +
               escapeHtml(meta.label) + '</span>';
    }

    function dietBadge(foodType) {
        var ft = Number(foodType);
        if (ft === 2) return '<span class="diet-badge diet-nonveg"><i class="fa-solid fa-caret-up" aria-hidden="true"></i>Non-Veg</span>';
        if (ft === 3) return '<span class="diet-badge diet-egg"><i class="fa-solid fa-egg" aria-hidden="true"></i>Egg</span>';
        if (ft === 4) return '<span class="diet-badge diet-vegan"><i class="fa-solid fa-leaf" aria-hidden="true"></i>Vegan</span>';
        return '<span class="diet-badge diet-veg"><i class="fa-solid fa-circle" aria-hidden="true"></i>Veg</span>';
    }

    // Shared Admin Password Policy (mirrors server PasswordPolicyValidator exactly)
    function validatePassword(pwd) {
        var s = String(pwd || '');
        var rules = {
            len: s.length >= 8 && s.length <= 128,
            upper: /[A-Z]/.test(s),
            lower: /[a-z]/.test(s),
            digit: /[0-9]/.test(s),
            special: /[^A-Za-z0-9]/.test(s)
        };
        var error = null;
        if (s.length < 8) error = 'Password must be at least 8 characters long.';
        else if (s.length > 128) error = 'Password must not exceed 128 characters.';
        else if (!rules.upper) error = 'Password must contain at least one uppercase letter (A-Z).';
        else if (!rules.lower) error = 'Password must contain at least one lowercase letter (a-z).';
        else if (!rules.digit) error = 'Password must contain at least one number (0-9).';
        else if (!rules.special) error = 'Password must contain at least one special character (e.g. @ # $ !).';
        return { isValid: !error, error: error, rules: rules };
    }

    function bindPasswordChecklist(inputSel, listSel) {
        function update() {
            var $input = $(inputSel);
            var $list = $(listSel);
            if (!$input.length || !$list.length) return;
            var res = validatePassword($input.val());
            var hasValue = String($input.val() || '').length > 0;
            Object.keys(res.rules).forEach(function (k) {
                var ok = res.rules[k];
                var $item = $list.find('[data-rule="' + k + '"]');
                $item.toggleClass('is-pass', ok).toggleClass('is-fail', hasValue && !ok);
                $item.find('i').attr('class', ok ? 'fa-solid fa-circle-check' : 'fa-regular fa-circle');
            });
        }
        $(inputSel).on('input keyup change', update);
        update();
        return update;
    }

    return {
        getCsrfToken: getCsrfToken,
        escapeHtml: escapeHtml,
        formatCurrency: formatCurrency,
        formatUtcDateTime: formatUtcDateTime,
        showAlert: showAlert,
        confirm: confirmDialog,
        prompt: promptDialog,
        alert: alertDialog,
        initSelect: function (target, opts) { return window.GlassSelect && window.GlassSelect.init(target, opts); },
        refreshSelect: function (target) { return window.GlassSelect && window.GlassSelect.refresh(target); },
        setLoading: setLoading,
        postJson: postJson,
        statusMeta: statusMeta,
        renderStatusPill: renderStatusPill,
        dietBadge: dietBadge,
        validatePassword: validatePassword,
        bindPasswordChecklist: bindPasswordChecklist
    };
})(jQuery);

// Strong bfcache / Back-button prevention for Admin & sensitive Customer pages.
// Forces a live server check whenever the browser tries to restore a cached snapshot.
(function () {
    'use strict';
    var path = (window.location.pathname || '').toLowerCase();
    var isSensitive = /^\/(admin|orders|tables|foodcategories|fooditems|reports|guide|account|auditlogs|customer\/(menu|cart|checkout|orderconfirmation))/.test(path);
    if (!isSensitive) return;

    window.addEventListener('pageshow', function (event) {
        if (event.persisted) {
            window.location.reload();
            return;
        }
        try {
            var navEntries = window.performance && window.performance.getEntriesByType && window.performance.getEntriesByType('navigation');
            if (navEntries && navEntries.length && navEntries[0].type === 'back_forward') {
                window.location.reload();
            }
        } catch (_) { }
    });

    // Global Header Name Auto-Scroll (activates ONLY when text overflows on narrow screens)
    function refreshHeaderMarquees() {
        try {
            var prefersReduced = window.matchMedia && window.matchMedia('(prefers-reduced-motion: reduce)').matches;
            var nodes = document.querySelectorAll('.bite-marquee');
            for (var i = 0; i < nodes.length; i++) {
                var el = nodes[i];
                var primary = el.querySelector('.bite-marquee-text');
                if (!primary) continue;
                el.classList.remove('is-marquee');
                if (prefersReduced) continue;
                var overflow = primary.scrollWidth > el.clientWidth + 2;
                if (overflow) {
                    var dur = Math.max(7.5, Math.min(18, primary.scrollWidth / 28));
                    el.style.setProperty('--bite-mq-dur', dur.toFixed(1) + 's');
                    el.classList.add('is-marquee');
                }
            }
        } catch (_) { }
    }

    if (document.readyState === 'loading') {
        document.addEventListener('DOMContentLoaded', refreshHeaderMarquees, { once: true });
    } else {
        refreshHeaderMarquees();
    }
    if (document.fonts && document.fonts.ready) {
        document.fonts.ready.then(refreshHeaderMarquees);
    }
    window.addEventListener('resize', refreshHeaderMarquees);
    window.BiteRefreshMarquees = refreshHeaderMarquees;
})();

