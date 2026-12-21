(function ($) {
    'use strict';

    var tablesCache = [];
    var tableModal, historyModal;

    function renderTables(list) {
        tablesCache = list || [];
        var html = tablesCache.map(function (t) {
            var activeBadge = t.isActive
                ? '<span class="badge bg-success-subtle text-success border border-success-subtle rounded-pill px-2 py-1">Active</span>'
                : '<span class="badge bg-secondary-subtle text-secondary border rounded-pill px-2 py-1">Inactive</span>';
            var orderBadge = t.activeOrderCount > 0
                ? '<span class="badge bg-warning text-dark rounded-pill px-2 py-1"><i class="fa-solid fa-fire-burner me-1" aria-hidden="true"></i>' + t.activeOrderCount + ' Active</span>'
                : '<span class="table-meta-chip"><i class="fa-regular fa-circle-check text-success" aria-hidden="true"></i>Available</span>';
            var qrChip = t.activeQrVersion
                ? '<span class="table-meta-chip text-teal"><i class="fa-solid fa-qrcode" aria-hidden="true"></i>QR v' + t.activeQrVersion + '</span>'
                : '<span class="table-meta-chip text-danger"><i class="fa-solid fa-triangle-exclamation" aria-hidden="true"></i>No QR yet</span>';
            var openMenuBtn = t.qrToken
                ? '<a href="/m/' + encodeURIComponent(t.qrToken) + '" class="btn btn-outline-teal btn-sm" target="_blank" title="Open customer ordering menu for this table"><i class="fa-solid fa-arrow-up-right-from-square me-1" aria-hidden="true"></i>Open Menu</a>'
                : '';

            return '<div class="col-12 col-md-6 col-xl-4">' +
                '<div class="card border-0 p-4 h-100 table-card">' +
                '<div class="d-flex justify-content-between align-items-start gap-2 mb-3">' +
                '<div class="d-flex align-items-center gap-3">' +
                '<span class="table-badge-num">' + AppAjax.escapeHtml(t.tableNumber) + '</span>' +
                '<div><h2 class="h6 fw-bold mb-0">' + AppAjax.escapeHtml(t.tableLabel) + '</h2>' +
                '<div class="small text-muted">' + AppAjax.escapeHtml(t.floorZone || 'Main Dining') + '</div></div>' +
                '</div>' +
                activeBadge + '</div>' +
                '<div class="d-flex flex-wrap gap-2 mb-3">' +
                '<span class="table-meta-chip"><i class="fa-solid fa-users" aria-hidden="true"></i>' + t.capacity + ' Seats</span>' +
                qrChip + orderBadge +
                '</div>' +
                '<div class="d-flex flex-wrap gap-2 mt-auto pt-3 border-top">' +
                '<a href="/Tables/PrintQr/' + t.tableId + '" class="btn btn-teal btn-sm" target="_blank"><i class="fa-solid fa-print me-1" aria-hidden="true"></i>Print QR</a>' +
                openMenuBtn +
                '<a href="/Tables/DownloadQr/' + t.tableId + '" class="btn btn-outline-secondary btn-sm"><i class="fa-solid fa-download me-1" aria-hidden="true"></i>PNG</a>' +
                '<button type="button" class="btn btn-outline-warning btn-sm btn-regen" data-id="' + t.tableId + '"><i class="fa-solid fa-rotate me-1" aria-hidden="true"></i>Regen</button>' +
                '<button type="button" class="btn btn-outline-secondary btn-sm btn-edit-table" data-id="' + t.tableId + '">Edit</button>' +
                '<button type="button" class="btn btn-outline-secondary btn-sm btn-history" data-id="' + t.tableId + '" data-num="' + AppAjax.escapeHtml(t.tableNumber) + '">History</button>' +
                '<button type="button" class="btn btn-outline-danger btn-sm btn-del-table" data-id="' + t.tableId + '" data-num="' + AppAjax.escapeHtml(t.tableNumber) + '"><i class="fa-regular fa-trash-can me-1" aria-hidden="true"></i>Delete</button>' +
                '</div></div></div>';
        }).join('');
        $('#tables-grid').html(html || '<div class="col-12"><div class="card border-0 p-5 text-center text-muted">No tables configured yet.</div></div>');
    }

    function loadTables() {
        AppAjax.postJson('/Tables/List', {}).done(function (res) {
            if (res && res.success) renderTables(res.data);
        });
    }

    $(function () {
        tableModal = new bootstrap.Modal(document.getElementById('tableModal'));
        historyModal = new bootstrap.Modal(document.getElementById('historyModal'));
        loadTables();

        $('#btn-new-table').on('click', function () {
            $('#tableModalLabel').text('Add Dining Table');
            $('#table-id').val('0');
            $('#table-number,#table-label,#table-zone').val('');
            $('#table-capacity').val('4');
            $('#table-active-wrap').addClass('d-none');
            tableModal.show();
        });

        $(document).on('click', '.btn-edit-table', function () {
            var id = Number($(this).data('id'));
            var t = tablesCache.find(function (x) { return x.tableId === id; });
            if (!t) return;
            $('#tableModalLabel').text('Edit Table ' + t.tableNumber);
            $('#table-id').val(t.tableId);
            $('#table-number').val(t.tableNumber);
            $('#table-label').val(t.tableLabel);
            $('#table-capacity').val(t.capacity);
            $('#table-zone').val(t.floorZone || '');
            $('#table-active').prop('checked', t.isActive);
            $('#table-active-wrap').removeClass('d-none');
            tableModal.show();
        });

        $('#table-form').on('submit', function (e) {
            e.preventDefault();
            var id = Number($('#table-id').val());
            var payload = {
                tableId: id,
                tableNumber: $('#table-number').val().trim(),
                tableLabel: $('#table-label').val().trim(),
                capacity: Number($('#table-capacity').val()),
                floorZone: $('#table-zone').val().trim() || null,
                isActive: $('#table-active').is(':checked')
            };
            var url = id > 0 ? '/Tables/Update' : '/Tables/Create';
            AppAjax.postJson(url, payload).done(function (res) {
                if (res && res.success) {
                    tableModal.hide();
                    AppAjax.showAlert(res.message || 'Table saved.', 'success');
                    loadTables();
                } else {
                    AppAjax.showAlert((res && res.message) || 'Could not save table.', 'danger');
                }
            }).fail(function (xhr) {
                AppAjax.showAlert((xhr.responseJSON && xhr.responseJSON.message) || 'Validation error.', 'danger');
            });
        });

        $(document).on('click', '.btn-regen', function () {
            var id = Number($(this).data('id'));
            AppAjax.confirm({
                title: 'Regenerate Table QR?',
                message: 'The previously printed QR code for this table will be revoked immediately for security.',
                confirmText: 'Regenerate',
                cancelText: 'Cancel',
                type: 'warning',
                icon: 'fa-rotate'
            }).then(function (ok) {
                if (!ok) return;
                AppAjax.postJson('/Tables/RegenerateQr', { tableId: id }).done(function (res) {
                    if (res && res.success) {
                        AppAjax.showAlert(res.message, 'success');
                        loadTables();
                    } else {
                        AppAjax.showAlert((res && res.message) || 'Failed to regenerate QR.', 'danger');
                    }
                });
            });
        });

        $(document).on('click', '.btn-del-table', function () {
            var id = Number($(this).data('id'));
            var num = $(this).data('num');
            AppAjax.confirm({
                title: 'Delete Table ' + num + '?',
                message: 'This table will be soft-deleted and its QR code will be revoked immediately. Past order history is preserved.',
                confirmText: 'Delete',
                cancelText: 'Cancel',
                destructive: true
            }).then(function (ok) {
                if (!ok) return;
                AppAjax.postJson('/Tables/Delete', { tableId: id })
                    .done(function (res) {
                        AppAjax.showAlert((res && res.message) || 'Table deleted.', res && res.success ? 'success' : 'warning');
                        loadTables();
                    })
                    .fail(function (xhr) {
                        AppAjax.showAlert((xhr.responseJSON && xhr.responseJSON.message) || 'Could not delete table.', 'warning');
                    });
            });
        });

        $(document).on('click', '.btn-history', function () {
            var num = $(this).data('num');
            $('#historyModalLabel').text('Order History — Table ' + num);
            AppAjax.postJson('/Tables/History', { tableId: Number($(this).data('id')) }).done(function (res) {
                var rows = (res && res.data) || [];
                if (!rows.length) {
                    $('#history-body').html('<p class="text-muted text-center mb-0 py-3">No orders recorded for this table yet.</p>');
                } else {
                    var body = rows.map(function (o) {
                        return '<tr><td><a class="fw-semibold text-teal" href="/Orders/Details/' + o.orderId + '">' + AppAjax.escapeHtml(o.orderNumber) + '</a></td>' +
                               '<td>' + AppAjax.escapeHtml(o.customerName) + '</td>' +
                               '<td>' + AppAjax.renderStatusPill(o.status) + '</td>' +
                               '<td class="text-end tabular-nums fw-semibold">' + AppAjax.formatCurrency(o.grandTotal) + '</td>' +
                               '<td class="small text-muted">' + AppAjax.formatUtcDateTime(o.orderedAt) + '</td></tr>';
                    }).join('');
                    $('#history-body').html('<div class="table-responsive"><table class="table table-hover align-middle"><thead><tr><th>Order #</th><th>Customer</th><th>Status</th><th class="text-end">Total</th><th>Ordered</th></tr></thead><tbody>' + body + '</tbody></table></div>');
                }
                historyModal.show();
            });
        });
    });
})(jQuery);
