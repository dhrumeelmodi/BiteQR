(function ($) {
    'use strict';

    function toggleFilterInputs() {
        var type = $('#report-type').val();
        $('#wrap-single-date').toggleClass('d-none', type !== 'daily');
        $('#wrap-year').toggleClass('d-none', type !== 'monthly');
        var range = type !== 'daily' && type !== 'monthly' && type !== 'yearly';
        $('#wrap-from-date,#wrap-to-date').toggleClass('d-none', !range);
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

    function renderReport(r) {
        $('#report-title').text(r.reportTitle || 'Report');
        $('#report-period').text('Period: ' + (r.periodDescription || '-'));

        var sumHtml = '';
        Object.keys(r.summary || {}).forEach(function (k) {
            sumHtml += '<div class="col-6 col-md-3 col-xl-2"><div class="bg-white border rounded-3 p-2">' +
                       '<div class="small text-muted">' + AppAjax.escapeHtml(k) + '</div>' +
                       '<div class="fw-bold text-teal">' + AppAjax.escapeHtml(r.summary[k]) + '</div></div></div>';
        });
        $('#report-summary-row').html(sumHtml);

        var cols = r.columns || [];
        $('#report-thead').html('<tr>' + cols.map(function (c) { return '<th>' + AppAjax.escapeHtml(c) + '</th>'; }).join('') + '</tr>');

        var rows = r.rows || [];
        if (!rows.length) {
            $('#report-tbody').html('<tr><td colspan="' + Math.max(1, cols.length) + '" class="text-center text-muted py-4">No records found for this period.</td></tr>');
            return;
        }
        $('#report-tbody').html(rows.map(function (row) {
            return '<tr>' + row.map(function (v) { return '<td>' + AppAjax.escapeHtml(v) + '</td>'; }).join('') + '</tr>';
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

