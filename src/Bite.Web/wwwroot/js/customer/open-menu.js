(function ($) {
    'use strict';

    var activeDiet = 'all';

    function applyFilters() {
        var q = ($('#om-search').val() || '').trim().toLowerCase();
        $('#om-search-clear').toggleClass('d-none', !q);

        var totalVisible = 0;
        $('.zm-cat-section').each(function () {
            var $sec = $(this);
            var catId = $sec.data('section-cat');
            var visibleInCat = 0;

            $sec.find('.dish-card').each(function () {
                var $card = $(this);
                var diet = String($card.data('diet'));
                var name = String($card.data('name-lc') || '');
                var desc = String($card.data('desc-lc') || '');

                var dietOk = activeDiet === 'all' || diet === activeDiet || (activeDiet === '1' && diet === '4');
                var textOk = !q || name.indexOf(q) !== -1 || desc.indexOf(q) !== -1;
                var show = dietOk && textOk;

                $card.toggleClass('d-none', !show);
                if (show) visibleInCat++;
            });

            $sec.toggleClass('d-none', visibleInCat === 0);
            $('[data-cat-count="' + catId + '"]').text(visibleInCat + (visibleInCat === 1 ? ' item' : ' items'));
            totalVisible += visibleInCat;
        });

        $('#om-empty-state').toggleClass('d-none', totalVisible > 0);
    }

    function openJumpSheet() {
        var $bd = $('#om-jump-backdrop');
        $bd.addClass('is-open').attr('aria-hidden', 'false').removeAttr('inert');
        $('#om-jump-fab').attr('aria-expanded', 'true');
    }

    function closeJumpSheet() {
        var $bd = $('#om-jump-backdrop');
        $bd.removeClass('is-open').attr('aria-hidden', 'true').attr('inert', '');
        $('#om-jump-fab').attr('aria-expanded', 'false');
    }

    function openPreview($card) {
        var name = String($card.data('name') || '');
        var desc = String($card.data('desc') || '');
        var price = String($card.data('price') || '');
        var img = String($card.data('img') || '/assets/images/food-main.svg');
        var videoUrl = String($card.data('video') || '').trim();
        var diet = Number($card.data('diet') || 1);
        var dietLabel = String($card.data('diet-label') || 'Veg');
        var prep = Number($card.data('prep') || 0);
        var showPrep = String($card.data('show-prep')) === '1';
        var featured = String($card.data('featured')) === '1';
        var supportsJain = String($card.data('supports-jain')) === '1';

        $('#om-dish-title').text(name);
        $('#om-unit-price').text(price);
        $('#om-dish-desc').text(desc || 'Freshly prepared to order.');
        $('#om-diet-text').text(dietLabel);
        $('#om-diet-mark').html(
            diet === 2
                ? '<span class="fssai-mark fssai-nonveg" aria-hidden="true"></span>'
                : diet === 3
                    ? '<span class="fssai-mark fssai-egg" aria-hidden="true"></span>'
                    : '<span class="fssai-mark fssai-veg" aria-hidden="true"></span>'
        );
        $('#om-bestseller-tag').toggleClass('d-none', !featured);
        $('#om-jain-tag').toggleClass('d-none', !supportsJain);
        if (showPrep && prep > 0) {
            $('#om-prep-time').removeClass('d-none').html('<i class="fa-regular fa-clock" aria-hidden="true"></i>' + prep + ' mins');
        } else {
            $('#om-prep-time').addClass('d-none').empty();
        }

        var videoEl = document.getElementById('om-hero-video');
        if (videoUrl && videoEl) {
            videoEl.src = videoUrl;
            videoEl.muted = true;
            $('#om-hero-video').removeClass('d-none');
            $('#om-hero-img').addClass('d-none');
            $('#om-mute-btn').removeClass('d-none').html('<i class="fa-solid fa-volume-xmark" aria-hidden="true"></i><span>Muted</span>');
            $('#om-live-video-badge').removeClass('d-none');
            var p = videoEl.play();
            if (p && p.catch) p.catch(function () { });
        } else {
            if (videoEl) { videoEl.pause(); videoEl.removeAttribute('src'); }
            $('#om-hero-video').addClass('d-none');
            $('#om-mute-btn').addClass('d-none');
            $('#om-live-video-badge').addClass('d-none');
            $('#om-hero-img').attr('src', img).removeClass('d-none');
        }

        $('#om-preview-backdrop').addClass('is-open').attr('aria-hidden', 'false').removeAttr('inert');
        document.body.style.overflow = 'hidden';
    }

    function closePreview() {
        var videoEl = document.getElementById('om-hero-video');
        if (videoEl) {
            videoEl.pause();
            videoEl.removeAttribute('src');
        }
        $('#om-preview-backdrop').removeClass('is-open').attr('aria-hidden', 'true').attr('inert', '');
        document.body.style.overflow = '';
    }

    $(function () {
        $('#om-search').on('input', applyFilters);
        $('#om-search-clear').on('click', function () {
            $('#om-search').val('');
            applyFilters();
        });
        $('.om-filter-diet').on('click', function () {
            activeDiet = String($(this).data('diet'));
            $('.om-filter-diet').removeClass('active');
            $(this).addClass('active');
            applyFilters();
        });
        $('#btn-om-clear-filters').on('click', function () {
            $('#om-search').val('');
            activeDiet = 'all';
            $('.om-filter-diet').removeClass('active');
            $('.om-filter-diet[data-diet="all"]').addClass('active');
            applyFilters();
        });

        $(document).on('click', '.zm-read-more-btn', function (e) {
            e.stopPropagation();
            var $wrap = $(this).closest('.zm-desc-wrap');
            var expanded = $wrap.attr('data-expanded') === '1';
            $wrap.attr('data-expanded', expanded ? '0' : '1');
            $wrap.find('.zm-desc-text').toggleClass('is-clamped', expanded);
            $(this).text(expanded ? 'read more' : 'read less').attr('aria-expanded', expanded ? 'false' : 'true');
        });

        $(document).on('click', '.dish-card', function (e) {
            if ($(e.target).closest('.zm-read-more-btn').length) return;
            openPreview($(this));
        });
        $(document).on('keydown', '.dish-card', function (e) {
            if (e.key === 'Enter' || e.key === ' ') {
                e.preventDefault();
                openPreview($(this));
            }
        });

        $('#om-close-btn').on('click', closePreview);
        $('#om-preview-backdrop').on('click', function (e) {
            if (e.target === this) closePreview();
        });
        $('#om-mute-btn').on('click', function () {
            var videoEl = document.getElementById('om-hero-video');
            if (!videoEl) return;
            videoEl.muted = !videoEl.muted;
            $(this).html(videoEl.muted
                ? '<i class="fa-solid fa-volume-xmark" aria-hidden="true"></i><span>Muted</span>'
                : '<i class="fa-solid fa-volume-high" aria-hidden="true"></i><span>Sound On</span>');
        });

        $('#om-jump-fab').on('click', openJumpSheet);
        $('#om-jump-close').on('click', closeJumpSheet);
        $('#om-jump-backdrop').on('click', function (e) {
            if (e.target === this) closeJumpSheet();
        });
        $(document).on('click', '[data-jump-cat]', function () {
            var catId = $(this).data('jump-cat');
            closeJumpSheet();
            $('[data-jump-cat]').removeClass('active');
            $('[data-jump-cat="' + catId + '"]').addClass('active');
            var el = document.getElementById('cat-section-' + catId);
            if (el) {
                var top = el.getBoundingClientRect().top + window.scrollY - 140;
                window.scrollTo({ top: Math.max(0, top), behavior: 'smooth' });
            }
        });

        document.addEventListener('keydown', function (e) {
            if (e.key === 'Escape') {
                closePreview();
                closeJumpSheet();
            }
        });
    });
})(jQuery);

