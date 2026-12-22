(function ($) {
    'use strict';

    var activeCategory = 'all';
    var activeDiet = 'all';

    function applyFilters() {
        var term = ($('#menu-search').val() || '').trim().toLowerCase();
        var visibleCount = 0;

        $('.menu-item-col').each(function () {
            var $el = $(this);
            var cat = String($el.data('category'));
            var diet = String($el.data('diet'));
            var name = String($el.data('name') || '');
            var desc = String($el.data('desc') || '');

            var matchCat = activeCategory === 'all' || cat === activeCategory;
            var matchDiet = activeDiet === 'all' || diet === activeDiet;
            var matchTerm = !term || name.indexOf(term) !== -1 || desc.indexOf(term) !== -1;

            var show = matchCat && matchDiet && matchTerm;
            $el.toggleClass('d-none', !show);
            if (show) visibleCount++;
        });

        $('#menu-empty-state').toggleClass('d-none', visibleCount > 0);
    }

    function updateCartBadges(totalCount) {
        var count = Number(totalCount || 0);
        $('#header-cart-count').text(count);
        $('#sticky-cart-count').text(count);
        $('#sticky-cart-label').text(count === 1 ? 'item' : 'items');
        $('#sticky-cart-bar').toggleClass('d-none', count <= 0);
    }

    function updateItemAction(itemId, qty) {
        var $wrap = $('.menu-cart-action[data-id="' + itemId + '"]');
        if (!$wrap.length) return;
        var count = Math.max(0, Number(qty || 0));
        $wrap.find('.qty-step-val').text(count);
        $wrap.find('.btn-add-cart').toggleClass('d-none', count > 0);
        $wrap.find('.qty-stepper').toggleClass('d-none', count <= 0);
    }

    function sendCartDelta(itemId, delta, $controls) {
        $controls.prop('disabled', true);
        AppAjax.postJson('/Customer/UpdateCart', { foodItemId: itemId, delta: delta }, { silent: true })
            .done(function (res) {
                if (res && res.success && res.data) {
                    updateCartBadges(res.data.totalItemCount);
                    var items = res.data.items || [];
                    var match = items.find(function (x) { return Number(x.foodItemId) === itemId; });
                    updateItemAction(itemId, match ? match.quantity : 0);
                } else {
                    AppAjax.showAlert((res && res.message) || 'Could not update cart.', 'danger');
                }
            })
            .fail(function (xhr) {
                var msg = (xhr.responseJSON && xhr.responseJSON.message) || 'Could not update cart.';
                AppAjax.showAlert(msg, 'danger');
            })
            .always(function () {
                $controls.prop('disabled', false);
            });
    }

    $(function () {
        $('.category-tab').on('click', function () {
            var $btn = $(this);
            activeCategory = String($btn.data('category'));
            $('.category-tab').removeClass('btn-teal active').addClass('btn-outline-teal').attr('aria-selected', 'false');
            $btn.removeClass('btn-outline-teal').addClass('btn-teal active').attr('aria-selected', 'true');
            applyFilters();
        });

        $('.filter-diet').on('click', function () {
            var $btn = $(this);
            activeDiet = String($btn.data('diet'));
            $('.filter-diet').removeClass('active btn-teal');
            $btn.addClass('active btn-teal');
            applyFilters();
        });

        $('#menu-search').on('input', applyFilters);

        $(document).on('click', '.btn-add-cart', function () {
            var $btn = $(this);
            var itemId = Number($btn.data('id'));
            var $wrap = $btn.closest('.menu-cart-action');
            sendCartDelta(itemId, 1, $wrap.find('button'));
        });

        $(document).on('click', '.btn-qty-step', function () {
            var $btn = $(this);
            var itemId = Number($btn.data('id'));
            var delta = Number($btn.data('delta'));
            var $wrap = $btn.closest('.menu-cart-action');
            sendCartDelta(itemId, delta, $wrap.find('button'));
        });

        var videoModalEl = document.getElementById('recipeVideoModal');
        var videoPlayer = document.getElementById('recipe-video-player');
        var videoModal = videoModalEl ? bootstrap.Modal.getOrCreateInstance(videoModalEl) : null;

        $(document).on('click', '.btn-watch-video', function (e) {
            e.preventDefault();
            e.stopPropagation();
            if (!videoModal || !videoPlayer) return;
            var $btn = $(this);
            var videoUrl = String($btn.data('video') || '');
            if (!videoUrl) return;

            $('#recipeVideoModalLabel').text(String($btn.data('title') || 'Dish Video'));
            var desc = String($btn.data('desc') || '');
            $('#recipe-video-desc').text(desc).toggleClass('d-none', !desc);

            videoPlayer.src = videoUrl;
            videoPlayer.load();
            videoModal.show();
            var playPromise = videoPlayer.play();
            if (playPromise && typeof playPromise.catch === 'function') {
                playPromise.catch(function () { /* autoplay may be blocked by browser */ });
            }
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
