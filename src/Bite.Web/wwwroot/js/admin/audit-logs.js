(function ($) {
    'use strict';

    var page = 1;
    var pageSize = 25;
    var totalPages = 1;
    var rowsCache = [];
    var detailModal = null;

    var actionCatalog = {
        LOGIN_SUCCESS:              { label: 'Signed In',                 icon: 'fa-right-to-bracket',   tone: 'success' },
        LOGIN_FAILED_UNKNOWN:       { label: 'Failed Sign-In (Unknown)',  icon: 'fa-triangle-exclamation', tone: 'danger' },
        LOGIN_FAILED_BAD_PASSWORD:  { label: 'Wrong Password Attempt',    icon: 'fa-triangle-exclamation', tone: 'danger' },
        LOGIN_LOCKED_OUT:           { label: 'Account Locked Out',        icon: 'fa-lock',               tone: 'danger' },
        LOGOUT:                     { label: 'Signed Out',                icon: 'fa-right-from-bracket', tone: 'neutral' },
        ORDER_CREATED:              { label: 'New Order Placed',          icon: 'fa-bag-shopping',       tone: 'teal' },
        ORDER_STATUS_UPDATED:       { label: 'Order Status Updated',      icon: 'fa-bell-concierge',     tone: 'teal' },
        RESTAURANT_BRANDING_UPDATED:{ label: 'Restaurant Settings Saved', icon: 'fa-store',              tone: 'teal' },
        TABLE_CREATED:              { label: 'Table Added',               icon: 'fa-plus',               tone: 'success' },
        TABLE_UPDATED:              { label: 'Table Updated',             icon: 'fa-pen-to-square',      tone: 'warning' },
        TABLE_ACTIVATED:            { label: 'Table Activated',           icon: 'fa-circle-check',       tone: 'success' },
        TABLE_DEACTIVATED:          { label: 'Table Deactivated',         icon: 'fa-circle-pause',       tone: 'warning' },
        TABLE_DELETED:              { label: 'Table Deleted',             icon: 'fa-trash-can',          tone: 'danger' },
        TABLE_QR_GENERATED:         { label: 'QR Code Generated',         icon: 'fa-qrcode',             tone: 'warning' },
        ADMIN_CREATED:              { label: 'Staff Account Added',       icon: 'fa-user-plus',          tone: 'success' },
        ADMIN_UPDATED:              { label: 'Staff Account Updated',     icon: 'fa-user-pen',           tone: 'warning' },
        ADMIN_PROFILE_UPDATED:      { label: 'Profile Updated',           icon: 'fa-user-gear',          tone: 'teal' },
        ADMIN_PASSWORD_CHANGED:     { label: 'Password Changed',          icon: 'fa-key',                tone: 'warning' },
        ADMIN_PASSWORD_RESET:       { label: 'Password Reset (Email OTP)',icon: 'fa-envelope-circle-check', tone: 'warning' },
        ADMIN_UNLOCKED:             { label: 'Staff Account Unlocked',    icon: 'fa-lock-open',          tone: 'success' },
        ADMIN_ACTIVATED:            { label: 'Staff Account Activated',   icon: 'fa-user-check',         tone: 'success' },
        ADMIN_DEACTIVATED:          { label: 'Staff Account Deactivated', icon: 'fa-user-slash',         tone: 'danger' },
        ADMIN_DELETED:              { label: 'Staff Account Deleted',     icon: 'fa-user-minus',         tone: 'danger' }
    };

    var detailKeyLabels = {
        name: 'Restaurant Name',
        taxRatePercent: 'GST / Tax Rate',
        currencyCode: 'Currency',
        dietaryMode: 'Menu Dietary Mode',
        showPrepTime: 'Show Prep Time',
        enableCustomerReceiptPrint: 'Customer Print Receipt',
        logoChanged: 'Logo Updated',
        customerName: 'Customer Name',
        customerMobile: 'Customer Mobile',
        customerEmail: 'Customer Email',
        tableNumber: 'Table Number',
        grandTotal: 'Order Total',
        newStatus: 'Updated Status',
        remarks: 'Remarks',
        roleName: 'Role',
        fullName: 'Full Name',
        email: 'Email',
        username: 'Username',
        isActive: 'Active Status',
        reason: 'Reason'
    };

    function describeAction(action) {
        var key = String(action || '').toUpperCase();
        if (actionCatalog[key]) return actionCatalog[key];
        var pretty = key.replace(/_/g, ' ').toLowerCase().replace(/\b\w/g, function (m) { return m.toUpperCase(); });
        var tone = 'teal';
        if (/FAIL|DELETE|DEACTIVAT|CANCEL|LOCK/.test(key)) tone = 'danger';
        else if (/CREATE|SUCCESS|ACTIVATE/.test(key)) tone = 'success';
        else if (/PASSWORD|RESET|UNLOCK|QR|UPDATE/.test(key)) tone = 'warning';
        return { label: pretty || 'Activity', icon: 'fa-clipboard-list', tone: tone };
    }

    function toneClasses(tone) {
        if (tone === 'danger') return 'bg-danger bg-opacity-10 text-danger border border-danger border-opacity-25';
        if (tone === 'success') return 'bg-success-subtle text-success border border-success-subtle';
        if (tone === 'warning') return 'bg-warning bg-opacity-10 text-dark border border-warning';
        if (tone === 'neutral') return 'bg-secondary-subtle text-secondary border';
        return 'bg-teal-subtle text-teal border border-teal-subtle';
    }

    function actionBadge(action) {
        var meta = describeAction(action);
        return '<span class="badge rounded-pill px-2 py-1 d-inline-flex align-items-center gap-1 ' + toneClasses(meta.tone) + '">' +
            '<i class="fa-solid ' + meta.icon + '" style="font-size:0.7rem;" aria-hidden="true"></i>' +
            '<span>' + AppAjax.escapeHtml(meta.label) + '</span></span>';
    }

    function formatEntity(entityType, entityId) {
        var t = String(entityType || 'Record');
        var pretty = t === 'RestaurantTable' ? 'Table' : (t === 'AdminUser' ? 'Admin' : t);
        if (!entityId) return '<strong>' + AppAjax.escapeHtml(pretty) + '</strong>';
        var idStr = String(entityId);
        var sep = /^ORD-/i.test(idStr) ? ' ' : ' #';
        return '<strong>' + AppAjax.escapeHtml(pretty) + '</strong><span class="text-muted">' + sep + AppAjax.escapeHtml(idStr) + '</span>';
    }

    function formatDetailValue(key, val) {
        if (val === null || val === undefined || val === '') return '-';
        if (typeof val === 'boolean') {
            if (key === 'showPrepTime') return val ? 'Visible to customers' : 'Hidden from customers';
            if (key === 'enableCustomerReceiptPrint') return val ? 'Enabled for customers' : 'Disabled for customers';
            if (key === 'logoChanged') return val ? 'Yes (new image uploaded)' : 'No';
            return val ? 'Yes' : 'No';
        }
        if (key === 'taxRatePercent') {
            var n = Number(val);
            return n === 0 ? '0% (Disabled)' : n + '%';
        }
        if (key === 'grandTotal') {
            return AppAjax.formatCurrency(val);
        }
        if (key === 'dietaryMode') {
            if (String(val) === 'PureVeg') return 'Pure Veg Only';
            if (String(val) === 'VegAndVegan') return 'Veg & Vegan Only';
            return 'All (Veg & Non-Veg)';
        }
        if (typeof val === 'object') return JSON.stringify(val);
        return String(val);
    }

    function renderChangesHtml(detailsJson) {
        if (!detailsJson) return '';
        try {
            var obj = JSON.parse(detailsJson);
            if (!obj || typeof obj !== 'object') throw new Error('not object');
            var keys = Object.keys(obj);
            if (!keys.length) return '';
            var rows = keys.map(function (k) {
                var label = detailKeyLabels[k] || k.replace(/([A-Z])/g, ' $1').replace(/^./, function (c) { return c.toUpperCase(); });
                var value = formatDetailValue(k, obj[k]);
                return '<div class="d-flex justify-content-between align-items-start gap-3 py-2 border-bottom small">' +
                    '<span class="text-muted flex-shrink-0">' + AppAjax.escapeHtml(label) + '</span>' +
                    '<span class="fw-semibold text-end text-dark" style="word-break:break-word;">' + AppAjax.escapeHtml(value) + '</span>' +
                    '</div>';
            }).join('');
            return '<div class="mt-3"><div class="small fw-bold text-dark mb-1"><i class="fa-solid fa-list-check text-teal me-1" aria-hidden="true"></i>What Changed</div>' +
                '<div class="rounded-3 border bg-light px-3">' + rows + '</div></div>';
        } catch (_) {
            return '<div class="mt-3"><div class="small fw-bold text-dark mb-1">Additional Details</div>' +
                '<div class="rounded-3 border bg-light p-2 small" style="word-break:break-word;">' + AppAjax.escapeHtml(detailsJson) + '</div></div>';
        }
    }

    function formatIp(ip) {
        if (!ip) return '-';
        if (ip === '::1' || ip === '127.0.0.1') return 'This PC (Local)';
        return ip;
    }

    function loadAdminsFilter() {
        return AppAjax.postJson('/AuditLogs/Admins', {}, { silent: true }).done(function (res) {
            var opts = '<option value="">All Users</option>';
            ((res && res.data) || []).forEach(function (a) {
                opts += '<option value="' + a.adminUserId + '">' + AppAjax.escapeHtml(a.fullName + ' (@' + a.username + ')') + '</option>';
            });
            $('#audit-admin').html(opts);
        });
    }

    function loadLogs(silent) {
        var adminVal = $('#audit-admin').val();
        var payload = {
            adminUserId: adminVal ? Number(adminVal) : null,
            actorType: $('#audit-actor-type').val() || null,
            fromDate: $('#audit-from').val() || null,
            toDate: $('#audit-to').val() || null,
            searchTerm: ($('#audit-search').val() || '').trim() || null,
            pageNumber: page,
            pageSize: pageSize
        };

        AppAjax.postJson('/AuditLogs/List', payload, { silent: silent })
            .done(function (res) {
                if (!res || !res.success || !res.data) return;
                rowsCache = res.data.items || [];
                var total = res.data.totalCount || 0;
                totalPages = Math.max(1, res.data.totalPages || 1);

                $('#audit-count-label').text(total + ' activity record(s) found');
                $('#audit-page-label').text('Page ' + page + ' of ' + totalPages);
                $('#btn-audit-prev').prop('disabled', page <= 1);
                $('#btn-audit-next').prop('disabled', page >= totalPages);

                if (!rowsCache.length) {
                    $('#audit-tbody').html('<tr><td colspan="6" class="text-center text-muted py-4">No activity records match your filters.</td></tr>');
                    return;
                }

                var html = rowsCache.map(function (r) {
                    var isCustomer = String(r.actorType || '').toLowerCase() === 'customer';
                    var displayWho = (isCustomer && r.customerName) ? r.customerName : (r.actorName || 'System');
                    var whoSub;
                    if (isCustomer) {
                        whoSub = 'Customer' + (r.customerMobile ? ' &bull; ' + AppAjax.escapeHtml(r.customerMobile) : '');
                    } else {
                        whoSub = AppAjax.escapeHtml(r.actorType) +
                            (r.actorUsername && r.actorUsername !== '-' ? ' &bull; @' + AppAjax.escapeHtml(r.actorUsername) : '');
                    }
                    var recordExtra = '';
                    if (r.entityType === 'Order' && (r.tableNumber || r.orderGrandTotal !== null && r.orderGrandTotal !== undefined)) {
                        var parts = [];
                        if (r.tableNumber) parts.push('Table ' + AppAjax.escapeHtml(r.tableNumber));
                        if (r.orderGrandTotal !== null && r.orderGrandTotal !== undefined) parts.push(AppAjax.formatCurrency(r.orderGrandTotal));
                        recordExtra = '<div class="text-muted" style="font-size:0.74rem;">' + parts.join(' &bull; ') + '</div>';
                    }
                    var ipLabel = formatIp(r.ipAddress);

                    return '<tr>' +
                        // Column 1: Desktop shows ONLY timestamp; Mobile card header shows Badge + Timestamp
                        '<td class="mobile-card-title text-nowrap">' +
                            '<div class="d-flex d-md-none justify-content-between align-items-center gap-2 flex-wrap">' +
                                actionBadge(r.action) +
                                '<span class="small text-muted">' + AppAjax.formatUtcDateTime(r.createdAt) + '</span>' +
                            '</div>' +
                            '<span class="d-none d-md-inline small text-muted">' + AppAjax.formatUtcDateTime(r.createdAt) + '</span>' +
                        '</td>' +
                        '<td data-label="Who"><div class="min-w-0"><div class="fw-semibold small">' + AppAjax.escapeHtml(displayWho) + '</div>' +
                            '<div class="text-muted" style="font-size:0.74rem;">' + whoSub + '</div></div></td>' +
                        '<td data-label="Activity" class="d-none d-md-table-cell">' + actionBadge(r.action) + '</td>' +
                        '<td data-label="Record" class="small"><div>' + formatEntity(r.entityType, r.entityId) + '</div>' + recordExtra + '</td>' +
                        '<td data-label="Device IP" class="small text-muted" style="max-width:175px;word-break:break-all;">' + AppAjax.escapeHtml(ipLabel) + '</td>' +
                        '<td class="text-end mobile-card-actions">' +
                            '<button type="button" class="btn btn-sm btn-outline-teal btn-view-detail" data-id="' + r.auditLogId + '">' +
                                '<i class="fa-regular fa-eye me-1" aria-hidden="true"></i>View' +
                            '</button>' +
                        '</td></tr>';
                }).join('');
                $('#audit-tbody').html(html);
            })
            .fail(function (xhr) {
                AppAjax.showAlert((xhr.responseJSON && xhr.responseJSON.message) || 'Could not load audit logs.', 'danger');
            });
    }

    function openDetailModal(row) {
        var meta = describeAction(row.action);
        var isCustomer = String(row.actorType || '').toLowerCase() === 'customer';
        var displayWho = (isCustomer && row.customerName) ? row.customerName : (row.actorName || 'System');
        var whoSub = isCustomer
            ? ('Customer' + (row.customerMobile ? ' • ' + row.customerMobile : ''))
            : (row.actorType + (row.actorUsername && row.actorUsername !== '-' ? ' • @' + row.actorUsername : ''));

        $('#ad-icon-wrap').attr('class', 'd-inline-flex align-items-center justify-content-center rounded-3 flex-shrink-0 ' + toneClasses(meta.tone))
            .html('<i class="fa-solid ' + meta.icon + '" aria-hidden="true"></i>');
        $('#auditDetailModalLabel').text(meta.label);
        $('#ad-event-sub').text('Activity #' + row.auditLogId + ' • ' + AppAjax.formatUtcDateTime(row.createdAt));

        var customerCard = '';
        if (row.customerName || row.customerMobile || row.customerEmail || row.tableNumber || (row.orderGrandTotal !== null && row.orderGrandTotal !== undefined)) {
            customerCard =
                '<div class="mt-3">' +
                    '<div class="small fw-bold text-dark mb-1"><i class="fa-solid fa-user text-teal me-1" aria-hidden="true"></i>Customer &amp; Order Information</div>' +
                    '<div class="rounded-3 border bg-light px-3">' +
                        (row.customerName ? '<div class="d-flex justify-content-between align-items-start gap-3 py-2 border-bottom small"><span class="text-muted flex-shrink-0">Customer Name</span><span class="fw-semibold text-end text-dark text-break">' + AppAjax.escapeHtml(row.customerName) + '</span></div>' : '') +
                        (row.customerMobile ? '<div class="d-flex justify-content-between align-items-start gap-3 py-2 border-bottom small"><span class="text-muted flex-shrink-0">Mobile Number</span><span class="fw-semibold text-end text-dark">' + AppAjax.escapeHtml(row.customerMobile) + '</span></div>' : '') +
                        (row.customerEmail ? '<div class="d-flex justify-content-between align-items-start gap-3 py-2 border-bottom small"><span class="text-muted flex-shrink-0">Email</span><span class="fw-semibold text-end text-dark text-break">' + AppAjax.escapeHtml(row.customerEmail) + '</span></div>' : '') +
                        (row.tableNumber ? '<div class="d-flex justify-content-between align-items-start gap-3 py-2 border-bottom small"><span class="text-muted flex-shrink-0">Table</span><span class="fw-semibold text-end text-dark">Table ' + AppAjax.escapeHtml(row.tableNumber) + '</span></div>' : '') +
                        (row.orderGrandTotal !== null && row.orderGrandTotal !== undefined ? '<div class="d-flex justify-content-between align-items-start gap-3 py-2 small"><span class="text-muted flex-shrink-0">Order Total</span><span class="fw-bold text-end text-teal">' + AppAjax.formatCurrency(row.orderGrandTotal) + '</span></div>' : '') +
                    '</div>' +
                '</div>';
        }

        var html =
            '<div class="row g-2 mb-3 small">' +
                '<div class="col-12 col-sm-6">' +
                    '<div class="rounded-3 border bg-white p-3 h-100">' +
                        '<div class="text-muted text-uppercase fw-bold mb-1" style="font-size:0.68rem;letter-spacing:0.04em;">Performed By</div>' +
                        '<div class="fw-bold text-dark text-break">' + AppAjax.escapeHtml(displayWho) + '</div>' +
                        '<div class="text-muted small text-break">' + AppAjax.escapeHtml(whoSub) + '</div>' +
                    '</div>' +
                '</div>' +
                '<div class="col-12 col-sm-6">' +
                    '<div class="rounded-3 border bg-white p-3 h-100">' +
                        '<div class="text-muted text-uppercase fw-bold mb-1" style="font-size:0.68rem;letter-spacing:0.04em;">Affected Record</div>' +
                        '<div class="fw-bold text-dark text-break">' + formatEntity(row.entityType, row.entityId) + '</div>' +
                        '<div class="text-muted small">' + AppAjax.formatUtcDateTime(row.createdAt) + '</div>' +
                    '</div>' +
                '</div>' +
            '</div>' +
            '<div class="rounded-3 border bg-light px-3 mb-2 small">' +
                '<div class="d-flex flex-column flex-sm-row justify-content-between align-items-sm-center gap-1 gap-sm-3 py-2' + (row.correlationId ? ' border-bottom' : '') + '">' +
                    '<span class="text-muted fw-semibold flex-shrink-0">Device IP</span>' +
                    '<code class="text-dark bg-white border rounded px-2 py-1 text-sm-end" style="font-size:0.76rem;word-break:break-all;overflow-wrap:anywhere;">' + AppAjax.escapeHtml(formatIp(row.ipAddress)) + '</code>' +
                '</div>' +
                (row.correlationId
                    ? '<div class="d-flex flex-column flex-sm-row justify-content-between align-items-sm-center gap-1 gap-sm-3 py-2">' +
                          '<span class="text-muted fw-semibold flex-shrink-0">Trace ID</span>' +
                          '<code class="text-danger bg-white border rounded px-2 py-1 text-sm-end" style="font-size:0.75rem;word-break:break-all;overflow-wrap:anywhere;">' + AppAjax.escapeHtml(row.correlationId) + '</code>' +
                      '</div>'
                    : '') +
            '</div>' +
            customerCard +
            renderChangesHtml(row.detailsJson);

        $('#audit-detail-body').html(html);
        detailModal.show();
    }

    $(function () {
        detailModal = new bootstrap.Modal(document.getElementById('auditDetailModal'));
        loadAdminsFilter().always(function () { loadLogs(false); });

        $('#audit-filter-form').on('submit', function (e) { e.preventDefault(); page = 1; loadLogs(false); });
        $('#audit-admin, #audit-actor-type').on('change', function () { page = 1; loadLogs(false); });
        $('#btn-audit-refresh').on('click', function () {
            var $icon = $(this).find('i').addClass('fa-spin');
            loadLogs(false);
            window.setTimeout(function () { $icon.removeClass('fa-spin'); }, 650);
        });
        $('#btn-audit-prev').on('click', function () { if (page > 1) { page--; loadLogs(false); } });
        $('#btn-audit-next').on('click', function () { if (page < totalPages) { page++; loadLogs(false); } });

        $(document).on('click', '.btn-view-detail', function () {
            var id = Number($(this).data('id'));
            var row = rowsCache.find(function (x) { return x.auditLogId === id; });
            if (row) openDetailModal(row);
        });
    });
})(jQuery);
