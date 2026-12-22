(function ($) {
    'use strict';

    var activeCategory = 'all';
    var activeDiet = 'all';
    var currentCard = null;
    var currentItem = null;
    var sheetQty = 1;
    var lastFocusEl = null;
    var videoModalEl = null;
    var videoPlayer = null;
    var videoModal = null;

    function applyFilters() {
        var rawTerm = ($('#menu-search').val() || '').trim();
        var term = rawTerm.toLowerCase();
        $('#menu-search-clear').toggleClass('d-none', !rawTerm);
        var visibleCount = 0;

        $('.menu-item-col').each(function () {
            var $el = $(this);
            var cat = String($el.data('category'));
            var diet = String($el.data('diet'));
            var name = String($el.attr('data-name-lc') || '');
            var desc = String($el.attr('data-desc-lc') || '');
            var catName = String($el.attr('data-cat-name') || '').toLowerCase();

            var matchCat = activeCategory === 'all' || cat === activeCategory;
            var matchDiet = activeDiet === 'all' || diet === activeDiet;
            var matchTerm = !term || name.indexOf(term) !== -1 || desc.indexOf(term) !== -1 || catName.indexOf(term) !== -1;

            var show = matchCat && matchDiet && matchTerm;
            $el.toggleClass('d-none', !show);
            if (show) visibleCount++;
        });

        $('#menu-empty-state').toggleClass('d-none', visibleCount > 0);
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
    }

    var CHIP_PROFILES = {
        'savory': ['Less spicy', 'Medium spicy', 'Extra spicy', 'Less oil', 'No onion', 'No garlic', 'Extra crispy', 'Serve hot'],
        'fondue': ['Extra cheese', 'Extra bread bites', 'Less garlic', 'Serve piping hot'],
        'sweet-fondue': ['Extra chocolate dip', 'Extra fresh fruits', 'Extra brownie bites', 'Serve warm'],
        'bread': ['Well toasted', 'Less spicy', 'Extra cheese', 'Cut in halves', 'No onion', 'No garlic', 'Serve hot'],
        'refresh': ['Less ice', 'No ice', 'Less sweet', 'Extra mint', 'Extra lemon', 'Chilled'],
        'shake': ['Less sweet', 'No ice', 'Extra thick', 'Less popping boba', 'Extra popping boba', 'Cream on side']
    };

    function renderQuickChips(profile) {
        var list = CHIP_PROFILES[profile] || CHIP_PROFILES.savory;
        var html = '';
        list.forEach(function (phrase) {
            html += '<button type="button" class="cs-note-chip" data-note="' + AppAjax.escapeHtml(phrase) + '">' + AppAjax.escapeHtml(phrase) + '</button>';
        });
        $('#cs-quick-chips').html(html);
    }

    function getSelectedVariant() {
        if (!currentItem || !currentItem.variantType) return { value: '', extra: 0 };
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
        if (!item.variantType) {
            $sec.addClass('d-none');
            $list.empty();
            return;
        }

        var options = [];
        if (item.variantType === 'bread') {
            $('#cs-variant-heading').text('Choose Bread');
            $('#cs-variant-sub').text('White Jumbo / Panini or upgrade to artisan sourdough');
            options.push({
                id: 'var-bread-default',
                value: item.defaultVariant || 'White Jumbo / Panini',
                title: item.defaultVariant || 'White Jumbo / Panini',
                sub: item.defaultVariant === 'Classic Croissant' ? 'Flaky house butter croissant' : 'Classic cafe loaf or grilled panini',
                extra: 0,
                icon: 'fa-bread-slice',
                iconClass: 'cs-pref-regular'
            });
            if (item.sourdoughAvailable) {
                options.push({
                    id: 'var-bread-sourdough',
                    value: 'Sourdough Bread',
                    title: 'Sourdough Bread',
                    sub: 'Naturally fermented crusty artisan sourdough',
                    extra: Number(item.sourdoughPrice || 50),
                    icon: 'fa-wheat-awn',
                    iconClass: 'cs-pref-jain'
                });
            }
        } else if (item.variantType === 'curry') {
            $('#cs-variant-heading').text('Choose Curry Base');
            $('#cs-variant-sub').text('Served with warm steamed jasmine rice');
            options.push({
                id: 'var-curry-red',
                value: 'Red Curry',
                title: 'Red Curry',
                sub: 'Rich & mildly spiced coconut red curry',
                extra: 0,
                icon: 'fa-pepper-hot',
                iconClass: 'cs-pref-regular'
            });
            options.push({
                id: 'var-curry-green',
                value: 'Green Curry',
                title: 'Green Curry',
                sub: 'Aromatic sweet-basil & herb coconut green curry',
                extra: 0,
                icon: 'fa-leaf',
                iconClass: 'cs-pref-jain'
            });
        }

        var chosen = item.variant || options[0].value;
        var hasMatch = options.some(function (o) { return o.value === chosen; });
        if (!hasMatch) chosen = options[0].value;

        var html = '';
        options.forEach(function (opt) {
            var isChecked = opt.value === chosen;
            var priceTag = opt.extra > 0
                ? '<span class="cs-extra-price">+' + AppAjax.escapeHtml(item.currency) + opt.extra.toFixed(0) + '</span>'
                : '<span class="cs-free-tag">Included</span>';
            html +=
                '<label class="cs-radio-card ' + (isChecked ? 'is-selected' : '') + '" for="' + opt.id + '">' +
                '<input type="radio" id="' + opt.id + '" name="cs-variant" value="' + AppAjax.escapeHtml(opt.value) + '" data-extra="' + opt.extra.toFixed(2) + '" ' + (isChecked ? 'checked' : '') + ' class="cs-radio-input" autocomplete="off" />' +
                '<span class="cs-radio-left">' +
                '<span class="cs-pref-icon ' + opt.iconClass + '" aria-hidden="true"><i class="fa-solid ' + opt.icon + '"></i></span>' +
                '<span><span class="cs-radio-title d-block">' + AppAjax.escapeHtml(opt.title) + '</span>' +
                '<span class="cs-radio-sub d-block">' + AppAjax.escapeHtml(opt.sub) + '</span></span>' +
                '</span>' +
                '<span class="cs-radio-meta">' + priceTag + '<span class="cs-radio-ring" aria-hidden="true"></span></span>' +
                '</label>';
        });

        $list.html(html);
        $sec.removeClass('d-none');
    }

    function updateItemAction(itemId, qty, pref, note, variant) {
        var $card = $('.dish-card[data-id="' + itemId + '"]');
        var $wrap = $('.menu-cart-action[data-id="' + itemId + '"]');
        if (!$wrap.length) return;

        var count = Math.max(0, Number(qty || 0));
        $wrap.find('.swiggy-step-val').text(count);
        $wrap.find('.btn-open-customise').toggleClass('d-none', count > 0);
        $wrap.find('.swiggy-stepper').toggleClass('d-none', count <= 0);
        var isCustomisable = String($card.attr('data-is-customisable')) === '1';
        var $hint = $wrap.find('.customisable-hint');
        if (count > 0) {
            $hint.text('Tap to edit').addClass('is-edit').removeClass('d-none');
        } else if (isCustomisable) {
            $hint.text('Customisable').removeClass('is-edit d-none');
        } else {
            $hint.addClass('d-none').removeClass('is-edit');
        }

        if ($card.length) {
            if (typeof pref === 'string') $card.attr('data-pref', pref);
            if (typeof note === 'string') $card.attr('data-note', note);
            if (typeof variant === 'string') $card.attr('data-variant', variant);
            var isJain = (typeof pref === 'string' ? pref : $card.attr('data-pref')) === 'Jain';
            $card.find('[data-pref-pill="' + itemId + '"]').toggleClass('d-none', !(count > 0 && isJain));

            var curVar = typeof variant === 'string' ? variant : String($card.attr('data-variant') || '');
            var varLabel = curVar === 'Sourdough Bread' ? 'Sourdough'
                : (curVar === 'Red Curry' || curVar === 'Green Curry') ? curVar : '';
            var $varPill = $card.find('[data-var-pill="' + itemId + '"]');
            $varPill.text(varLabel).toggleClass('d-none', !(count > 0 && varLabel));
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
        var note = ($('#cs-cooking-note').val() || '').toLowerCase();
        $('.cs-note-chip').each(function () {
            var chipText = String($(this).data('note') || '').toLowerCase();
            $(this).toggleClass('active', note.indexOf(chipText) !== -1);
        });
        $('#cs-note-count').text(($('#cs-cooking-note').val() || '').length + '/140');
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

    function openCustomiseSheet($card) {
        if (!$card || !$card.length) return;
        if (String($card.attr('data-available')) !== '1') return;

        lastFocusEl = document.activeElement;
        currentCard = $card;
        var existingQty = Number($card.find('.swiggy-step-val').text() || 0);
        var id = Number($card.data('id'));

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
            variantType: String($card.attr('data-variant-type') || ''),
            defaultVariant: String($card.attr('data-default-variant') || ''),
            sourdoughPrice: Number($card.attr('data-sourdough-price') || 50),
            sourdoughAvailable: String($card.attr('data-sourdough-available')) === '1',
            chipProfile: String($card.attr('data-chip-profile') || 'savory'),
            diet: Number($card.data('diet')),
            dietLabel: String($card.attr('data-diet-label') || 'Veg'),
            pref: String($card.attr('data-pref') || 'Regular'),
            variant: String($card.attr('data-variant') || ''),
            note: String($card.attr('data-note') || ''),
            existingQty: existingQty
        };

        sheetQty = existingQty > 0 ? existingQty : 1;

        $('#cs-dish-img').attr('src', currentItem.img).attr('alt', currentItem.name);
        $('#cs-diet-mark').html(renderFssaiIcon(currentItem.diet));
        $('#cs-diet-text').text(currentItem.dietLabel);
        $('#cs-bestseller-tag').toggleClass('d-none', !currentItem.featured);
        $('#cs-dish-title').text(currentItem.name);
        $('#cs-unit-price').text(AppAjax.formatCurrency(currentItem.price, currentItem.currency));
        $('#cs-dish-desc').text(currentItem.desc || 'Prepared fresh to order in our kitchen.');

        if (currentItem.showPrep && currentItem.prep > 0) {
            $('#cs-prep-time').html('<i class="fa-regular fa-clock me-1" aria-hidden="true"></i>' + currentItem.prep + ' mins').removeClass('d-none');
        } else {
            $('#cs-prep-time').addClass('d-none');
        }

        // Watch Video button inside Context Menu
        if (currentItem.video) {
            $('#cs-video-wrap').removeClass('d-none');
            $('#cs-watch-video-btn')
                .attr('data-video', currentItem.video)
                .attr('data-title', currentItem.name)
                .attr('data-desc', currentItem.desc);
        } else {
            $('#cs-video-wrap').addClass('d-none');
        }

        // Item-specific variation picker (Bread choice / Thai Curry base)
        renderVariantOptions(currentItem);

        // Preparation Preference (show Regular / Jain only when authentically available)
        $('#cs-prep-section').toggleClass('d-none', !currentItem.supportsJain);
        $('#pref-jain-card').toggleClass('d-none', !currentItem.supportsJain);
        var chosenPref = currentItem.supportsJain && currentItem.pref === 'Jain' ? 'Jain' : 'Regular';
        $('input[name="cs-preparation"][value="' + chosenPref + '"]').prop('checked', true);
        $('#cs-prep-section .cs-radio-card').removeClass('is-selected');
        $('input[name="cs-preparation"]:checked').closest('.cs-radio-card').addClass('is-selected');

        // Smart per-category quick cooking chips & note
        renderQuickChips(currentItem.chipProfile);
        $('#cs-cooking-note').val(currentItem.note || '');
        syncNoteChipHighlights();
        updateSheetFooterButton();

        $('#customise-backdrop').attr('aria-hidden', 'false').addClass('is-open');
        $('body').css('overflow', 'hidden');
        window.setTimeout(function () { $('#cs-close-btn').trigger('focus'); }, 60);
    }

    function closeCustomiseSheet() {
        var $backdrop = $('#customise-backdrop');
        if (!$backdrop.hasClass('is-open')) return;
        $backdrop.removeClass('is-open').attr('aria-hidden', 'true');
        $('body').css('overflow', '');
        if (lastFocusEl && typeof lastFocusEl.focus === 'function') {
            try { lastFocusEl.focus(); } catch (_) { }
        }
    }

    function openRecipeVideo(videoUrl, title, desc) {
        if (!videoModal || !videoPlayer || !videoUrl) return;
        $('#recipeVideoModalLabel').text(title || 'Dish Video');
        $('#recipe-video-desc').text(desc || '').toggleClass('d-none', !desc);
        videoPlayer.src = videoUrl;
        videoPlayer.load();
        videoModal.show();
        var playPromise = videoPlayer.play();
        if (playPromise && typeof playPromise.catch === 'function') {
            playPromise.catch(function () { /* autoplay may be blocked */ });
        }
    }

    $(function () {
        videoModalEl = document.getElementById('recipeVideoModal');
        videoPlayer = document.getElementById('recipe-video-player');
        videoModal = videoModalEl ? bootstrap.Modal.getOrCreateInstance(videoModalEl) : null;

        // Category filter pills
        $('.category-tab').on('click', function () {
            var $btn = $(this);
            activeCategory = String($btn.data('category'));
            $('.category-tab').removeClass('active').attr('aria-selected', 'false');
            $btn.addClass('active').attr('aria-selected', 'true');
            applyFilters();
        });

        // Dietary filter chips
        $('.filter-diet').on('click', function () {
            var $btn = $(this);
            activeDiet = String($btn.data('diet'));
            $('.filter-diet').removeClass('active');
            $btn.addClass('active');
            applyFilters();
        });

        // Instant search + clear button
        $('#menu-search').on('input', applyFilters);
        $('#menu-search-clear').on('click', function () {
            $('#menu-search').val('').trigger('focus');
            applyFilters();
        });

        $('#btn-clear-menu-filters').on('click', function () {
            $('#menu-search').val('');
            activeCategory = 'all';
            activeDiet = 'all';
            $('.category-tab').removeClass('active').attr('aria-selected', 'false');
            $('.category-tab[data-category="all"]').addClass('active').attr('aria-selected', 'true');
            $('.filter-diet').removeClass('active');
            $('.filter-diet[data-diet="all"]').addClass('active');
            applyFilters();
        });

        // Click ADD button OR Dish card -> open Zomato/Swiggy Customisation Context Menu
        $(document).on('click', '.btn-open-customise', function (e) {
            e.preventDefault();
            e.stopPropagation();
            openCustomiseSheet($(this).closest('.dish-card'));
        });
        $(document).on('click', '.dish-card', function (e) {
            if ($(e.target).closest('.swiggy-stepper, .btn-watch-video, .btn-open-customise').length) return;
            openCustomiseSheet($(this));
        });
        $(document).on('keydown', '.dish-card', function (e) {
            if (e.target !== this) return;
            if (e.key === 'Enter' || e.key === ' ') {
                e.preventDefault();
                openCustomiseSheet($(this));
            }
        });

        // Direct +/- stepper on menu card after already added
        $(document).on('click', '.btn-qty-step', function (e) {
            e.preventDefault();
            e.stopPropagation();
            var $btn = $(this);
            var itemId = Number($btn.data('id'));
            var delta = Number($btn.data('delta'));
            sendCartUpdate({ foodItemId: itemId, delta: delta }, $btn.closest('.menu-cart-action').find('button'));
        });

        // Sheet close / Esc / backdrop / swipe-down
        $('#cs-close-btn').on('click', closeCustomiseSheet);
        $('#customise-backdrop').on('click', function (e) {
            if (e.target === this) closeCustomiseSheet();
        });
        $(document).on('keydown', function (e) {
            if (e.key === 'Escape' && $('#customise-backdrop').hasClass('is-open') && !$('#recipeVideoModal').hasClass('show')) {
                closeCustomiseSheet();
            }
        });

        var touchStartY = null;
        $('#cs-sheet-panel').on('touchstart', function (e) {
            var body = this.querySelector('.cs-body');
            if (body && body.scrollTop === 0) touchStartY = e.originalEvent.touches[0].clientY;
        }).on('touchmove', function (e) {
            if (touchStartY === null) return;
            if (e.originalEvent.touches[0].clientY - touchStartY > 90) {
                touchStartY = null;
                closeCustomiseSheet();
            }
        }).on('touchend', function () { touchStartY = null; });

        // Regular / Jain radio card visual highlight
        $(document).on('change', 'input[name="cs-preparation"]', function () {
            $('#cs-prep-section .cs-radio-card').removeClass('is-selected');
            $(this).closest('.cs-radio-card').addClass('is-selected');
        });

        // Variation radio card highlight + live price update (e.g. Sourdough +₹50)
        $(document).on('change', 'input[name="cs-variant"]', function () {
            $('#cs-variant-section .cs-radio-card').removeClass('is-selected');
            $(this).closest('.cs-radio-card').addClass('is-selected');
            updateSheetFooterButton();
        });

        // Quick cooking request toggle chips
        $(document).on('click', '.cs-note-chip', function () {
            var phrase = String($(this).data('note') || '').trim();
            var $ta = $('#cs-cooking-note');
            var parts = ($ta.val() || '')
                .split(',')
                .map(function (s) { return s.trim(); })
                .filter(Boolean);
            var existingIdx = parts.findIndex(function (s) { return s.toLowerCase() === phrase.toLowerCase(); });
            if (existingIdx !== -1) {
                parts.splice(existingIdx, 1);
            } else {
                parts.push(phrase);
            }
            var nextVal = parts.join(', ').slice(0, 140);
            $ta.val(nextVal);
            syncNoteChipHighlights();
        });

        $('#cs-cooking-note').on('input', syncNoteChipHighlights);

        // Sheet quantity stepper
        $('#cs-qty-minus').on('click', function () {
            sheetQty = Math.max(1, sheetQty - 1);
            updateSheetFooterButton();
        });
        $('#cs-qty-plus').on('click', function () {
            sheetQty = Math.min(50, sheetQty + 1);
            updateSheetFooterButton();
        });

        // Confirm Add / Update item from Context Menu
        $('#cs-confirm-add-btn').on('click', function () {
            if (!currentItem) return;
            var pref = currentItem.supportsJain ? (String($('input[name="cs-preparation"]:checked').val() || 'Regular')) : 'Regular';
            var variantSel = getSelectedVariant();
            var note = ($('#cs-cooking-note').val() || '').trim();
            var $btn = $(this);

            sendCartUpdate({
                foodItemId: currentItem.id,
                quantity: sheetQty,
                preference: pref,
                variant: variantSel.value || null,
                cookingRequest: note
            }, $btn, function () {
                var addedName = currentItem.name;
                var tags = [];
                if (variantSel.value === 'Sourdough Bread') tags.push('Sourdough');
                else if (variantSel.value === 'Red Curry' || variantSel.value === 'Green Curry') tags.push(variantSel.value);
                if (pref === 'Jain') tags.push('Jain');
                var label = tags.length ? ' (' + tags.join(', ') + ')' : '';
                closeCustomiseSheet();
                AppAjax.showAlert(addedName + label + ' added to your cart.', 'success', { title: 'Added to Cart' });
            });
        });

        // Watch Video buttons (both on dish card AND inside the Customisation Context Menu)
        $(document).on('click', '.btn-watch-video, #cs-watch-video-btn', function (e) {
            e.preventDefault();
            e.stopPropagation();
            var $btn = $(this);
            openRecipeVideo(
                String($btn.attr('data-video') || ''),
                String($btn.attr('data-title') || 'Dish Video'),
                String($btn.attr('data-desc') || '')
            );
        });

        if (videoModalEl && videoPlayer) {
            videoModalEl.addEventListener('hidden.bs.modal', function () {
                videoPlayer.pause();
                videoPlayer.removeAttribute('src');
                videoPlayer.load();
            });
        }
    });
})(jQuery);
