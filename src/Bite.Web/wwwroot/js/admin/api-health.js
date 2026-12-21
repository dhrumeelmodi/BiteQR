(function ($) {
    'use strict';

    var endpoints = [];
    var resultsByKey = {};
    var isRunningAll = false;
    var modalInstance = null;

    function keyOf(item) {
        return (item.httpMethod || 'POST').toUpperCase() + '|' + (item.path || '');
    }

    function escapeHtml(val) {
        return window.AppAjax.escapeHtml(val);
    }

    function updateSummary() {
        var total = endpoints.length;
        var healthy = 0;
        var unhealthy = 0;
        var pending = 0;
        var latencySum = 0;
        var latencyCount = 0;

        for (var i = 0; i < endpoints.length; i++) {
            var r = resultsByKey[keyOf(endpoints[i])];
            if (!r || r.status === 'Pending' || r.status === 'Checking') {
                pending++;
            } else if (r.isHealthy) {
                healthy++;
                if (typeof r.latencyMs === 'number') {
                    latencySum += r.latencyMs;
                    latencyCount++;
                }
            } else {
                unhealthy++;
            }
        }

        $('#ah-kpi-total').text(total);
        $('#ah-kpi-healthy').text(healthy);
        $('#ah-kpi-unhealthy').text(unhealthy);
        $('#ah-kpi-pending').text(pending);
        $('#ah-kpi-latency').text(latencyCount > 0 ? Math.round(latencySum / latencyCount) + ' ms' : '—');
    }

    function renderStatusBadge(r) {
        if (!r || r.status === 'Pending') {
            return '<span class="ah-badge ah-badge-pending"><i class="fa-regular fa-clock" aria-hidden="true"></i>Pending</span>';
        }
        if (r.status === 'Checking') {
            return '<span class="ah-badge ah-badge-checking"><span class="spinner-border spinner-border-sm" role="status" aria-hidden="true"></span>Checking</span>';
        }
        if (r.status === 'Restricted') {
            return '<span class="ah-badge ah-badge-restricted"><i class="fa-solid fa-lock" aria-hidden="true"></i>Restricted</span>';
        }
        if (r.isHealthy) {
            return '<span class="ah-badge ah-badge-healthy"><i class="fa-solid fa-circle-check" aria-hidden="true"></i>Healthy</span>';
        }
        return '<span class="ah-badge ah-badge-unhealthy"><i class="fa-solid fa-circle-xmark" aria-hidden="true"></i>Unhealthy</span>';
    }

    function renderAuthBadge(policy) {
        var p = policy || 'Service HMAC';
        if (p.indexOf('SuperAdmin') >= 0) {
            return '<span class="ah-auth-pill ah-auth-super">' + escapeHtml(p) + '</span>';
        }
        if (p.indexOf('Admin') >= 0) {
            return '<span class="ah-auth-pill ah-auth-admin">' + escapeHtml(p) + '</span>';
        }
        if (p.indexOf('Anonymous') >= 0) {
            return '<span class="ah-auth-pill ah-auth-anon">' + escapeHtml(p) + '</span>';
        }
        return '<span class="ah-auth-pill ah-auth-hmac">' + escapeHtml(p) + '</span>';
    }

    function populateModuleFilter() {
        var $sel = $('#ah-filter-module');
        var current = $sel.val() || '';
        var modules = [];
        var seen = {};

        for (var i = 0; i < endpoints.length; i++) {
            var m = endpoints[i].module || 'Other';
            if (!seen[m]) {
                seen[m] = true;
                modules.push(m);
            }
        }
        modules.sort();

        var html = '<option value="">All Modules (' + modules.length + ')</option>';
        for (var j = 0; j < modules.length; j++) {
            html += '<option value="' + escapeHtml(modules[j]) + '">' + escapeHtml(modules[j]) + '</option>';
        }
        $sel.html(html);
        if (current && seen[current]) $sel.val(current);
    }

    function getFilteredEndpoints() {
        var term = ($('#ah-search').val() || '').trim().toLowerCase();
        var mod = ($('#ah-filter-module').val() || '').trim();
        return endpoints.filter(function (item) {
            if (mod && item.module !== mod) return false;
            if (!term) return true;
            return (item.path || '').toLowerCase().indexOf(term) >= 0
                || (item.module || '').toLowerCase().indexOf(term) >= 0
                || (item.actionName || '').toLowerCase().indexOf(term) >= 0
                || (item.description || '').toLowerCase().indexOf(term) >= 0
                || (item.authPolicy || '').toLowerCase().indexOf(term) >= 0;
        });
    }

    function renderTable() {
        var list = getFilteredEndpoints();
        var $tbody = $('#ah-table-body');

        if (!endpoints.length) {
            $tbody.html('<tr><td colspan="7" class="text-center text-muted py-4">No API endpoints loaded. Click <strong>Reload</strong> to fetch.</td></tr>');
            updateSummary();
            return;
        }

        if (!list.length) {
            $tbody.html('<tr><td colspan="7" class="text-center text-muted py-4">No matching APIs found.</td></tr>');
            updateSummary();
            return;
        }

        var rows = [];
        for (var i = 0; i < list.length; i++) {
            var item = list[i];
            var k = keyOf(item);
            var r = resultsByKey[k];
            var methodClass = item.httpMethod === 'GET' ? 'ah-method-get' : 'ah-method-post';
            var modeLabel = item.isSafeProbe ? 'Live Probe' : 'Route + DB';
            var modeTitle = item.isSafeProbe
                ? 'Executes a real safe read-only call to verify end-to-end health'
                : 'Mutating/credential endpoint — verified via live route registration and DB ping (no data changed)';
            var latencyHtml = r && typeof r.latencyMs === 'number' && r.status !== 'Checking'
                ? '<span class="fw-semibold tabular-nums">' + r.latencyMs + ' ms</span>'
                : '<span class="text-muted">—</span>';
            var messageHtml = r && r.message && r.status !== 'Checking'
                ? '<div class="ah-msg text-truncate" title="' + escapeHtml(r.message) + '">' + escapeHtml(r.message) + '</div>'
                : '<div class="ah-msg text-muted text-truncate" title="' + escapeHtml(item.description || '') + '">' + escapeHtml(item.description || '') + '</div>';
            var checking = r && r.status === 'Checking';

            rows.push(
                '<tr data-key="' + escapeHtml(k) + '">' +
                    '<td class="ah-cell-module"><span class="fw-semibold text-dark small">' + escapeHtml(item.module) + '</span></td>' +
                    '<td class="ah-cell-endpoint">' +
                        '<div class="d-flex align-items-center gap-2 flex-wrap">' +
                            '<span class="ah-method ' + methodClass + '">' + escapeHtml(item.httpMethod) + '</span>' +
                            '<code class="ah-path">' + escapeHtml(item.path) + '</code>' +
                        '</div>' +
                        messageHtml +
                    '</td>' +
                    '<td class="ah-cell-auth">' + renderAuthBadge(item.authPolicy) + '</td>' +
                    '<td class="ah-cell-mode"><span class="small text-muted" title="' + escapeHtml(modeTitle) + '">' + escapeHtml(modeLabel) + '</span></td>' +
                    '<td class="ah-cell-status">' + renderStatusBadge(r) + '</td>' +
                    '<td class="text-end ah-cell-latency">' + latencyHtml + '</td>' +
                    '<td class="text-end ah-cell-action">' +
                        '<button type="button" class="btn btn-sm btn-outline-teal ah-btn-check-one" data-path="' + escapeHtml(item.path) + '" data-method="' + escapeHtml(item.httpMethod) + '"' + (checking ? ' disabled' : '') + '>' +
                            '<i class="fa-solid ' + (checking ? 'fa-spinner fa-spin' : 'fa-stethoscope') + ' me-1" aria-hidden="true"></i>Check Health' +
                        '</button>' +
                    '</td>' +
                '</tr>'
            );
        }

        $tbody.html(rows.join(''));
        updateSummary();
    }

    function checkSingle(path, method) {
        var k = method.toUpperCase() + '|' + path;
        resultsByKey[k] = { status: 'Checking', isHealthy: false };
        renderTable();

        return window.AppAjax.postJson('/ApiHealth/Check', {
            path: path,
            httpMethod: method
        }, { silent: true }).done(function (res) {
            if (res && res.success && res.data) {
                resultsByKey[k] = res.data;
            } else {
                resultsByKey[k] = {
                    status: 'Unhealthy',
                    isHealthy: false,
                    message: (res && res.message) || 'Health check failed.',
                    latencyMs: 0
                };
            }
        }).fail(function (xhr) {
            var msg = 'Unable to reach server.';
            if (xhr && xhr.responseJSON && xhr.responseJSON.message) {
                msg = xhr.responseJSON.message;
            } else if (xhr && xhr.status) {
                msg = 'HTTP ' + xhr.status + ' error.';
            }
            resultsByKey[k] = {
                status: 'Unhealthy',
                isHealthy: false,
                message: msg,
                latencyMs: 0
            };
        }).always(function () {
            renderTable();
        });
    }

    function checkAll() {
        if (isRunningAll || !endpoints.length) return;
        var targets = getFilteredEndpoints().slice();
        if (!targets.length) return;

        isRunningAll = true;
        var $btn = $('#ah-btn-check-all');
        $btn.prop('disabled', true).html('<span class="spinner-border spinner-border-sm me-1" aria-hidden="true"></span>Checking...');
        $('#ah-last-checked').text('Running checks across ' + targets.length + ' endpoints...');

        var index = 0;
        var concurrency = 3;

        function nextBatch() {
            if (index >= targets.length) {
                return $.Deferred().resolve().promise();
            }
            var item = targets[index++];
            return checkSingle(item.path, item.httpMethod).then(nextBatch, nextBatch);
        }

        var workers = [];
        for (var w = 0; w < Math.min(concurrency, targets.length); w++) {
            workers.push(nextBatch());
        }

        $.when.apply($, workers).always(function () {
            isRunningAll = false;
            $btn.prop('disabled', false).html('<i class="fa-solid fa-bolt me-1" aria-hidden="true"></i>Check All APIs');
            var now = new Date().toLocaleTimeString();
            $('#ah-last-checked').text('Last checked at ' + now);
        });
    }

    function loadCatalog(force) {
        if (endpoints.length && !force) {
            renderTable();
            return;
        }

        $('#ah-table-body').html('<tr><td colspan="7" class="text-center py-4 text-muted"><span class="spinner-border spinner-border-sm text-teal me-2" aria-hidden="true"></span>Discovering application APIs...</td></tr>');
        $('#ah-last-checked').text('Loading API catalog...');

        window.AppAjax.postJson('/ApiHealth/Catalog', {}, { silent: true }).done(function (res) {
            if (res && res.success && Array.isArray(res.data)) {
                endpoints = res.data;
                if (force) resultsByKey = {};
                populateModuleFilter();
                renderTable();
                $('#ah-last-checked').text(endpoints.length + ' API endpoints ready to check.');
            } else {
                var msg = (res && res.message) || 'Failed to load API catalog.';
                $('#ah-table-body').html('<tr><td colspan="7" class="text-center text-danger py-4">' + escapeHtml(msg) + '</td></tr>');
                $('#ah-last-checked').text('Catalog load failed.');
            }
        }).fail(function (xhr) {
            var msg = (xhr && xhr.responseJSON && xhr.responseJSON.message) || 'Unable to reach API catalog endpoint.';
            $('#ah-table-body').html('<tr><td colspan="7" class="text-center text-danger py-4"><i class="fa-solid fa-triangle-exclamation me-1" aria-hidden="true"></i>' + escapeHtml(msg) + '</td></tr>');
            $('#ah-last-checked').text('API unreachable.');
        });
    }

    $(function () {
        var modalEl = document.getElementById('apiHealthModal');
        if (!modalEl) return;

        modalInstance = bootstrap.Modal.getOrCreateInstance(modalEl);

        $('#btn-open-api-health').on('click', function () {
            modalInstance.show();
            loadCatalog(false);
        });

        $('#ah-btn-check-all').on('click', checkAll);

        $('#ah-btn-reload').on('click', function () {
            if (isRunningAll) return;
            loadCatalog(true);
        });

        $('#ah-search').on('input', renderTable);
        $('#ah-filter-module').on('change', renderTable);

        $('#ah-table-body').on('click', '.ah-btn-check-one', function () {
            var $b = $(this);
            checkSingle($b.attr('data-path'), $b.attr('data-method'));
        });
    });
})(jQuery);

