(function ($) {
    'use strict';

    var activeDiet = 'all';
    var currentCard = null;
    var currentItem = null;
    var sheetQty = 1;
    var lastFocusEl = null;
    var heroVideo = null;
    var heroImg = null;
    var activeCatId = null;

    function applyFilters() {
        var rawTerm = ($('#menu-search').val() || '').trim();
        var term = rawTerm.toLowerCase();
        $('#menu-search-clear').toggleClass('d-none', !rawTerm);
        var totalVisible = 0;

        $('.zm-cat-section').each(function () {
            var $section = $(this);
            var catId = String($section.data('section-cat'));
            var secVisible = 0;

            $section.find('.menu-item-col').each(function () {
                var $el = $(this);
                var diet = String($el.data('diet'));
                var name = String($el.attr('data-name-lc') || '');
                var desc = String($el.attr('data-desc-lc') || '');
                var catName = String($el.attr('data-cat-name') || '').toLowerCase();

                var matchDiet = activeDiet === 'all' || diet === activeDiet;
                var matchTerm = !term || name.indexOf(term) !== -1 || desc.indexOf(term) !== -1 || catName.indexOf(term) !== -1;

                var show = matchDiet && matchTerm;
                $el.toggleClass('d-none', !show);
                if (show) { secVisible++; totalVisible++; }
            });

            $section.toggleClass('d-none', secVisible === 0);
            $section.find('[data-cat-count="' + catId + '"]').text(secVisible + (secVisible === 1 ? ' item' : ' items'));
        });

        $('#menu-empty-state').toggleClass('d-none', totalVisible > 0);
    }

    function updateCartBadges(totalCount, subtotalAmount) {
        var count = Number(totalCount || 0);
        $('#header-cart-count').text(count);
        $('#sticky-cart-count').text(count);
        $('#sticky-cart-label').text(count === 1 ? 'ITEM' : 'ITEMS');
        if (typeof subtotalAmount === 'number') {
            $('#sticky-cart-total').text(AppAjax.formatCurrency(subtotalAmount));
        }
        $('#sticky-cart-bar').toggleClass('d-none', count <= 0);
        $('.customer-menu-page').toggleClass('has-cart-bar', count > 0);
    }

    function setActiveCategoryUI(catId) {
        if (!catId || String(catId) === String(activeCatId)) return;
        activeCatId = String(catId);
        $('.zm-side-link, .zm-jump-item').removeClass('active');
        $('.zm-side-link[data-jump-cat="' + activeCatId + '"], .zm-jump-item[data-jump-cat="' + activeCatId + '"]').addClass('active');
    }

    function jumpToCategory(catId) {
        var section = document.getElementById('cat-section-' + catId);
        if (!section) return;
        setActiveCategoryUI(catId);
        closeJumpSheet();
        var topOffset = window.innerWidth >= 992 ? 148 : 142;
        var targetY = section.getBoundingClientRect().top + window.scrollY - topOffset;
        window.scrollTo({ top: Math.max(0, targetY), behavior: 'smooth' });
        $(section).addClass('is-flash');
        window.setTimeout(function () { $(section).removeClass('is-flash'); }, 900);
    }

    function openJumpSheet() {
        var backdrop = document.getElementById('zm-jump-backdrop');
        if (backdrop) backdrop.removeAttribute('inert');
        $('#zm-jump-backdrop').addClass('is-open').attr('aria-hidden', 'false');
        $('#zm-jump-fab').attr('aria-expanded', 'true');
    }

    function closeJumpSheet() {
        var backdrop = document.getElementById('zm-jump-backdrop');
        var fab = document.getElementById('zm-jump-fab');
        if (backdrop && document.activeElement && backdrop.contains(document.activeElement)) {
            if (typeof document.activeElement.blur === 'function') document.activeElement.blur();
            if (fab && typeof fab.focus === 'function') {
                try { fab.focus({ preventScroll: true }); } catch (_) { }
            }
        }
        $('#zm-jump-backdrop').removeClass('is-open').attr('aria-hidden', 'true');
        if (backdrop) backdrop.setAttribute('inert', '');
        $('#zm-jump-fab').attr('aria-expanded', 'false');
    }

    function initScrollSpy() {
        if (!('IntersectionObserver' in window)) return;
        var sections = document.querySelectorAll('.zm-cat-section');
        if (!sections.length) return;
        var observer = new IntersectionObserver(function (entries) {
            var best = null;
            entries.forEach(function (entry) {
                if (entry.isIntersecting) {
                    if (!best || entry.boundingClientRect.top < best.boundingClientRect.top) {
                        best = entry;
                    }
                }
            });
            if (best) setActiveCategoryUI(best.target.getAttribute('data-section-cat'));
        }, { rootMargin: '-25% 0px -60% 0px', threshold: [0.05, 0.25] });
        sections.forEach(function (sec) { observer.observe(sec); });
    }

    function updateNoteCount() {
        $('#cs-note-count').text(($('#cs-cooking-note').val() || '').length + '/140');
    }

    function getSelectedVariant() {
        if (!currentItem || !currentItem.customOptions || !currentItem.customOptions.length) return { value: '', extra: 0 };
        var $checked = $('input[name="cs-variant"]:checked');
        if (!$checked.length) return { value: currentItem.defaultVariant || '', extra: 0 };
        return {
            value: String($checked.val() || ''),
            extra: Number($checked.attr('data-extra') || 0)
        };
    }

    function renderVariantOptions(item) {
        var $sec = $('#cs-variant-section');
        var $list = $('#cs-variant-options');
        var options = (item && Array.isArray(item.customOptions)) ? item.customOptions : [];
        if (!options.length) { $sec.addClass('d-none'); $list.empty(); return; }

        $('#cs-variant-heading').text(item.optionGroup || 'Choose Option');
        $('#cs-variant-sub').text('Select one preference for this dish');

        var normalized = options.map(function (o, idx) {
            var lbl = String(o.label || '').trim();
            var isGreen = /green|jain|sourdough|vegan|herb/i.test(lbl);
            return {
                id: 'var-opt-' + idx,
                value: lbl,
                title: lbl,
                sub: String(o.description || '').trim(),
                extra: Number(o.extraPrice || 0),
                icon: isGreen ? 'fa-leaf' : (/bread|croissant|panini/i.test(lbl) ? 'fa-bread-slice' : 'fa-utensils'),
                iconClass: isGreen ? 'cs-pref-jain' : 'cs-pref-regular'
            };
        }).filter(function (o) { return o.title.length > 0; });

        if (!normalized.length) { $sec.addClass('d-none'); $list.empty(); return; }
        var chosen = item.variant || normalized[0].value;
        if (!normalized.some(function (o) { return o.value === chosen; })) chosen = normalized[0].value;

        var html = '';
        normalized.forEach(function (opt) {
            var isChecked = opt.value === chosen;
            var priceTag = opt.extra > 0
                ? '<span class="cs-extra-price">+' + AppAjax.escapeHtml(item.currency) + opt.extra.toFixed(0) + '</span>'
                : '<span class="cs-free-tag">Included</span>';
            var subHtml = opt.sub ? '<span class="cs-radio-sub d-block">' + AppAjax.escapeHtml(opt.sub) + '</span>' : '';
            html +=
                '<label class="cs-radio-card ' + (isChecked ? 'is-selected' : '') + '" for="' + opt.id + '">' +
                '<input type="radio" id="' + opt.id + '" name="cs-variant" value="' + AppAjax.escapeHtml(opt.value) + '" data-extra="' + opt.extra.toFixed(2) + '" ' + (isChecked ? 'checked' : '') + ' class="cs-radio-input" autocomplete="off" />' +
                '<span class="cs-radio-left">' +
                '<span class="cs-pref-icon ' + opt.iconClass + '" aria-hidden="true"><i class="fa-solid ' + opt.icon + '"></i></span>' +
                '<span><span class="cs-radio-title d-block">' + AppAjax.escapeHtml(opt.title) + '</span>' + subHtml + '</span>' +
                '</span>' +
                '<span class="cs-radio-meta">' + priceTag + '<span class="cs-radio-ring" aria-hidden="true"></span></span>' +
                '</label>';
        });
        $list.html(html);
        $sec.removeClass('d-none');
    }

    function updateItemAction(itemId, qty, pref, note, variant) {
        var $card = $('.dish-card[data-id="' + itemId + '"]');
        var $wraps = $('.menu-cart-action[data-id="' + itemId + '"]');
        if (!$wraps.length) return;

        var count = Math.max(0, Number(qty || 0));
        $wraps.find('.zm-step-val').text(count);
        $wraps.find('.btn-open-customise').toggleClass('d-none', count > 0);
        $wraps.find('.zm-stepper').toggleClass('d-none', count <= 0);
        var isCustomisable = String($card.attr('data-is-customisable')) === '1';
        var $hints = $wraps.find('.zm-cust-hint');
        if (count > 0) {
            $hints.text('Tap to edit').addClass('is-edit').removeClass('d-none');
        } else if (isCustomisable) {
            $hints.text('Customisable').removeClass('is-edit d-none');
        } else {
            $hints.addClass('d-none').removeClass('is-edit');
        }

        if ($card.length) {
            if (typeof pref === 'string') $card.attr('data-pref', pref);
            if (typeof note === 'string') $card.attr('data-note', note);
            if (typeof variant === 'string') $card.attr('data-variant', variant);
            var isJain = (typeof pref === 'string' ? pref : $card.attr('data-pref')) === 'Jain';
            $card.find('[data-pref-pill="' + itemId + '"]').toggleClass('d-none', !(count > 0 && isJain));
            var curVar = typeof variant === 'string' ? variant : String($card.attr('data-variant') || '');
            var varLabel = curVar ? curVar.replace(' Bread', '') : '';
            $card.find('[data-var-pill="' + itemId + '"]').text(varLabel).toggleClass('d-none', !(count > 0 && varLabel));
        }
    }

    function sendCartUpdate(payload, $controls, onSuccess) {
        if ($controls) $controls.prop('disabled', true);
        AppAjax.postJson('/Customer/UpdateCart', payload, { silent: true })
            .done(function (res) {
                if (res && res.success && res.data) {
                    updateCartBadges(res.data.totalItemCount, Number(res.data.subtotal || 0));
                    var items = res.data.items || [];
                    var match = items.find(function (x) { return Number(x.foodItemId) === Number(payload.foodItemId); });
                    updateItemAction(
                        Number(payload.foodItemId),
                        match ? match.quantity : 0,
                        match ? match.preference : 'Regular',
                        match ? (match.cookingRequest || '') : '',
                        match ? (match.variant || '') : ''
                    );
                    if (typeof onSuccess === 'function') onSuccess(res.data, match);
                } else {
                    AppAjax.showAlert((res && res.message) || 'Could not update cart.', 'danger');
                }
            })
            .fail(function (xhr) {
                var msg = (xhr.responseJSON && xhr.responseJSON.message) || 'Could not update cart.';
                AppAjax.showAlert(msg, 'danger');
            })
            .always(function () {
                if ($controls) $controls.prop('disabled', false);
            });
    }

    function syncNoteChipHighlights() {
        updateNoteCount();
    }

    function updateSheetFooterButton() {
        if (!currentItem) return;
        $('#cs-qty-val').text(sheetQty);
        var variantSel = getSelectedVariant();
        var effectiveUnit = Number(currentItem.price || 0) + Number(variantSel.extra || 0);
        $('#cs-unit-price').text(AppAjax.formatCurrency(effectiveUnit, currentItem.currency));
        var total = effectiveUnit * sheetQty;
        var verb = currentItem.existingQty > 0 ? 'Update item' : 'Add item';
        $('#cs-confirm-add-btn').text(verb + '  •  ' + AppAjax.formatCurrency(total, currentItem.currency));
    }

    function renderFssaiIcon(foodType) {
        var ft = Number(foodType);
        if (ft === 2) return '<span class="fssai-mark fssai-nonveg" aria-hidden="true"></span>';
        if (ft === 3) return '<span class="fssai-mark fssai-egg" aria-hidden="true"></span>';
        return '<span class="fssai-mark fssai-veg" aria-hidden="true"></span>';
    }

    function showHeroImageFallback(imgUrl, altText) {
        if (heroVideo) {
            try { heroVideo.pause(); } catch (_) { }
            heroVideo.removeAttribute('src');
            heroVideo.load();
            $(heroVideo).addClass('d-none');
        }
        $('#cs-mute-btn, #cs-live-video-badge').addClass('d-none');
        if (heroImg) {
            var isSvg = String(imgUrl || '').toLowerCase().endsWith('.svg');
            $(heroImg).attr('src', imgUrl).attr('alt', altText || '').toggleClass('is-svg-art', isSvg).removeClass('d-none');
        }
    }

    function setupHeroMedia(item) {
        var imgUrl = item.img || '/assets/images/food-main.svg';
        if (item.video && heroVideo) {
            $(heroImg).addClass('d-none');
            $(heroVideo).removeClass('d-none');
            heroVideo.muted = true;
            heroVideo.loop = true;
            heroVideo.src = item.video;
            $('#cs-mute-btn').removeClass('d-none').attr('aria-label', 'Unmute video')
                .html('<i class="fa-solid fa-volume-xmark" aria-hidden="true"></i><span>Muted</span>');
            $('#cs-live-video-badge').removeClass('d-none');
            heroVideo.load();
            var p = heroVideo.play();
            if (p && typeof p.catch === 'function') {
                p.catch(function () { /* mobile autoplay guard: user can tap video */ });
            }
        } else {
            showHeroImageFallback(imgUrl, item.name);
        }
    }

    function openCustomiseSheet($card) {
        if (!$card || !$card.length || String($card.attr('data-available')) !== '1') return;

        lastFocusEl = document.activeElement;
        currentCard = $card;
        var existingQty = Number($card.find('.zm-step-val').first().text() || 0);
        var id = Number($card.data('id'));

        var rawOpts = String($card.attr('data-options-json') || '');
        var parsedOpts = [];
        if (rawOpts) {
            try { var arr = JSON.parse(rawOpts); if (Array.isArray(arr)) parsedOpts = arr; } catch (_) { parsedOpts = []; }
        }
        currentItem = {
            id: id,
            name: String($card.attr('data-name') || ''),
            desc: String($card.attr('data-desc') || ''),
            price: Number($card.attr('data-price') || 0),
            currency: String($card.attr('data-currency') || '₹'),
            img: String($card.attr('data-img') || '/assets/images/food-main.svg'),
            video: String($card.attr('data-video') || ''),
            prep: Number($card.attr('data-prep') || 0),
            showPrep: String($card.attr('data-show-prep')) === '1',
            featured: String($card.attr('data-featured')) === '1',
            supportsJain: String($card.attr('data-supports-jain')) === '1',
            optionGroup: String($card.attr('data-option-group') || 'Choose Option'),
            customOptions: parsedOpts,
            defaultVariant: String($card.attr('data-default-variant') || ''),
            diet: Number($card.data('diet')),
            dietLabel: String($card.attr('data-diet-label') || 'Veg'),
            pref: String($card.attr('data-pref') || 'Regular'),
            variant: String($card.attr('data-variant') || ''),
            note: String($card.attr('data-note') || ''),
            existingQty: existingQty
        };

        sheetQty = existingQty > 0 ? existingQty : 1;

        setupHeroMedia(currentItem);
        $('#cs-diet-mark').html(renderFssaiIcon(currentItem.diet));
        $('#cs-diet-text').text(currentItem.dietLabel);
        $('#cs-bestseller-tag').toggleClass('d-none', !currentItem.featured);
        $('#cs-dish-title').text(currentItem.name);
        $('#cs-unit-price').text(AppAjax.formatCurrency(currentItem.price, currentItem.currency));
        $('#cs-dish-desc').text(currentItem.desc || 'Prepared fresh to order in our kitchen.');

        if (currentItem.showPrep && currentItem.prep > 0) {
            $('#cs-prep-time').html('<i class="fa-regular fa-clock" aria-hidden="true"></i>' + currentItem.prep + ' mins').removeClass('d-none');
        } else {
            $('#cs-prep-time').addClass('d-none');
        }

        renderVariantOptions(currentItem);

        $('#cs-prep-section').toggleClass('d-none', !currentItem.supportsJain);
        $('#pref-jain-card').toggleClass('d-none', !currentItem.supportsJain);
        var chosenPref = currentItem.supportsJain && currentItem.pref === 'Jain' ? 'Jain' : 'Regular';
        $('input[name="cs-preparation"][value="' + chosenPref + '"]').prop('checked', true);
        $('#cs-prep-section .cs-radio-card').removeClass('is-selected');
        $('input[name="cs-preparation"]:checked').closest('.cs-radio-card').addClass('is-selected');

        $('#cs-cooking-note').val(currentItem.note || '');
        updateNoteCount();
        updateSheetFooterButton();

        var body = document.querySelector('#cs-sheet-panel .cs-body');
        if (body) body.scrollTop = 0;

        var backdropEl = document.getElementById('customise-backdrop');
        if (backdropEl) backdropEl.removeAttribute('inert');
        $('#customise-backdrop').attr('aria-hidden', 'false').addClass('is-open');
        $('body').css('overflow', 'hidden');
        window.setTimeout(function () { $('#cs-close-btn').trigger('focus'); }, 60);
    }

    function closeCustomiseSheet() {
        var $backdrop = $('#customise-backdrop');
        if (!$backdrop.hasClass('is-open')) return;
        var backdropEl = $backdrop[0];
        if (backdropEl && document.activeElement && backdropEl.contains(document.activeElement)) {
            if (typeof document.activeElement.blur === 'function') document.activeElement.blur();
        }
        if (lastFocusEl && typeof lastFocusEl.focus === 'function') {
            try { lastFocusEl.focus({ preventScroll: true }); } catch (_) { }
        }
        $backdrop.removeClass('is-open').attr('aria-hidden', 'true');
        if (backdropEl) backdropEl.setAttribute('inert', '');
        $('body').css('overflow', '');
        if (heroVideo) {
            try { heroVideo.pause(); } catch (_) { }
            heroVideo.removeAttribute('src');
            heroVideo.load();
        }
    }

    $(function () {
        heroVideo = document.getElementById('cs-hero-video');
        heroImg = document.getElementById('cs-hero-img');

        // Auto fallback to crisp dish image if video URL fails / 404s
        if (heroVideo) {
            heroVideo.addEventListener('error', function () {
                if (currentItem) showHeroImageFallback(currentItem.img, currentItem.name);
            });
            heroVideo.addEventListener('click', function () {
                if (heroVideo.paused) heroVideo.play().catch(function () { });
                else heroVideo.pause();
            });
        }

        // Mute / Unmute toggle inside Hero Video Stage
        $('#cs-mute-btn').on('click', function (e) {
            e.preventDefault();
            e.stopPropagation();
            if (!heroVideo) return;
            heroVideo.muted = !heroVideo.muted;
            var isMuted = heroVideo.muted;
            $(this).attr('aria-label', isMuted ? 'Unmute video' : 'Mute video')
                .html('<i class="fa-solid ' + (isMuted ? 'fa-volume-xmark' : 'fa-volume-high') + '" aria-hidden="true"></i><span>' + (isMuted ? 'Muted' : 'Sound') + '</span>');
        });

        // Init Zomato scroll spy
        initScrollSpy();

        // Jump button & Category list
        $('#zm-jump-fab').on('click', function () {
            if ($('#zm-jump-backdrop').hasClass('is-open')) closeJumpSheet();
            else openJumpSheet();
        });
        $('#zm-jump-close').on('click', closeJumpSheet);
        $('#zm-jump-backdrop').on('click', function (e) { if (e.target === this) closeJumpSheet(); });
        $(document).on('click', '[data-jump-cat]', function () {
            jumpToCategory($(this).data('jump-cat'));
        });

        // Inline Zomato "read more" expand/collapse (never triggers modal!)
        $(document).on('click', '.zm-read-more-btn', function (e) {
            e.preventDefault();
            e.stopPropagation();
            var $btn = $(this);
            var $wrap = $btn.closest('.zm-desc-wrap');
            var expanded = String($wrap.attr('data-expanded')) === '1';
            $wrap.attr('data-expanded', expanded ? '0' : '1');
            $btn.text(expanded ? 'read more' : 'show less').attr('aria-expanded', expanded ? 'false' : 'true');
        });

        // Dietary filter chips
        $('.filter-diet').on('click', function () {
            var $btn = $(this);
            activeDiet = String($btn.data('diet'));
            $('.filter-diet').removeClass('active');
            $btn.addClass('active');
            applyFilters();
        });

        // Search
        $('#menu-search').on('input', applyFilters);
        $('#menu-search-clear').on('click', function () {
            $('#menu-search').val('').trigger('focus');
            applyFilters();
        });
        $('#btn-clear-menu-filters').on('click', function () {
            $('#menu-search').val('');
            activeDiet = 'all';
            $('.filter-diet').removeClass('active');
            $('.filter-diet[data-diet="all"]').addClass('active');
            applyFilters();
        });

        // Tap ADD OR dish card -> open sheet with autoplaying video (or image fallback)
        $(document).on('click', '.btn-open-customise', function (e) {
            e.preventDefault();
            e.stopPropagation();
            openCustomiseSheet($(this).closest('.dish-card'));
        });
        $(document).on('click', '.dish-card', function (e) {
            if ($(e.target).closest('.zm-stepper, .zm-read-more-btn, .btn-open-customise').length) return;
            openCustomiseSheet($(this));
        });
        $(document).on('keydown', '.dish-card', function (e) {
            if (e.target !== this) return;
            if (e.key === 'Enter' || e.key === ' ') {
                e.preventDefault();
                openCustomiseSheet($(this));
            }
        });

        // Direct +/- stepper
        $(document).on('click', '.btn-qty-step', function (e) {
            e.preventDefault();
            e.stopPropagation();
            var $btn = $(this);
            var itemId = Number($btn.data('id'));
            var delta = Number($btn.data('delta'));
            sendCartUpdate({ foodItemId: itemId, delta: delta }, $btn.closest('.menu-cart-action').find('button'));
        });

        // Sheet close / Esc / swipe-down
        $('#cs-close-btn').on('click', closeCustomiseSheet);
        $('#customise-backdrop').on('click', function (e) { if (e.target === this) closeCustomiseSheet(); });
        $(document).on('keydown', function (e) {
            if (e.key === 'Escape') {
                if ($('#customise-backdrop').hasClass('is-open')) closeCustomiseSheet();
                else if ($('#zm-jump-backdrop').hasClass('is-open')) closeJumpSheet();
            }
        });

        var touchStartY = null;
        $('#cs-sheet-panel').on('touchstart', function (e) {
            var body = this.querySelector('.cs-body');
            if (body && body.scrollTop === 0) touchStartY = e.originalEvent.touches[0].clientY;
        }).on('touchmove', function (e) {
            if (touchStartY === null) return;
            if (e.originalEvent.touches[0].clientY - touchStartY > 95) {
                touchStartY = null;
                closeCustomiseSheet();
            }
        }).on('touchend', function () { touchStartY = null; });

        $(document).on('change', 'input[name="cs-preparation"]', function () {
            $('#cs-prep-section .cs-radio-card').removeClass('is-selected');
            $(this).closest('.cs-radio-card').addClass('is-selected');
        });
        $(document).on('change', 'input[name="cs-variant"]', function () {
            $('#cs-variant-section .cs-radio-card').removeClass('is-selected');
            $(this).closest('.cs-radio-card').addClass('is-selected');
            updateSheetFooterButton();
        });

        $('#cs-cooking-note').on('input', updateNoteCount);

        $('#cs-qty-minus').on('click', function () { sheetQty = Math.max(1, sheetQty - 1); updateSheetFooterButton(); });
        $('#cs-qty-plus').on('click', function () { sheetQty = Math.min(50, sheetQty + 1); updateSheetFooterButton(); });

        $('#cs-confirm-add-btn').on('click', function () {
            if (!currentItem) return;
            var pref = currentItem.supportsJain ? String($('input[name="cs-preparation"]:checked').val() || 'Regular') : 'Regular';
            var variantSel = getSelectedVariant();
            var note = ($('#cs-cooking-note').val() || '').trim();
            sendCartUpdate({
                foodItemId: currentItem.id,
                quantity: sheetQty,
                preference: pref,
                variant: variantSel.value || null,
                cookingRequest: note
            }, $(this), function () {
                var addedName = currentItem.name;
                var tags = [];
                if (variantSel.value === 'Sourdough Bread') tags.push('Sourdough');
                else if (variantSel.value) tags.push(variantSel.value);
                if (pref === 'Jain') tags.push('Jain');
                var label = tags.length ? ' (' + tags.join(', ') + ')' : '';
                closeCustomiseSheet();
                AppAjax.showAlert(addedName + label + ' added to your cart.', 'success', { title: 'Added to Cart' });
            });
        });
    });
})(jQuery);
