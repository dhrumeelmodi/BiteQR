(function ($) {
    'use strict';

    var lastPendingCount = null;
    var lastPendingOrders = [];
    var badgeTimer = null;
    var POLL_MS = 5000;

    function setSidebarOpen(open) {
        $('.admin-sidebar').toggleClass('open', open);
        $('#admin-sidebar-backdrop').toggleClass('show', open);
        if (open && window.BiteRefreshMarquees) {
            window.setTimeout(window.BiteRefreshMarquees, 60);
        }
    }

    function setNotifPanelOpen(open) {
        var $btn = $('#btn-order-notif');
        var $panel = $('#order-notif-panel');
        if (!$btn.length || !$panel.length) return;
        $panel.toggleClass('is-open', open);
        $btn.attr('aria-expanded', open ? 'true' : 'false');
        $panel.attr('aria-hidden', open ? 'false' : 'true');
        if (open) {
            $panel.removeAttr('inert');
        } else {
            var active = document.activeElement;
            if (active && $panel[0].contains(active)) {
                $btn[0].focus();
            }
            $panel.attr('inert', '');
        }
    }

    function formatOrderTime(iso) {
        try {
            if (window.AppAjax && typeof AppAjax.formatUtcDateTime === 'function') {
                return AppAjax.formatUtcDateTime(iso);
            }
        } catch (_) { }
        return '';
    }

    function renderNotificationList(orders, totalCount) {
        var $list = $('#onp-list');
        var $pill = $('#onp-pending-pill');
        var n = Math.max(0, Number(totalCount) || 0);
        if ($pill.length) {
            $pill.text(n === 1 ? '1 pending' : n + ' pending');
        }
        if (!$list.length) return;

        var items = Array.isArray(orders) ? orders : [];
        if (!items.length) {
            $list.html(
                '<div class="onp-empty">' +
                '<i class="fa-regular fa-circle-check text-teal mb-1" aria-hidden="true"></i>' +
                '<div>All caught up &mdash; no pending orders.</div>' +
                '</div>'
            );
            return;
        }

        try {
            var esc = (window.AppAjax && typeof AppAjax.escapeHtml === 'function')
                ? AppAjax.escapeHtml
                : function (s) { return String(s || ''); };
            var fmtMoney = (window.AppAjax && typeof AppAjax.formatCurrency === 'function')
                ? AppAjax.formatCurrency
                : function (v) { return '₹' + Number(v || 0).toFixed(2); };

            var html = items.slice(0, 8).map(function (o) {
                var id = Number(o.orderId) || 0;
                var table = esc(o.tableNumber || '-');
                var orderNo = esc(o.orderNumber || ('Order #' + id));
                var guest = esc(o.customerName || 'Guest');
                var mobile = o.customerMobile ? (' &bull; ' + esc(o.customerMobile)) : '';
                var timeStr = esc(formatOrderTime(o.orderedAt));
                return '<a href="/Orders/Details/' + id + '" class="onp-item" role="menuitem">' +
                    '<div class="onp-item-main">' +
                    '<div class="onp-item-top">' +
                    '<span class="onp-table-tag">Table ' + table + '</span>' +
                    '<span class="onp-order-num">' + orderNo + '</span>' +
                    '</div>' +
                    '<div class="onp-guest">' + guest + mobile + '</div>' +
                    (timeStr ? '<div class="onp-time"><i class="fa-regular fa-clock me-1" aria-hidden="true"></i>' + timeStr + '</div>' : '') +
                    '</div>' +
                    '<div class="onp-item-right">' +
                    '<span class="onp-amount">' + fmtMoney(o.grandTotal) + '</span>' +
                    '<span class="onp-go">Open <i class="fa-solid fa-chevron-right ms-1" aria-hidden="true"></i></span>' +
                    '</div>' +
                    '</a>';
            }).join('');

            $list.html(html);
        } catch (_) {
            $list.html('<div class="onp-empty"><div>Tap <strong>View All Live Orders</strong> to inspect pending orders.</div></div>');
        }
    }

    function updatePendingBadge(count, options) {
        var n = Math.max(0, Number(count) || 0);
        var display = n > 99 ? '99+' : String(n);
        var $sidebarBadge = $('#sidebar-pending-badge');
        var $dockBadge = $('#dock-pending-badge');
        var $topbarBadge = $('#topbar-notif-badge');
        var $bellBtn = $('#btn-order-notif');
        var label = n === 1 ? '1 pending order' : n + ' pending orders';

        if (n > 0) {
            $sidebarBadge.text(display).attr('aria-label', label).attr('title', label).removeClass('d-none');
            $dockBadge.text(display).removeClass('d-none');
            $topbarBadge.text(display).attr('aria-label', label).removeClass('d-none');
            $bellBtn.addClass('has-unread').attr('aria-label', 'Order notifications (' + label + ')');
        } else {
            $sidebarBadge.text('0').attr('aria-label', 'No pending orders').addClass('d-none');
            $dockBadge.text('0').addClass('d-none');
            $topbarBadge.text('0').attr('aria-label', 'No pending orders').addClass('d-none');
            $bellBtn.removeClass('has-unread').attr('aria-label', 'Incoming order notifications');
        }

        if (lastPendingCount !== null && n > lastPendingCount) {
            $sidebarBadge.removeClass('badge-pop');
            $dockBadge.removeClass('badge-pop');
            $topbarBadge.removeClass('badge-pop');
            if ($topbarBadge[0]) void $topbarBadge[0].offsetWidth;
            $sidebarBadge.addClass('badge-pop');
            $dockBadge.addClass('badge-pop');
            $topbarBadge.addClass('badge-pop');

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
            pageSize: 8
        }, { silent: true }).done(function (res) {
            if (res && res.success && res.data) {
                var total = typeof res.data.totalCount === 'number' ? res.data.totalCount : (res.data.items ? res.data.items.length : 0);
                var items = Array.isArray(res.data.items) ? res.data.items : [];
                lastPendingOrders = items;
                updatePendingBadge(total, { notify: true });
                renderNotificationList(items, total);
            }
        }).always(function () {
            scheduleBadgePoll();
        });
    }

    window.BitePendingBadge = {
        setCount: function (count) {
            updatePendingBadge(count, { notify: false });
            if (count === 0) {
                lastPendingOrders = [];
                renderNotificationList([], 0);
            }
        },
        setOrders: function (pendingOrders, totalCount) {
            var items = Array.isArray(pendingOrders) ? pendingOrders : [];
            var total = typeof totalCount === 'number' ? totalCount : items.length;
            lastPendingOrders = items;
            updatePendingBadge(total, { notify: false });
            renderNotificationList(items, total);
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

        // Notification Bell toggle, outside click, Escape key
        $('#btn-order-notif').on('click', function (e) {
            e.stopPropagation();
            var isOpen = $('#order-notif-panel').hasClass('is-open');
            setNotifPanelOpen(!isOpen);
            if (!isOpen) {
                renderNotificationList(lastPendingOrders, lastPendingCount || 0);
            }
        });
        $('#btn-close-notif').on('click', function () {
            setNotifPanelOpen(false);
        });
        $(document).on('click', function (e) {
            if (!$(e.target).closest('#notif-bell-wrap').length) {
                setNotifPanelOpen(false);
            }
        });
        $(document).on('keydown', function (e) {
            if (e.key === 'Escape' && $('#order-notif-panel').hasClass('is-open')) {
                setNotifPanelOpen(false);
            }
        });

        // On non-Orders pages, poll pending orders for sidebar, dock, AND topbar bell dropdown.
        // On /Orders/Index, orders.js already syncs live orders and calls BitePendingBadge.setOrders().
        if ($('#orders-config').length === 0 && $('#sidebar-pending-badge').length > 0) {
            pollPendingCount();
            document.addEventListener('visibilitychange', function () {
                if (!document.hidden) pollPendingCount();
            });
        }
    });
})(jQuery);
