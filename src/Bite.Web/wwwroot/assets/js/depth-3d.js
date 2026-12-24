/* ==========================================================================
   Bite Design System v2 — Careful Subtle 3D Pointer Tilt Enhancement
   Desktop-only, passive, zero interference with forms, inputs, modals,
   scrollable tables, Audit Logs, or Chart.js canvases.
   ========================================================================== */
(function () {
    'use strict';

    var prefersReduced = window.matchMedia && window.matchMedia('(prefers-reduced-motion: reduce)').matches;
    var isFinePointer = window.matchMedia && window.matchMedia('(hover: hover) and (pointer: fine)').matches;
    if (prefersReduced || !isFinePointer) return;

    // Pure display tiles ONLY — never forms, modals, tables, or chart containers
    var SELECTOR = [
        '.kpi-card',
        '.pipeline-tile',
        '.report-kpi-card',
        '.ah-kpi',
        '.flow-step',
        '.arch-node',
        '.zm-stat-badge'
    ].join(',');

    var activeEl = null;

    function resetEl(el) {
        if (!el) return;
        el.style.transform = '';
    }

    function markTargets() {
        var nodes = document.querySelectorAll(SELECTOR);
        for (var i = 0; i < nodes.length; i++) {
            nodes[i].classList.add('d3-tilt-active');
        }
    }

    if (document.readyState === 'loading') {
        document.addEventListener('DOMContentLoaded', markTargets, { once: true });
    } else {
        markTargets();
    }

    document.addEventListener('pointermove', function (e) {
        var target = e.target && e.target.closest ? e.target.closest(SELECTOR) : null;
        if (!target) {
            if (activeEl) {
                resetEl(activeEl);
                activeEl = null;
            }
            return;
        }
        // Skip tilting if user is actively inside a form control or modal
        if (target.closest('form, .modal')) {
            if (activeEl) {
                resetEl(activeEl);
                activeEl = null;
            }
            return;
        }

        if (activeEl && activeEl !== target) resetEl(activeEl);
        activeEl = target;
        if (!target.classList.contains('d3-tilt-active')) target.classList.add('d3-tilt-active');

        var rect = target.getBoundingClientRect();
        if (rect.width < 10 || rect.height < 10) return;

        var rx = (e.clientX - rect.left) / rect.width;
        var ry = (e.clientY - rect.top) / rect.height;
        var tiltY = (rx - 0.5) * 6.0;   // max ±3deg horizontal
        var tiltX = (0.5 - ry) * 5.0;   // max ±2.5deg vertical

        target.style.setProperty('--d3-mx', (rx * 100).toFixed(1) + '%');
        target.style.setProperty('--d3-my', (ry * 100).toFixed(1) + '%');
        target.style.transform =
            'perspective(880px) rotateX(' + tiltX.toFixed(2) + 'deg) rotateY(' + tiltY.toFixed(2) + 'deg) translateY(-2px)';
    }, { passive: true });

    document.addEventListener('pointerleave', function () {
        if (activeEl) {
            resetEl(activeEl);
            activeEl = null;
        }
    }, { passive: true });

    window.addEventListener('blur', function () {
        if (activeEl) {
            resetEl(activeEl);
            activeEl = null;
        }
    });
})();

