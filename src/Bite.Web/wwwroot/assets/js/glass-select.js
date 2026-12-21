/**
 * Common Reusable Designer Searchable Dropdown Library (window.GlassSelect)
 * Zero external dependencies. Automatically upgrades every <select> on the page.
 *
 * Public API:
 *   GlassSelect.init(elOrSelector, options?)  -> upgrades one <select>
 *   GlassSelect.refresh(elOrSelector)         -> syncs UI after programmatic value/option changes
 *   GlassSelect.initAll(container?)           -> upgrades all <select> inside container (default document)
 *   GlassSelect.closeAll()                    -> closes any open dropdown portal
 */
window.GlassSelect = (function () {
    'use strict';

    var activeInstance = null;
    var instanceMap = new WeakMap();
    var globalEventsBound = false;

    function escapeHtml(v) {
        if (v === null || v === undefined) return '';
        return String(v)
            .replace(/&/g, '&amp;')
            .replace(/</g, '&lt;')
            .replace(/>/g, '&gt;')
            .replace(/"/g, '&quot;')
            .replace(/'/g, '&#39;');
    }

    function resolveElements(target) {
        if (!target) return [];
        if (typeof target === 'string') return Array.prototype.slice.call(document.querySelectorAll(target));
        if (target instanceof Element) return [target];
        if (target.length !== undefined) return Array.prototype.slice.call(target);
        return [];
    }

    function bindGlobalEvents() {
        if (globalEventsBound) return;
        globalEventsBound = true;

        document.addEventListener('pointerdown', function (e) {
            if (!activeInstance) return;
            if (activeInstance.wrap.contains(e.target)) return;
            if (activeInstance.portal && activeInstance.portal.contains(e.target)) return;
            activeInstance.close();
        });

        // Prevent Bootstrap 5 modal FocusTrap from stealing focus away from the dropdown portal search input
        document.addEventListener('focusin', function (e) {
            if (activeInstance && activeInstance.portal && activeInstance.portal.contains(e.target)) {
                e.stopImmediatePropagation();
            }
        }, true);

        window.addEventListener('resize', function () {
            if (activeInstance) activeInstance.position();
        });

        document.addEventListener('scroll', function (e) {
            if (!activeInstance || !activeInstance.portal) return;
            if (activeInstance.portal.contains(e.target)) return;
            activeInstance.position();
        }, true);

        document.addEventListener('keydown', function (e) {
            if (e.key === 'Escape' && activeInstance) {
                e.preventDefault();
                e.stopPropagation();
                activeInstance.close(true);
            }
        }, true);
    }

    function createInstance(select, options) {
        if (instanceMap.has(select)) {
            var existing = instanceMap.get(select);
            existing.syncLabel();
            return existing;
        }
        if (select.multiple || select.hasAttribute('data-native-select')) return null;

        bindGlobalEvents();
        options = options || {};

        var wrap = document.createElement('div');
        wrap.className = 'gs-wrap';

        var trigger = document.createElement('button');
        trigger.type = 'button';
        trigger.className = 'gs-trigger';
        trigger.setAttribute('role', 'combobox');
        trigger.setAttribute('aria-haspopup', 'listbox');
        trigger.setAttribute('aria-expanded', 'false');
        if (select.id) trigger.setAttribute('data-gs-for', select.id);

        var labelSpan = document.createElement('span');
        labelSpan.className = 'gs-label';
        var chevron = document.createElement('i');
        chevron.className = 'fa-solid fa-chevron-down gs-chevron';
        chevron.setAttribute('aria-hidden', 'true');

        trigger.appendChild(labelSpan);
        trigger.appendChild(chevron);

        select.parentNode.insertBefore(wrap, select);
        wrap.appendChild(trigger);
        wrap.appendChild(select);
        select.classList.add('gs-native-hidden');
        select.tabIndex = -1;

        var inst = {
            select: select,
            wrap: wrap,
            trigger: trigger,
            labelSpan: labelSpan,
            portal: null,
            searchInput: null,
            optionsList: null,
            highlightIdx: -1,
            filteredOptions: [],
            isOpen: false,

            syncLabel: function () {
                var opt = select.options[select.selectedIndex];
                var text = opt ? opt.text : (options.placeholder || 'Select...');
                labelSpan.textContent = text;
                labelSpan.classList.toggle('is-placeholder', !opt || opt.value === '');
                trigger.disabled = !!select.disabled;
            },

            position: function () {
                if (!this.portal) return;
                var rect = trigger.getBoundingClientRect();
                var vh = window.innerHeight || document.documentElement.clientHeight;
                var vw = window.innerWidth || document.documentElement.clientWidth;
                var menuW = Math.max(rect.width, 180);
                var left = Math.min(Math.max(8, rect.left), Math.max(8, vw - menuW - 8));

                this.portal.style.width = menuW + 'px';
                this.portal.style.left = left + 'px';

                var spaceBelow = vh - rect.bottom - 10;
                var spaceAbove = rect.top - 10;
                var desiredH = Math.min(310, this.portal.scrollHeight || 260);
                var openUp = spaceBelow < Math.min(200, desiredH) && spaceAbove > spaceBelow;

                this.portal.classList.toggle('open-up', openUp);
                if (openUp) {
                    this.portal.style.top = 'auto';
                    this.portal.style.bottom = (vh - rect.top + 6) + 'px';
                } else {
                    this.portal.style.bottom = 'auto';
                    this.portal.style.top = (rect.bottom + 6) + 'px';
                }
            },

            renderOptions: function (query) {
                var self = this;
                var q = (query || '').trim().toLowerCase();
                var all = Array.prototype.slice.call(select.options);
                self.filteredOptions = all.filter(function (o) {
                    return !q || o.text.toLowerCase().indexOf(q) !== -1 || o.value.toLowerCase().indexOf(q) !== -1;
                });

                if (self.filteredOptions.length === 0) {
                    self.optionsList.innerHTML = '<li class="gs-empty"><i class="fa-regular fa-face-meh me-1" aria-hidden="true"></i>No matching options</li>';
                    self.highlightIdx = -1;
                    return;
                }

                var html = self.filteredOptions.map(function (o, i) {
                    var selected = o.value === select.value && o.text === (select.options[select.selectedIndex] ? select.options[select.selectedIndex].text : '');
                    var cls = 'gs-option' + (selected ? ' selected' : '') + (o.disabled ? ' disabled' : '');
                    return '<li class="' + cls + '" role="option" aria-selected="' + String(selected) + '" data-idx="' + i + '">' +
                        '<span>' + escapeHtml(o.text) + '</span>' +
                        '<i class="fa-solid fa-check gs-check" aria-hidden="true"></i></li>';
                }).join('');
                self.optionsList.innerHTML = html;

                self.highlightIdx = -1;
                var items = self.optionsList.querySelectorAll('.gs-option');
                Array.prototype.forEach.call(items, function (li) {
                    li.addEventListener('click', function () {
                        var idx = Number(li.getAttribute('data-idx'));
                        var targetOpt = self.filteredOptions[idx];
                        if (!targetOpt || targetOpt.disabled) return;
                        self.selectOption(targetOpt);
                    });
                });
            },

            selectOption: function (opt) {
                var changed = select.value !== opt.value;
                select.value = opt.value;
                this.syncLabel();
                this.close(true);
                if (changed) {
                    select.dispatchEvent(new Event('change', { bubbles: true }));
                    if (window.jQuery) {
                        window.jQuery(select).trigger('change');
                    }
                }
            },

            moveHighlight: function (delta) {
                var items = this.optionsList ? this.optionsList.querySelectorAll('.gs-option:not(.disabled)') : [];
                if (!items.length) return;
                this.highlightIdx = (this.highlightIdx + delta + items.length) % items.length;
                Array.prototype.forEach.call(items, function (el, idx) {
                    el.classList.toggle('highlighted', idx === this.highlightIdx);
                    if (idx === this.highlightIdx) el.scrollIntoView({ block: 'nearest' });
                }, this);
            },

            open: function () {
                if (select.disabled || this.isOpen) return;
                if (activeInstance && activeInstance !== this) activeInstance.close();

                var self = this;
                this.isOpen = true;
                activeInstance = this;
                wrap.classList.add('open');
                trigger.setAttribute('aria-expanded', 'true');

                var portal = document.createElement('div');
                portal.className = 'gs-portal';

                var showSearch = options.searchable !== false;
                var searchHtml = showSearch
                    ? '<div class="gs-search-wrap">' +
                      '<i class="fa-solid fa-magnifying-glass gs-search-icon" aria-hidden="true"></i>' +
                      '<input type="text" class="gs-search" autocomplete="off" placeholder="' + escapeHtml(options.searchPlaceholder || 'Search options...') + '" aria-label="Search dropdown options" />' +
                      '<button type="button" class="gs-search-clear" aria-label="Clear search"><i class="fa-solid fa-xmark"></i></button>' +
                      '</div>'
                    : '';

                portal.innerHTML = searchHtml + '<ul class="gs-options" role="listbox"></ul>';
                // Mount inside nearest Bootstrap .modal (sibling of .modal-dialog) so FocusTrap natively allows typing
                var modalHost = select.closest('.modal');
                (modalHost || document.body).appendChild(portal);

                this.portal = portal;
                this.searchInput = portal.querySelector('.gs-search');
                this.optionsList = portal.querySelector('.gs-options');
                var clearBtn = portal.querySelector('.gs-search-clear');

                this.renderOptions('');
                this.position();

                window.requestAnimationFrame(function () {
                    window.requestAnimationFrame(function () {
                        if (self.portal) self.portal.classList.add('show');
                        if (self.searchInput) {
                            try { self.searchInput.focus({ preventScroll: true }); }
                            catch (_) { self.searchInput.focus(); }
                        }
                    });
                });

                if (this.searchInput) {
                    this.searchInput.addEventListener('input', function () {
                        var v = self.searchInput.value;
                        if (clearBtn) clearBtn.classList.toggle('visible', v.length > 0);
                        self.renderOptions(v);
                        self.position();
                    });
                    this.searchInput.addEventListener('keydown', function (e) {
                        if (e.key === 'ArrowDown') { e.preventDefault(); self.moveHighlight(1); }
                        else if (e.key === 'ArrowUp') { e.preventDefault(); self.moveHighlight(-1); }
                        else if (e.key === 'Enter') {
                            e.preventDefault();
                            var items = self.optionsList.querySelectorAll('.gs-option:not(.disabled)');
                            if (self.highlightIdx >= 0 && items[self.highlightIdx]) {
                                items[self.highlightIdx].click();
                            } else if (items.length === 1) {
                                items[0].click();
                            }
                        }
                    });
                }
                if (clearBtn) {
                    clearBtn.addEventListener('click', function () {
                        self.searchInput.value = '';
                        clearBtn.classList.remove('visible');
                        self.renderOptions('');
                        self.searchInput.focus();
                    });
                }
            },

            close: function (restoreFocus) {
                if (!this.isOpen) return;
                this.isOpen = false;
                if (activeInstance === this) activeInstance = null;
                wrap.classList.remove('open');
                trigger.setAttribute('aria-expanded', 'false');

                var p = this.portal;
                this.portal = null;
                this.searchInput = null;
                this.optionsList = null;
                if (p) {
                    p.classList.remove('show');
                    window.setTimeout(function () {
                        if (p.parentNode) p.parentNode.removeChild(p);
                    }, 180);
                }
                if (restoreFocus) {
                    try { trigger.focus(); } catch (_) { }
                }
            }
        };

        trigger.addEventListener('click', function () {
            if (inst.isOpen) inst.close();
            else inst.open();
        });

        trigger.addEventListener('keydown', function (e) {
            if (e.key === 'ArrowDown' || e.key === 'ArrowUp' || e.key === 'Enter' || e.key === ' ') {
                e.preventDefault();
                if (!inst.isOpen) inst.open();
            }
        });

        // Keep synced when native value changes or options are populated via AJAX
        select.addEventListener('change', function () { inst.syncLabel(); });
        var observer = new MutationObserver(function () {
            inst.syncLabel();
            if (inst.isOpen && inst.optionsList) {
                inst.renderOptions(inst.searchInput ? inst.searchInput.value : '');
                inst.position();
            }
        });
        observer.observe(select, { childList: true, attributes: true, attributeFilter: ['disabled'] });

        inst.syncLabel();
        instanceMap.set(select, inst);
        return inst;
    }

    function init(target, options) {
        var els = resolveElements(target);
        return els.map(function (el) {
            return el.tagName === 'SELECT' ? createInstance(el, options) : null;
        });
    }

    function refresh(target) {
        resolveElements(target).forEach(function (el) {
            var inst = instanceMap.get(el);
            if (inst) inst.syncLabel();
        });
    }

    function initAll(container) {
        var root = container || document;
        var selects = root.querySelectorAll('select');
        Array.prototype.forEach.call(selects, function (sel) {
            createInstance(sel);
        });
    }

    function closeAll() {
        if (activeInstance) activeInstance.close();
    }

    // Intercept programmatic jQuery .val(...) on <select> so trigger labels update automatically
    if (window.jQuery && !window.jQuery._gsValPatched) {
        window.jQuery._gsValPatched = true;
        var origVal = window.jQuery.fn.val;
        window.jQuery.fn.val = function () {
            var result = origVal.apply(this, arguments);
            if (arguments.length > 0) {
                this.each(function () {
                    if (this.tagName === 'SELECT') {
                        var inst = instanceMap.get(this);
                        if (inst) inst.syncLabel();
                    }
                });
            }
            return result;
        };
    }

    // Auto-initialize every <select> on DOM ready and inside Bootstrap modals
    document.addEventListener('DOMContentLoaded', function () {
        initAll(document);
        document.addEventListener('shown.bs.modal', function (e) {
            initAll(e.target);
            if (e.target) {
                e.target.querySelectorAll('select').forEach(function (sel) {
                    refresh(sel);
                });
            }
        });
        document.addEventListener('hidden.bs.modal', function () {
            closeAll();
        });
    });

    return {
        init: init,
        refresh: refresh,
        initAll: initAll,
        closeAll: closeAll
    };
})();

