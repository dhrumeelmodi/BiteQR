(function ($) {
    'use strict';

    var charts = {};
    var lastSeenOrderId = null;

    function destroyChart(key) {
        if (charts[key]) {
            charts[key].destroy();
            delete charts[key];
        }
    }

    function renderCharts(d) {
        // Chart.js v2.9.4 compatible configuration (100% offline)
        var hourlyLabels = [];
        var hourlyCounts = [];
        var hMap = {};
        (d.hourlyOrders || []).forEach(function (x) { hMap[x.hourOfDay] = x.orderCount; });
        for (var h = 0; h < 24; h++) {
            hourlyLabels.push(String(h).padStart(2, '0') + ':00');
            hourlyCounts.push(hMap[h] || 0);
        }

        destroyChart('hourly');
        charts.hourly = new Chart(document.getElementById('chart-hourly'), {
            type: 'bar',
            data: { labels: hourlyLabels, datasets: [{ label: 'Orders', data: hourlyCounts, backgroundColor: '#0B6E66' }] },
            options: { responsive: true, maintainAspectRatio: false, legend: { display: false }, scales: { yAxes: [{ ticks: { beginAtZero: true, precision: 0 }, gridLines: { color: '#E4DFD3' } }], xAxes: [{ gridLines: { display: false } }] } }
        });

        destroyChart('daily');
        charts.daily = new Chart(document.getElementById('chart-daily-rev'), {
            type: 'line',
            data: {
                labels: (d.dailyRevenue || []).map(function (x) { return String(x.orderDate).slice(0, 10); }),
                datasets: [{ label: 'Completed Revenue (₹)', data: (d.dailyRevenue || []).map(function (x) { return x.completedRevenue; }), borderColor: '#0B6E66', backgroundColor: 'rgba(11,110,102,0.08)', pointBackgroundColor: '#0B6E66', fill: true }]
            },
            options: { responsive: true, maintainAspectRatio: false, scales: { yAxes: [{ ticks: { beginAtZero: true }, gridLines: { color: '#E4DFD3' } }], xAxes: [{ gridLines: { display: false } }] } }
        });

        destroyChart('status');
        charts.status = new Chart(document.getElementById('chart-status'), {
            type: 'doughnut',
            data: {
                labels: (d.statusDistribution || []).map(function (x) { return x.statusLabel; }),
                datasets: [{ data: (d.statusDistribution || []).map(function (x) { return x.count; }), backgroundColor: ['#2F6FB0', '#0B6E66', '#B7791F', '#2F7D4F', '#CFC8B7', '#B93A2A'] }]
            },
            options: { responsive: true, maintainAspectRatio: false }
        });

        destroyChart('topItems');
        var topItemsList = d.topItems || [];
        charts.topItems = new Chart(document.getElementById('chart-top-items'), {
            type: 'horizontalBar',
            data: {
                labels: topItemsList.map(function (x) { return x.itemName; }),
                datasets: [{
                    label: 'Qty Sold',
                    data: topItemsList.map(function (x) { return x.totalQuantity; }),
                    backgroundColor: topItemsList.map(function (_, idx) { return idx === 0 ? '#E8A33D' : '#0B6E66'; })
                }]
            },
            options: { responsive: true, maintainAspectRatio: false, legend: { display: false }, scales: { xAxes: [{ ticks: { beginAtZero: true, precision: 0 }, gridLines: { color: '#E4DFD3' } }], yAxes: [{ gridLines: { display: false } }] } }
        });

        destroyChart('monthly');
        charts.monthly = new Chart(document.getElementById('chart-monthly'), {
            type: 'bar',
            data: {
                labels: (d.monthlyRevenue || []).map(function (x) { return x.yearMonthLabel; }),
                datasets: [{ label: 'Revenue (₹)', data: (d.monthlyRevenue || []).map(function (x) { return x.completedRevenue; }), backgroundColor: '#0B6E66' }]
            },
            options: { responsive: true, maintainAspectRatio: false, legend: { display: false }, scales: { yAxes: [{ ticks: { beginAtZero: true }, gridLines: { color: '#E4DFD3' } }], xAxes: [{ gridLines: { display: false } }] } }
        });
    }

    function loadSummary(silent) {
        AppAjax.postJson('/Admin/GetDashboardSummary', {}, { silent: silent })
            .done(function (res) {
                if (!res || !res.success || !res.data) return;
                var d = res.data;
                $('#kpi-orders-today').text(d.totalOrdersToday);
                $('#kpi-revenue-today').text(AppAjax.formatCurrency(d.completedRevenueToday));
                $('#kpi-active-orders').text(d.pendingOrders + d.acceptedOrders + d.preparingOrders + d.readyOrders);
                $('#kpi-active-tables').text(d.activeTables);
                $('#stat-pending').text(d.pendingOrders);
                $('#stat-accepted').text(d.acceptedOrders);
                $('#stat-preparing').text(d.preparingOrders);
                $('#stat-ready').text(d.readyOrders);
                $('#stat-completed').text(d.completedOrdersToday);
                $('#stat-cancelled').text(d.cancelledOrdersToday);

                if (lastSeenOrderId !== null && d.latestOrderId > lastSeenOrderId) {
                    AppAjax.showAlert('New incoming order received! Open Live Orders to manage.', 'info');
                }
                lastSeenOrderId = d.latestOrderId;
                renderCharts(d);
            });
    }

    $(function () {
        loadSummary(false);
        var pollSec = Math.max(5, Number($('#dashboard-config').data('poll-seconds')) || 10);
        window.setInterval(function () { loadSummary(true); }, pollSec * 1000);
    });
})(jQuery);

