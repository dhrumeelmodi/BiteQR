(function ($) {
    'use strict';

    var activeFilter = 'active';
    var knownOrderIds = null;
    var newlyArrivedIds = {};
    var lastRenderSignature = '';
    var allOrdersCache = [];
    var isSyncing = false;
    var pollTimer = null;
    var lastSyncAt = null;
    var FAST_POLL_MS = 5000;

    function formatElapsedBadge(orderedAtIso, status) {
        var s = Number(status);
        if (s >= 5 || !orderedAtIso) return '';
        var t = new Date(orderedAtIso).getTime();
        if (!t || isNaN(t)) return '';
        var mins = Math.max(0, Math.floor((Date.now() - t) / 60000));
        var label = mins >= 60 ? (Math.floor(mins / 60) + 'h ' + String(mins % 60).padStart(2, '0') + 'm') : (mins + 'm');
        var cls = mins >= 15 ? 'timer-danger' : (mins >= 10 ? 'timer-warning' : '');
        return '<span class="order-timer-badge ' + cls + '" title="Time elapsed since order placed"><i class="fa-regular fa-clock" aria-hidden="true"></i>' + label + '</span>';
    }

    function nextButtons(order) {
        var s = Number(order.status);
        var btns = [];
        if (s === 1) btns.push({ next: 2, label: 'Start', cls: 'btn-kitchen-info btn-primary-step' });
        if (s === 2) btns.push({ next: 3, label: 'Start Preparing', cls: 'btn-kitchen-warning btn-primary-step' });
        if (s === 3) btns.push({ next: 4, label: 'Mark Ready', cls: 'btn-kitchen-success btn-primary-step' });
        if (s === 4) btns.push({ next: 5, label: 'Served', cls: 'btn-teal btn-primary-step' });
        if (s >= 1 && s <= 4) btns.push({ next: 6, label: 'Cancel', cls: 'btn-outline-danger' });
        var totalSlots = btns.length + 1;
        var gridCls = totalSlots === 1 ? 'has-one' : (totalSlots === 2 ? 'has-two' : '');
        var buttonsHtml = btns.map(function (b) {
            return '<button type="button" class="btn btn-sm ' + b.cls + ' btn-transition" data-id="' + order.orderId + '" data-cur="' + s + '" data-next="' + b.next + '">' + b.label + '</button>';
        }).join('');
        return '<div class="order-actions-grid ' + gridCls + '">' + buttonsHtml +
            '<a href="/Orders/Details/' + order.orderId + '" class="btn btn-sm btn-outline-secondary">Details</a></div>';
    }

    function updateCounts(orders) {
        var counts = { all: orders.length, active: 0, 1: 0, 2: 0, 3: 0, 4: 0, 5: 0, 6: 0 };
        orders.forEach(function (o) {
            var s = Number(o.status);
            if (counts[s] !== undefined) counts[s]++;
            if (s >= 1 && s <= 4) counts.active++;
        });
        Object.keys(counts).forEach(function (k) {
            $('#cnt-' + k).text(counts[k]);
        });
        if (window.BitePendingBadge) {
            var pendingOrders = orders.filter(function (o) { return Number(o.status) === 1; })
                .sort(function (a, b) { return Number(b.orderId) - Number(a.orderId); });
            if (typeof window.BitePendingBadge.setOrders === 'function') {
                window.BitePendingBadge.setOrders(pendingOrders, counts[1]);
            } else if (typeof window.BitePendingBadge.setCount === 'function') {
                window.BitePendingBadge.setCount(counts[1]);
            }
        }
    }

    function filterOrders(orders) {
        var q = ($('#order-search').val() || '').trim().toLowerCase();
        return orders.filter(function (o) {
            var s = Number(o.status);
            var statusMatch = activeFilter === 'all'
                || (activeFilter === 'active' && s >= 1 && s <= 4)
                || String(s) === activeFilter;
            if (!statusMatch) return false;
            if (!q) return true;
            var hay = ((o.orderNumber || '') + ' ' + (o.tableNumber || '') + ' ' + (o.customerName || '') + ' ' + (o.customerMobile || '')).toLowerCase();
            return hay.indexOf(q) !== -1;
        }).sort(function (a, b) {
            // Strictly latest incoming orders first
            return Number(b.orderId) - Number(a.orderId);
        });
    }

    function renderOrders(filtered) {
        var sig = activeFilter + '|' + ($('#order-search').val() || '') + '|' +
            filtered.map(function (o) {
                return o.orderId + ':' + o.status + ':' + (newlyArrivedIds[o.orderId] ? 1 : 0);
            }).join(',');

        if (sig === lastRenderSignature) return;
        lastRenderSignature = sig;

        if (!filtered.length) {
            $('#orders-container').empty();
            var emptyMsg = activeFilter === 'active'
                ? 'No active orders right now — new orders appear automatically.'
                : 'No orders match this filter.';
            $('#orders-empty-text').text(emptyMsg);
            $('#orders-empty').removeClass('d-none');
            return;
        }
        $('#orders-empty').addClass('d-none');

        var html = filtered.map(function (o) {
            var isNew = !!newlyArrivedIds[o.orderId];
            var lines = (o.items || []).map(function (i) {
                return '<li class="d-flex justify-content-between py-1 border-bottom">' +
                       '<span><strong>' + i.quantity + '&times;</strong> ' + AppAjax.escapeHtml(i.itemName) + '</span>' +
                       '<span class="fw-semibold tabular-nums">' + AppAjax.formatCurrency(i.lineTotal) + '</span></li>';
            }).join('');

            var notesHtml = o.specialInstructions
                ? '<div class="order-note-callout mb-2"><i class="fa-regular fa-note-sticky me-1" aria-hidden="true"></i>' + AppAjax.escapeHtml(o.specialInstructions) + '</div>'
                : '';

            return '<div class="col-12 col-xl-6">' +
                '<div class="card border-0 p-3 p-md-4 h-100 order-card order-status-' + o.status + (isNew ? ' order-card-new' : '') + '">' +
                '<div class="d-flex flex-wrap justify-content-between align-items-start gap-2 mb-3">' +
                '<div>' +
                '<div class="d-flex flex-wrap align-items-center gap-2 mb-1">' +
                '<span class="order-table-chip">Table ' + AppAjax.escapeHtml(o.tableNumber) + '</span>' +
                formatElapsedBadge(o.orderedAt, o.status) +
                (isNew ? '<span class="order-new-badge">NEW</span>' : '') +
                '</div>' +
                '<div class="order-number-mono mb-1">' + AppAjax.escapeHtml(o.orderNumber) + '</div>' +
                '<div class="small text-muted"><i class="fa-solid fa-user me-1" aria-hidden="true"></i>' + AppAjax.escapeHtml(o.customerName) + ' &bull; ' + AppAjax.escapeHtml(o.customerMobile) + '</div>' +
                '<div class="small text-muted"><i class="fa-regular fa-clock me-1" aria-hidden="true"></i>' + AppAjax.formatUtcDateTime(o.orderedAt) + '</div>' +
                '</div>' +
                AppAjax.renderStatusPill(o.status) +
                '</div>' +
                notesHtml +
                '<ul class="list-unstyled order-items-box mb-3">' + lines + '</ul>' +
                '<div class="order-card-footer">' +
                '<div class="order-total-row"><span class="small text-muted fw-semibold">Grand Total</span><strong class="fs-5 text-dark tabular-nums">' + AppAjax.formatCurrency(o.grandTotal) + '</strong></div>' +
                nextButtons(o) +
                '</div></div></div>';
        }).join('');

        $('#orders-container').html(html);
    }

    function updateSyncLabel(isError) {
        var $badge = $('#live-sync-status');
        $badge.toggleClass('sync-error', !!isError);
        if (isError) {
            $('#live-sync-label').text('Reconnecting live feed...');
            return;
        }
        if (!lastSyncAt) {
            $('#live-sync-label').text('Live • Syncing automatically');
            return;
        }
        var secs = Math.max(0, Math.round((Date.now() - lastSyncAt) / 1000));
        $('#live-sync-label').text(secs <= 1 ? 'Live • Updated just now' : 'Live • Updated ' + secs + 's ago');
    }

    function scheduleNextPoll() {
        if (pollTimer) window.clearTimeout(pollTimer);
        if (document.hidden) return;
        pollTimer = window.setTimeout(function () {
            loadOrders(true);
        }, FAST_POLL_MS);
    }

    function loadOrders(silent) {
        if (isSyncing) return;
        isSyncing = true;

        var payload = {
            status: null,
            searchTerm: null,
            pageNumber: 1,
            pageSize: 50
        };

        AppAjax.postJson('/Orders/List', payload, { silent: silent })
            .done(function (res) {
                if (!res || !res.success || !res.data) {
                    updateSyncLabel(true);
                    return;
                }
                lastSyncAt = Date.now();
                updateSyncLabel(false);

                var items = res.data.items || [];
                allOrdersCache = items;

                if (knownOrderIds !== null) {
                    var freshOrders = [];
                    items.forEach(function (o) {
                        if (!knownOrderIds[o.orderId]) {
                            freshOrders.push(o);
                            newlyArrivedIds[o.orderId] = true;
                            window.setTimeout(function () {
                                delete newlyArrivedIds[o.orderId];
                                lastRenderSignature = '';
                                renderOrders(filterOrders(allOrdersCache));
                            }, 12000);
                        }
                    });
                    if (freshOrders.length > 0) {
                        var newest = freshOrders[0];
                        var msg = freshOrders.length === 1
                            ? 'New order for Table ' + newest.tableNumber + ' (' + newest.orderNumber + ')'
                            : freshOrders.length + ' new orders just arrived!';
                        AppAjax.showAlert(msg, 'success', { title: 'Live Order Arrived' });
                    }
                }

                knownOrderIds = {};
                items.forEach(function (o) { knownOrderIds[o.orderId] = true; });

                updateCounts(items);
                renderOrders(filterOrders(items));
            })
            .fail(function () {
                updateSyncLabel(true);
            })
            .always(function () {
                isSyncing = false;
                scheduleNextPoll();
            });
    }

    $(function () {
        loadOrders(false);

        window.setInterval(function () {
            if (!document.hidden && lastSyncAt) updateSyncLabel(false);
        }, 5000);

        document.addEventListener('visibilitychange', function () {
            if (!document.hidden) loadOrders(true);
        });

        $('#btn-refresh-orders').on('click', function () {
            var $icon = $(this).find('i').addClass('fa-spin');
            lastRenderSignature = '';
            loadOrders(false);
            window.setTimeout(function () { $icon.removeClass('fa-spin'); }, 650);
        });

        $(document).on('click', '.order-chip', function () {
            var $chip = $(this);
            activeFilter = String($chip.data('filter'));
            $('.order-chip').removeClass('active').attr('aria-selected', 'false');
            $chip.addClass('active').attr('aria-selected', 'true');
            renderOrders(filterOrders(allOrdersCache));
        });

        $('#order-search').on('input', function () {
            renderOrders(filterOrders(allOrdersCache));
        });

        $(document).on('click', '.btn-transition', function () {
            var $b = $(this);
            var orderId = Number($b.data('id'));
            var cur = Number($b.data('cur'));
            var next = Number($b.data('next'));

            function perform(remarks) {
                $b.prop('disabled', true);
                AppAjax.postJson('/Orders/UpdateStatus', {
                    orderId: orderId,
                    currentStatus: cur,
                    newStatus: next,
                    remarks: remarks
                }).done(function (res) {
                    if (res && res.success) {
                        AppAjax.showAlert(res.message, 'success');
                        lastRenderSignature = '';
                        loadOrders(true);
                    } else {
                        AppAjax.showAlert((res && res.message) || 'Could not update order.', 'danger');
                    }
                }).fail(function (xhr) {
                    AppAjax.showAlert((xhr.responseJSON && xhr.responseJSON.message) || 'Status update failed — refreshing live list.', 'warning');
                    lastRenderSignature = '';
                    loadOrders(true);
                }).always(function () {
                    $b.prop('disabled', false);
                });
            }

            if (next === 6) {
                AppAjax.prompt({
                    title: 'Cancel Order',
                    message: 'Add an optional reason for cancelling this order.',
                    placeholder: 'e.g. Guest requested cancellation',
                    confirmText: 'Cancel Order',
                    cancelText: 'Keep Order',
                    destructive: true
                }).then(function (reason) {
                    if (reason === null) return;
                    perform((reason || '').trim() || 'Cancelled by admin');
                });
            } else {
                perform(null);
            }
        });
    });
})(jQuery);
