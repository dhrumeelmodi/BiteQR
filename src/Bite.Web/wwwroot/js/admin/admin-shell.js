(function ($) {
    'use strict';

    var lastPendingCount = null;
    var badgeTimer = null;
    var POLL_MS = 5000;

    function setSidebarOpen(open) {
        $('.admin-sidebar').toggleClass('open', open);
        $('#admin-sidebar-backdrop').toggleClass('show', open);
    }

    function updatePendingBadge(count, options) {
        var n = Math.max(0, Number(count) || 0);
        var display = n > 99 ? '99+' : String(n);
        var $sidebarBadge = $('#sidebar-pending-badge');
        var $dockBadge = $('#dock-pending-badge');
        var label = n === 1 ? '1 pending order' : n + ' pending orders';

        if (n > 0) {
            $sidebarBadge.text(display).attr('aria-label', label).attr('title', label).removeClass('d-none');
            $dockBadge.text(display).removeClass('d-none');
        } else {
            $sidebarBadge.text('0').attr('aria-label', 'No pending orders').addClass('d-none');
            $dockBadge.text('0').addClass('d-none');
        }

        if (lastPendingCount !== null && n > lastPendingCount) {
            $sidebarBadge.removeClass('badge-pop');
            $dockBadge.removeClass('badge-pop');
            if ($sidebarBadge[0]) void $sidebarBadge[0].offsetWidth;
            $sidebarBadge.addClass('badge-pop');
            $dockBadge.addClass('badge-pop');

            if (options && options.notify && window.AppAjax && typeof AppAjax.showAlert === 'function') {
                var diff = n - lastPendingCount;
                AppAjax.showAlert(
                    diff === 1 ? '1 new pending order needs your attention.' : diff + ' new pending orders need your attention.',
                    'info',
                    { title: 'Pending Order' }
                );
            }
        }

        lastPendingCount = n;
    }

    function scheduleBadgePoll() {
        if (badgeTimer) window.clearTimeout(badgeTimer);
        if (document.hidden || $('#orders-config').length > 0) return;
        badgeTimer = window.setTimeout(pollPendingCount, POLL_MS);
    }

    function pollPendingCount() {
        if ($('#orders-config').length > 0 || !$('#sidebar-pending-badge').length) return;
        if (document.hidden) return;

        AppAjax.postJson('/Orders/List', {
            status: 1,
            searchTerm: null,
            pageNumber: 1,
            pageSize: 1
        }, { silent: true }).done(function (res) {
            if (res && res.success && res.data && typeof res.data.totalCount === 'number') {
                updatePendingBadge(res.data.totalCount, { notify: true });
            }
        }).always(function () {
            scheduleBadgePoll();
        });
    }

    window.BitePendingBadge = {
        setCount: function (count) {
            updatePendingBadge(count, { notify: false });
        },
        refresh: pollPendingCount
    };

    $(function () {
        $('#btn-toggle-sidebar, #btn-dock-more').on('click', function () {
            setSidebarOpen(!$('.admin-sidebar').hasClass('open'));
        });

        $('#admin-sidebar-backdrop').on('click', function () {
            setSidebarOpen(false);
        });

        // On non-Orders pages, poll lightweight pending count for sidebar & mobile dock badges.
        // On /Orders/Index, orders.js already syncs live orders and calls BitePendingBadge.setCount().
        if ($('#orders-config').length === 0 && $('#sidebar-pending-badge').length > 0) {
            pollPendingCount();
            document.addEventListener('visibilitychange', function () {
                if (!document.hidden) pollPendingCount();
            });
        }
    });
})(jQuery);
