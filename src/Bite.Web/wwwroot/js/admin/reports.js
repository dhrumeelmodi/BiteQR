(function ($) {
    'use strict';

    function toggleFilterInputs() {
        var type = $('#report-type').val();
        var isDaily = type === 'daily';
        var isMonthly = type === 'monthly';
        var isYearly = type === 'yearly';
        var showRange = !isDaily && !isMonthly && !isYearly;

        $('#wrap-single-date').toggleClass('d-none', !isDaily);
        $('#wrap-year').toggleClass('d-none', !isMonthly && !isYearly);
        $('#wrap-from-date,#wrap-to-date').toggleClass('d-none', !showRange);
    }

    function buildPayload(extra) {
        var p = {
            reportType: $('#report-type').val(),
            reportDate: $('#report-date').val() || null,
            fromDate: $('#from-date').val() || null,
            toDate: $('#to-date').val() || null,
            year: Number($('#report-year').val()) || new Date().getFullYear()
        };
        return $.extend(p, extra || {});
    }

    function kpiMeta(label) {
        var l = String(label || '').toLowerCase();
        if (l.indexOf('revenue') !== -1 || l.indexOf('sales') !== -1 || l.indexOf('total value') !== -1) {
            return { icon: 'fa-indian-rupee-sign', tone: 'tone-success', highlight: true };
        }
        if (l.indexOf('cancel') !== -1) return { icon: 'fa-ban', tone: 'tone-danger', highlight: false };
        if (l.indexOf('pending') !== -1 || l.indexOf('active') !== -1) return { icon: 'fa-clock', tone: 'tone-warning', highlight: false };
        if (l.indexOf('tax') !== -1 || l.indexOf('gst') !== -1) return { icon: 'fa-percent', tone: 'tone-info', highlight: false };
        if (l.indexOf('completed') !== -1) return { icon: 'fa-circle-check', tone: 'tone-success', highlight: false };
        if (l.indexOf('order') !== -1) return { icon: 'fa-receipt', tone: '', highlight: true };
        if (l.indexOf('item') !== -1 || l.indexOf('qty') !== -1) return { icon: 'fa-utensils', tone: 'tone-info', highlight: false };
        if (l.indexOf('customer') !== -1) return { icon: 'fa-users', tone: 'tone-info', highlight: false };
        return { icon: 'fa-chart-simple', tone: 'tone-neutral', highlight: false };
    }

    function statusPillFromText(text) {
        var map = {
            'pending': 1,
            'accepted': 2,
            'preparing': 3,
            'ready': 4,
            'completed': 5,
            'served': 5,
            'cancelled': 6
        };
        var key = String(text || '').trim().toLowerCase();
        return map[key] ? AppAjax.renderStatusPill(map[key]) : null;
    }

    function isNumericCol(colName) {
        var l = String(colName || '').toLowerCase();
        return l.indexOf('₹') !== -1 || l.indexOf('total') !== -1 || l.indexOf('subtotal') !== -1
            || l.indexOf('tax') !== -1 || l.indexOf('revenue') !== -1 || l.indexOf('amount') !== -1
            || l.indexOf('price') !== -1 || l.indexOf('qty') !== -1 || l.indexOf('count') !== -1
            || l.indexOf('orders') !== -1;
    }

    function formatCell(colName, value) {
        var col = String(colName || '').toLowerCase();
        var raw = value === null || value === undefined ? '' : String(value);

        if (col === 'status') {
            var pill = statusPillFromText(raw);
            if (pill) return pill;
        }
        if (col.indexOf('order #') !== -1 || col.indexOf('order number') !== -1) {
            return '<span class="report-order-mono">' + AppAjax.escapeHtml(raw) + '</span>';
        }
        if (col === 'table' && raw) {
            return '<span class="report-table-chip">' + AppAjax.escapeHtml(raw) + '</span>';
        }
        if (col === 'mobile' && raw) {
            return '<span class="font-mono-num">' + AppAjax.escapeHtml(raw) + '</span>';
        }
        if (isNumericCol(colName)) {
            return '<span class="tabular-nums fw-semibold">' + AppAjax.escapeHtml(raw) + '</span>';
        }
        return AppAjax.escapeHtml(raw);
    }

    function renderReport(r) {
        $('#report-title').text(r.reportTitle || 'Report Output');
        $('#report-period').html('<i class="fa-regular fa-calendar" aria-hidden="true"></i><span>Period: ' + AppAjax.escapeHtml(r.periodDescription || '-') + '</span>');

        var rows = r.rows || [];
        $('#report-row-count')
            .html('<i class="fa-solid fa-table-list" aria-hidden="true"></i><span>' + rows.length + (rows.length === 1 ? ' record' : ' records') + '</span>')
            .removeClass('d-none');

        var sumObj = r.summary || {};
        var sumHtml = Object.keys(sumObj).map(function (k) {
            var meta = kpiMeta(k);
            return '<div class="report-kpi-card' + (meta.highlight ? ' is-highlight' : '') + '">' +
                '<div class="report-kpi-top">' +
                '<span class="report-kpi-label">' + AppAjax.escapeHtml(k) + '</span>' +
                '<span class="report-kpi-icon ' + meta.tone + '" aria-hidden="true"><i class="fa-solid ' + meta.icon + '"></i></span>' +
                '</div>' +
                '<div class="report-kpi-value">' + AppAjax.escapeHtml(sumObj[k]) + '</div>' +
                '</div>';
        }).join('');
        $('#report-summary-row').html(sumHtml);

        var cols = r.columns || [];
        $('#report-thead').html('<tr>' + cols.map(function (c) {
            var cls = isNumericCol(c) ? ' class="text-end"' : '';
            return '<th' + cls + '>' + AppAjax.escapeHtml(c) + '</th>';
        }).join('') + '</tr>');

        if (!rows.length) {
            $('#report-tbody').html(
                '<tr><td colspan="' + Math.max(1, cols.length) + '" class="text-center py-5">' +
                '<i class="fa-regular fa-folder-open fa-2x text-muted mb-2 d-block" aria-hidden="true"></i>' +
                '<div class="fw-semibold text-dark">No records found for this period</div>' +
                '<div class="small text-muted">Try selecting another date range or report type.</div>' +
                '</td></tr>'
            );
            return;
        }

        $('#report-tbody').html(rows.map(function (row) {
            var cells = row.map(function (v, idx) {
                var colName = cols[idx] || '';
                var classes = [];
                if (isNumericCol(colName)) classes.push('text-end');
                if (idx === 0) classes.push('mobile-card-title');
                var clsAttr = classes.length ? ' class="' + classes.join(' ') + '"' : '';
                return '<td data-label="' + AppAjax.escapeHtml(colName) + '"' + clsAttr + '>' + formatCell(colName, v) + '</td>';
            }).join('');
            return '<tr>' + cells + '</tr>';
        }).join(''));
    }

    function runReport() {
        AppAjax.postJson('/Reports/Run', buildPayload())
            .done(function (res) {
                if (res && res.success && res.data) renderReport(res.data);
                else AppAjax.showAlert((res && res.message) || 'Could not load report.', 'danger');
            })
            .fail(function (xhr) {
                AppAjax.showAlert((xhr.responseJSON && xhr.responseJSON.message) || 'Report execution failed.', 'danger');
            });
    }

    function exportReport(format) {
        AppAjax.setLoading(true);
        fetch('/Reports/Export', {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json',
                'RequestVerificationToken': AppAjax.getCsrfToken()
            },
            body: JSON.stringify(buildPayload({ format: Number(format) }))
        }).then(function (resp) {
            if (!resp.ok) throw new Error('Export failed.');
            var disp = resp.headers.get('Content-Disposition') || '';
            var match = /filename="?([^";]+)"?/i.exec(disp);
            var fileName = match ? match[1] : 'report.bin';
            return resp.blob().then(function (blob) { return { blob: blob, fileName: fileName }; });
        }).then(function (out) {
            var url = URL.createObjectURL(out.blob);
            var a = document.createElement('a');
            a.href = url;
            a.download = out.fileName;
            document.body.appendChild(a);
            a.click();
            a.remove();
            URL.revokeObjectURL(url);
            AppAjax.showAlert('Report exported successfully.', 'success');
        }).catch(function () {
            AppAjax.showAlert('Unable to export report. Please try again.', 'danger');
        }).finally(function () {
            AppAjax.setLoading(false);
        });
    }

    var defaultFilters = {};

    function captureDefaults() {
        defaultFilters = {
            reportType: $('#report-type').val() || 'daily',
            reportDate: $('#report-date').val() || '',
            fromDate: $('#from-date').val() || '',
            toDate: $('#to-date').val() || '',
            year: $('#report-year').val() || String(new Date().getFullYear())
        };
    }

    function resetFilters() {
        $('#report-type').val(defaultFilters.reportType || 'daily');
        if (window.AppAjax && typeof window.AppAjax.refreshSelect === 'function') {
            window.AppAjax.refreshSelect('#report-type');
        }
        $('#report-date').val(defaultFilters.reportDate || '');
        $('#from-date').val(defaultFilters.fromDate || '');
        $('#to-date').val(defaultFilters.toDate || '');
        $('#report-year').val(defaultFilters.year || String(new Date().getFullYear()));
        toggleFilterInputs();
        runReport();
    }

    $(function () {
        captureDefaults();
        toggleFilterInputs();
        runReport();
        $('#report-type').on('change', function () { toggleFilterInputs(); runReport(); });
        $('#report-filter-form').on('submit', function (e) { e.preventDefault(); runReport(); });
        $('#btn-reset-report').on('click', resetFilters);
        $('.btn-export').on('click', function () { exportReport($(this).data('format')); });
    });
})(jQuery);
