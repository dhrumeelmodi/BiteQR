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
            data: { labels: hourlyLabels, datasets: [{ label: 'Orders', data: hourlyCounts, backgroundColor: '#0f766e' }] },
            options: { responsive: true, maintainAspectRatio: false, legend: { display: false }, scales: { yAxes: [{ ticks: { beginAtZero: true, precision: 0 } }] } }
        });

        destroyChart('daily');
        charts.daily = new Chart(document.getElementById('chart-daily-rev'), {
            type: 'line',
            data: {
                labels: (d.dailyRevenue || []).map(function (x) { return String(x.orderDate).slice(0, 10); }),
                datasets: [{ label: 'Completed Revenue (₹)', data: (d.dailyRevenue || []).map(function (x) { return x.completedRevenue; }), borderColor: '#0f766e', backgroundColor: 'rgba(15,118,110,0.12)', fill: true }]
            },
            options: { responsive: true, maintainAspectRatio: false, scales: { yAxes: [{ ticks: { beginAtZero: true } }] } }
        });

        destroyChart('status');
        charts.status = new Chart(document.getElementById('chart-status'), {
            type: 'doughnut',
            data: {
                labels: (d.statusDistribution || []).map(function (x) { return x.statusLabel; }),
                datasets: [{ data: (d.statusDistribution || []).map(function (x) { return x.count; }), backgroundColor: ['#f59e0b', '#0284c7', '#7c3aed', '#0d9488', '#16a34a', '#dc2626'] }]
            },
            options: { responsive: true, maintainAspectRatio: false }
        });

        destroyChart('topItems');
        charts.topItems = new Chart(document.getElementById('chart-top-items'), {
            type: 'horizontalBar',
            data: {
                labels: (d.topItems || []).map(function (x) { return x.itemName; }),
                datasets: [{ label: 'Qty Sold', data: (d.topItems || []).map(function (x) { return x.totalQuantity; }), backgroundColor: '#0d9488' }]
            },
            options: { responsive: true, maintainAspectRatio: false, legend: { display: false }, scales: { xAxes: [{ ticks: { beginAtZero: true, precision: 0 } }] } }
        });

        destroyChart('monthly');
        charts.monthly = new Chart(document.getElementById('chart-monthly'), {
            type: 'bar',
            data: {
                labels: (d.monthlyRevenue || []).map(function (x) { return x.yearMonthLabel; }),
                datasets: [{ label: 'Revenue (₹)', data: (d.monthlyRevenue || []).map(function (x) { return x.completedRevenue; }), backgroundColor: '#14b8a6' }]
            },
            options: { responsive: true, maintainAspectRatio: false, legend: { display: false }, scales: { yAxes: [{ ticks: { beginAtZero: true } }] } }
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

