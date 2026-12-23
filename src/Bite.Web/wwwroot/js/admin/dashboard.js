(function ($) {
    'use strict';

    var charts = {};
    var lastSeenOrderId = null;
    var lastChartSignature = '';
    var pollTimer = null;

    var MONTHS_SHORT = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

    // Match global modern UI font across every Chart.js label, legend & tooltip
    if (window.Chart && Chart.defaults && Chart.defaults.global) {
        Chart.defaults.global.defaultFontFamily = "'Plus Jakarta Sans', 'Outfit', system-ui, -apple-system, sans-serif";
        Chart.defaults.global.defaultFontColor = '#525956';
        // Avoid multi-chart animation stalls on mobile phones
        if (window.innerWidth < 768 && Chart.defaults.global.animation) {
            Chart.defaults.global.animation.duration = 0;
        }
    }

    // Center total plugin for Order Status Mix doughnut
    var doughnutCenterPlugin = {
        id: 'biteDoughnutCenter',
        afterDraw: function (chart) {
            if (!chart || chart.config.type !== 'doughnut') return;
            var meta = chart.getDatasetMeta(0);
            if (!meta || !meta.data || !meta.data.length) return;
            var total = (chart.data.datasets[0].data || []).reduce(function (a, b) { return a + (Number(b) || 0); }, 0);
            var ctx = chart.chart.ctx;
            var centerX = (chart.chartArea.left + chart.chartArea.right) / 2;
            var centerY = (chart.chartArea.top + chart.chartArea.bottom) / 2;
            ctx.save();
            ctx.textAlign = 'center';
            ctx.textBaseline = 'middle';
            ctx.fillStyle = '#1C1F1E';
            ctx.font = "700 22px 'Outfit', 'Plus Jakarta Sans', sans-serif";
            ctx.fillText(String(total), centerX, centerY - 7);
            ctx.fillStyle = '#6D7470';
            ctx.font = "600 11px 'Plus Jakarta Sans', sans-serif";
            ctx.fillText(total === 1 ? 'Order' : 'Orders', centerX, centerY + 13);
            ctx.restore();
        }
    };

    var BASE_TOOLTIP = {
        backgroundColor: 'rgba(20, 32, 30, 0.94)',
        titleFontFamily: "'Outfit', 'Plus Jakarta Sans', sans-serif",
        bodyFontFamily: "'Plus Jakarta Sans', sans-serif",
        titleFontColor: '#F2F4F3',
        bodyFontColor: '#E7F3F0',
        titleFontSize: 12,
        bodyFontSize: 13,
        xPadding: 13,
        yPadding: 10,
        cornerRadius: 12,
        displayColors: false
    };

    function isCompactViewport() {
        return window.innerWidth < 576;
    }

    function axisTickFont(size) {
        return {
            fontColor: '#525956',
            fontSize: size || (isCompactViewport() ? 10.5 : 11.5),
            padding: 6
        };
    }

    function formatShortCurrency(val) {
        var n = Number(val) || 0;
        if (n >= 100000) return '₹' + (n / 100000).toFixed(1) + 'L';
        if (n >= 1000) return '₹' + (n / 1000).toFixed(n % 1000 === 0 ? 0 : 1) + 'k';
        return '₹' + n.toFixed(0);
    }

    function formatNiceDate(dateStr) {
        var parts = String(dateStr).slice(0, 10).split('-');
        if (parts.length !== 3) return dateStr;
        var mIdx = parseInt(parts[1], 10) - 1;
        return parseInt(parts[2], 10) + ' ' + (MONTHS_SHORT[mIdx] || '');
    }

    function formatNiceMonth(ymStr) {
        var parts = String(ymStr).slice(0, 7).split('-');
        if (parts.length !== 2) return ymStr;
        var mIdx = parseInt(parts[1], 10) - 1;
        return MONTHS_SHORT[mIdx] || ymStr;
    }

    function getIstTodayParts() {
        var now = new Date();
        var ist = new Date(now.getTime() + (330 + now.getTimezoneOffset()) * 60000);
        return { year: ist.getFullYear(), month: ist.getMonth(), day: ist.getDate() };
    }

    function makeGradient(canvasId, rgbaTop, rgbaBottom) {
        var el = document.getElementById(canvasId);
        if (!el || !el.getContext) return rgbaTop;
        var ctx = el.getContext('2d');
        var grad = ctx.createLinearGradient(0, 0, 0, el.clientHeight || 220);
        grad.addColorStop(0, rgbaTop);
        grad.addColorStop(1, rgbaBottom);
        return grad;
    }

    function pointRadiiForValues(values, nonZeroRadius) {
        return (values || []).map(function (v) { return Number(v) > 0 ? nonZeroRadius : 0; });
    }

    function truncateLabel(text, maxLen) {
        var s = String(text || '');
        return s.length > maxLen ? s.slice(0, maxLen - 1) + '…' : s;
    }

    function buildChartPayload(d) {
        // 1. Hourly Orders (24h IST)
        var hourlyLabels = [];
        var hourlyCounts = [];
        var hMap = {};
        (d.hourlyOrders || []).forEach(function (x) { hMap[Number(x.hourOfDay)] = Number(x.orderCount) || 0; });
        for (var h = 0; h < 24; h++) {
            hourlyLabels.push(String(h).padStart(2, '0') + ':00');
            hourlyCounts.push(hMap[h] || 0);
        }

        // 2. Daily Revenue Trend (always pad full 7 IST days so there's never 1 lonely dot!)
        var dailyMap = {};
        (d.dailyRevenue || []).forEach(function (x) {
            dailyMap[String(x.orderDate).slice(0, 10)] = Number(x.completedRevenue) || 0;
        });
        var todayIst = getIstTodayParts();
        var dailyLabels = [];
        var dailyData = [];
        for (var i = 6; i >= 0; i--) {
            var dt = new Date(Date.UTC(todayIst.year, todayIst.month, todayIst.day - i));
            var key = dt.getUTCFullYear() + '-' + String(dt.getUTCMonth() + 1).padStart(2, '0') + '-' + String(dt.getUTCDate()).padStart(2, '0');
            dailyLabels.push(formatNiceDate(key));
            dailyData.push(dailyMap[key] || 0);
        }

        // 3. Order Status Mix
        var statusDist = d.statusDistribution || [];

        // 4. Top-Selling Dishes (shorten labels nicely on mobile, preserve full name for tooltips)
        var topItems = d.topItems || [];
        var maxNameLen = isCompactViewport() ? 16 : 22;

        // 5. Monthly Revenue (always pad full 6 IST months so there's never 1 lonely dot!)
        var monthMap = {};
        (d.monthlyRevenue || []).forEach(function (x) {
            monthMap[String(x.yearMonthLabel).slice(0, 7)] = Number(x.completedRevenue) || 0;
        });
        var monthlyLabels = [];
        var monthlyData = [];
        for (var m = 5; m >= 0; m--) {
            var mdt = new Date(Date.UTC(todayIst.year, todayIst.month - m, 1));
            var mkey = mdt.getUTCFullYear() + '-' + String(mdt.getUTCMonth() + 1).padStart(2, '0');
            monthlyLabels.push(formatNiceMonth(mkey));
            monthlyData.push(monthMap[mkey] || 0);
        }

        return {
            hourlyLabels: hourlyLabels,
            hourlyCounts: hourlyCounts,
            hourlyMax: Math.max.apply(null, hourlyCounts.concat([2])) + 1,
            dailyLabels: dailyLabels,
            dailyData: dailyData,
            dailyMax: Math.ceil(Math.max.apply(null, dailyData.concat([500])) * 1.25 / 100) * 100,
            statusLabels: statusDist.map(function (x) { return x.statusLabel; }),
            statusData: statusDist.map(function (x) { return Number(x.count) || 0; }),
            topLabels: topItems.map(function (x) { return truncateLabel(x.itemName, maxNameLen); }),
            topFullLabels: topItems.map(function (x) { return x.itemName; }),
            topData: topItems.map(function (x) { return Number(x.totalQuantity) || 0; }),
            topColors: topItems.map(function (_, idx) { return idx === 0 ? '#E8A33D' : '#0B6E66'; }),
            monthlyLabels: monthlyLabels,
            monthlyData: monthlyData,
            monthlyMax: Math.ceil(Math.max.apply(null, monthlyData.concat([500])) * 1.25 / 100) * 100
        };
    }

    function updateChartsSmoothly(d) {
        var p = buildChartPayload(d);
        var sig = JSON.stringify(p);
        if (sig === lastChartSignature) return;
        lastChartSignature = sig;

        var compact = isCompactViewport();
        var gridColor = 'rgba(200, 194, 182, 0.55)';

        // 1. Hourly Orders (Monotone Smooth Curvy Area)
        var hourlyRadii = pointRadiiForValues(p.hourlyCounts, 4.5);
        if (charts.hourly) {
            charts.hourly.data.labels = p.hourlyLabels;
            charts.hourly.data.datasets[0].data = p.hourlyCounts;
            charts.hourly.data.datasets[0].pointRadius = hourlyRadii;
            charts.hourly.options.scales.yAxes[0].ticks.suggestedMax = p.hourlyMax;
            charts.hourly.update(0);
        } else {
            charts.hourly = new Chart(document.getElementById('chart-hourly'), {
                type: 'line',
                data: {
                    labels: p.hourlyLabels,
                    datasets: [{
                        label: 'Orders',
                        data: p.hourlyCounts,
                        borderColor: '#0B6E66',
                        borderWidth: 2.6,
                        borderCapStyle: 'round',
                        borderJoinStyle: 'round',
                        cubicInterpolationMode: 'monotone',
                        backgroundColor: makeGradient('chart-hourly', 'rgba(11, 110, 102, 0.24)', 'rgba(11, 110, 102, 0.01)'),
                        pointBackgroundColor: '#FFFFFF',
                        pointBorderColor: '#0B6E66',
                        pointBorderWidth: 2.5,
                        pointRadius: hourlyRadii,
                        pointHoverRadius: 6,
                        pointHoverBackgroundColor: '#0B6E66',
                        pointHoverBorderColor: '#FFFFFF',
                        pointHoverBorderWidth: 2,
                        fill: true
                    }]
                },
                options: {
                    responsive: true,
                    maintainAspectRatio: false,
                    layout: { padding: { top: 10, right: 12, bottom: 2, left: 0 } },
                    legend: { display: false },
                    tooltips: $.extend({}, BASE_TOOLTIP, {
                        mode: 'index',
                        intersect: false,
                        callbacks: {
                            label: function (item) { return item.yLabel + (item.yLabel === 1 ? ' order' : ' orders'); }
                        }
                    }),
                    scales: {
                        yAxes: [{
                            ticks: $.extend({
                                beginAtZero: true,
                                suggestedMax: p.hourlyMax,
                                precision: 0,
                                maxTicksLimit: 5
                            }, axisTickFont()),
                            gridLines: { color: gridColor, borderDash: [4, 4], zeroLineColor: gridColor, drawBorder: false }
                        }],
                        xAxes: [{
                            ticks: $.extend({
                                maxTicksLimit: compact ? 6 : 8,
                                maxRotation: 0,
                                autoSkipPadding: 10
                            }, axisTickFont()),
                            gridLines: { display: false, drawBorder: false }
                        }]
                    }
                }
            });
        }

        // 2. Daily Revenue Trend (Full 7-Day Smooth Wave)
        var dailyRadii = pointRadiiForValues(p.dailyData, 4.5);
        if (charts.daily) {
            charts.daily.data.labels = p.dailyLabels;
            charts.daily.data.datasets[0].data = p.dailyData;
            charts.daily.data.datasets[0].pointRadius = dailyRadii;
            charts.daily.options.scales.yAxes[0].ticks.suggestedMax = p.dailyMax;
            charts.daily.update(0);
        } else {
            charts.daily = new Chart(document.getElementById('chart-daily-rev'), {
                type: 'line',
                data: {
                    labels: p.dailyLabels,
                    datasets: [{
                        label: 'Completed Revenue',
                        data: p.dailyData,
                        borderColor: '#0B6E66',
                        borderWidth: 2.6,
                        borderCapStyle: 'round',
                        borderJoinStyle: 'round',
                        cubicInterpolationMode: 'monotone',
                        backgroundColor: makeGradient('chart-daily-rev', 'rgba(11, 110, 102, 0.24)', 'rgba(11, 110, 102, 0.01)'),
                        pointBackgroundColor: '#FFFFFF',
                        pointBorderColor: '#0B6E66',
                        pointBorderWidth: 2.5,
                        pointRadius: dailyRadii,
                        pointHoverRadius: 6,
                        pointHoverBackgroundColor: '#0B6E66',
                        pointHoverBorderColor: '#FFFFFF',
                        pointHoverBorderWidth: 2,
                        fill: true
                    }]
                },
                options: {
                    responsive: true,
                    maintainAspectRatio: false,
                    layout: { padding: { top: 10, right: 14, bottom: 2, left: 0 } },
                    legend: { display: false },
                    tooltips: $.extend({}, BASE_TOOLTIP, {
                        mode: 'index',
                        intersect: false,
                        callbacks: {
                            label: function (item) { return AppAjax.formatCurrency(item.yLabel); }
                        }
                    }),
                    scales: {
                        yAxes: [{
                            ticks: $.extend({
                                beginAtZero: true,
                                suggestedMax: p.dailyMax,
                                maxTicksLimit: 5,
                                callback: function (v) { return formatShortCurrency(v); }
                            }, axisTickFont()),
                            gridLines: { color: gridColor, borderDash: [4, 4], zeroLineColor: gridColor, drawBorder: false }
                        }],
                        xAxes: [{
                            ticks: $.extend({
                                maxRotation: 0,
                                autoSkipPadding: compact ? 8 : 6
                            }, axisTickFont()),
                            gridLines: { display: false, drawBorder: false }
                        }]
                    }
                }
            });
        }

        // 3. Order Status Mix (Clean Doughnut with Center Total)
        if (charts.status) {
            charts.status.data.labels = p.statusLabels;
            charts.status.data.datasets[0].data = p.statusData;
            charts.status.update(0);
        } else {
            charts.status = new Chart(document.getElementById('chart-status'), {
                type: 'doughnut',
                plugins: [doughnutCenterPlugin],
                data: {
                    labels: p.statusLabels,
                    datasets: [{
                        data: p.statusData,
                        backgroundColor: ['#2F6FB0', '#0B6E66', '#E8A33D', '#2F7D4F', '#8D9995', '#B93A2A'],
                        borderColor: 'rgba(255, 255, 255, 0.94)',
                        borderWidth: 3
                    }]
                },
                options: {
                    responsive: true,
                    maintainAspectRatio: false,
                    layout: { padding: { top: 8, right: 8, bottom: 4, left: 8 } },
                    cutoutPercentage: 68,
                    legend: {
                        position: 'bottom',
                        labels: { boxWidth: 10, padding: 14, fontColor: '#525956', fontSize: 12, usePointStyle: true }
                    },
                    tooltips: $.extend({}, BASE_TOOLTIP, { displayColors: true })
                }
            });
        }

        // 4. Top-Selling Dishes (Clean Proportional Horizontal Bars)
        if (charts.topItems) {
            charts.topItems.data.labels = p.topLabels;
            charts.topItems.data.datasets[0].data = p.topData;
            charts.topItems.data.datasets[0].backgroundColor = p.topColors;
            charts.topItems._fullLabels = p.topFullLabels;
            charts.topItems.update(0);
        } else {
            charts.topItems = new Chart(document.getElementById('chart-top-items'), {
                type: 'horizontalBar',
                data: {
                    labels: p.topLabels,
                    datasets: [{
                        label: 'Qty Sold',
                        data: p.topData,
                        backgroundColor: p.topColors,
                        barThickness: compact ? 18 : 22,
                        maxBarThickness: 24
                    }]
                },
                options: {
                    responsive: true,
                    maintainAspectRatio: false,
                    layout: { padding: { top: 8, right: 16, bottom: 2, left: 0 } },
                    legend: { display: false },
                    tooltips: $.extend({}, BASE_TOOLTIP, {
                        callbacks: {
                            title: function (items, data) {
                                var idx = items[0] ? items[0].index : 0;
                                return (charts.topItems && charts.topItems._fullLabels && charts.topItems._fullLabels[idx]) || data.labels[idx];
                            },
                            label: function (item) { return item.xLabel + ' sold'; }
                        }
                    }),
                    scales: {
                        xAxes: [{
                            ticks: $.extend({
                                beginAtZero: true,
                                precision: 0,
                                maxTicksLimit: 5,
                                suggestedMax: Math.max.apply(null, p.topData.concat([2])) + 1
                            }, axisTickFont()),
                            gridLines: { color: gridColor, borderDash: [4, 4], zeroLineColor: gridColor, drawBorder: false }
                        }],
                        yAxes: [{
                            ticks: { fontColor: '#1C1F1E', fontSize: compact ? 11.5 : 12, padding: 8 },
                            gridLines: { display: false, drawBorder: false }
                        }]
                    }
                }
            });
            charts.topItems._fullLabels = p.topFullLabels;
        }

        // 5. Monthly Revenue (Full 6-Month Smooth Saffron Wave)
        var monthlyRadii = pointRadiiForValues(p.monthlyData, 4.5);
        if (charts.monthly) {
            charts.monthly.data.labels = p.monthlyLabels;
            charts.monthly.data.datasets[0].data = p.monthlyData;
            charts.monthly.data.datasets[0].pointRadius = monthlyRadii;
            charts.monthly.options.scales.yAxes[0].ticks.suggestedMax = p.monthlyMax;
            charts.monthly.update(0);
        } else {
            charts.monthly = new Chart(document.getElementById('chart-monthly'), {
                type: 'line',
                data: {
                    labels: p.monthlyLabels,
                    datasets: [{
                        label: 'Revenue',
                        data: p.monthlyData,
                        borderColor: '#E8A33D',
                        borderWidth: 2.6,
                        borderCapStyle: 'round',
                        borderJoinStyle: 'round',
                        cubicInterpolationMode: 'monotone',
                        backgroundColor: makeGradient('chart-monthly', 'rgba(232, 163, 61, 0.28)', 'rgba(232, 163, 61, 0.02)'),
                        pointBackgroundColor: '#FFFFFF',
                        pointBorderColor: '#E8A33D',
                        pointBorderWidth: 2.5,
                        pointRadius: monthlyRadii,
                        pointHoverRadius: 6,
                        pointHoverBackgroundColor: '#E8A33D',
                        pointHoverBorderColor: '#FFFFFF',
                        pointHoverBorderWidth: 2,
                        fill: true
                    }]
                },
                options: {
                    responsive: true,
                    maintainAspectRatio: false,
                    layout: { padding: { top: 10, right: 14, bottom: 2, left: 0 } },
                    legend: { display: false },
                    tooltips: $.extend({}, BASE_TOOLTIP, {
                        mode: 'index',
                        intersect: false,
                        callbacks: {
                            label: function (item) { return AppAjax.formatCurrency(item.yLabel); }
                        }
                    }),
                    scales: {
                        yAxes: [{
                            ticks: $.extend({
                                beginAtZero: true,
                                suggestedMax: p.monthlyMax,
                                maxTicksLimit: 5,
                                callback: function (v) { return formatShortCurrency(v); }
                            }, axisTickFont()),
                            gridLines: { color: gridColor, borderDash: [4, 4], zeroLineColor: gridColor, drawBorder: false }
                        }],
                        xAxes: [{
                            ticks: $.extend({ maxRotation: 0 }, axisTickFont()),
                            gridLines: { display: false, drawBorder: false }
                        }]
                    }
                }
            });
        }
    }

    function updateTimestamp() {
        try {
            var nowText = new Date().toLocaleTimeString('en-IN', {
                timeZone: 'Asia/Kolkata',
                hour: '2-digit',
                minute: '2-digit',
                hour12: true
            }) + ' IST';
            $('#dashboard-last-updated').text('Updated ' + nowText);
        } catch (_) {
            $('#dashboard-last-updated').text('Updated just now');
        }
    }

    function scheduleNextPoll() {
        if (pollTimer) window.clearTimeout(pollTimer);
        if (document.hidden) return;
        var minPoll = isCompactViewport() ? 20 : 15;
        var pollSec = Math.max(minPoll, Number($('#dashboard-config').data('poll-seconds')) || 15);
        pollTimer = window.setTimeout(function () { loadSummary(true); }, pollSec * 1000);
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
                updateTimestamp();

                if (lastSeenOrderId !== null && d.latestOrderId > lastSeenOrderId) {
                    AppAjax.showAlert('New incoming order received! Open Live Orders to manage.', 'info');
                }
                lastSeenOrderId = d.latestOrderId;
                updateChartsSmoothly(d);
            })
            .always(scheduleNextPoll);
    }

    $(function () {
        loadSummary(false);

        $('#btn-refresh-dashboard').on('click', function () {
            var $icon = $(this).find('i').addClass('fa-spin');
            loadSummary(false);
            window.setTimeout(function () { $icon.removeClass('fa-spin'); }, 650);
        });

        document.addEventListener('visibilitychange', function () {
            if (!document.hidden) loadSummary(true);
        });
    });
})(jQuery);
