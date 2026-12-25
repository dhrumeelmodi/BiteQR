(function ($) {
    'use strict';

    var activeFilter = 'active';
    var cachedEntries = [];
    var knownIds = null;
    var pollTimer = null;

    function formatWait(iso) {
        if (!iso) return '';
        var t = new Date(iso).getTime();
        if (!t || isNaN(t)) return '';
        var mins = Math.max(0, Math.floor((Date.now() - t) / 60000));
        return mins >= 60 ? (Math.floor(mins / 60) + 'h ' + (mins % 60) + 'm ago') : (mins <= 0 ? 'Just now' : mins + 'm ago');
    }

    function badgeFor(status) {
        var s = Number(status);
        if (s === 2) return '<span class="badge rounded-pill bg-success">Called</span>';
        if (s === 3) return '<span class="badge rounded-pill bg-primary">Seated</span>';
        if (s === 4) return '<span class="badge rounded-pill bg-secondary">Cancelled</span>';
        if (s === 5) return '<span class="badge rounded-pill bg-dark">No Show</span>';
        return '<span class="badge rounded-pill bg-warning text-dark">Waiting</span>';
    }

    function actionsFor(e) {
        var s = Number(e.status);
        var id = e.queueEntryId;
        var out = [];
        if (s === 1) {
            out.push('<button type="button" class="btn btn-sm btn-success btn-q-status flex-grow-1 flex-md-grow-0" style="min-height:40px;" data-id="' + id + '" data-next="2"><i class="fa-solid fa-bell me-1"></i>Call Guest</button>');
            out.push('<button type="button" class="btn btn-sm btn-teal btn-q-status flex-grow-1 flex-md-grow-0" style="min-height:40px;" data-id="' + id + '" data-next="3"><i class="fa-solid fa-chair me-1"></i>Seat</button>');
            out.push('<button type="button" class="btn btn-sm btn-outline-danger btn-q-status flex-grow-1 flex-md-grow-0" style="min-height:40px;" data-id="' + id + '" data-next="4">Cancel</button>');
        } else if (s === 2) {
            out.push('<button type="button" class="btn btn-sm btn-teal btn-q-status flex-grow-1 flex-md-grow-0" style="min-height:40px;" data-id="' + id + '" data-next="3"><i class="fa-solid fa-chair me-1"></i>Mark Seated</button>');
            out.push('<button type="button" class="btn btn-sm btn-outline-secondary btn-q-status flex-grow-1 flex-md-grow-0" style="min-height:40px;" data-id="' + id + '" data-next="5">No Show</button>');
            out.push('<button type="button" class="btn btn-sm btn-outline-danger btn-q-status flex-grow-1 flex-md-grow-0" style="min-height:40px;" data-id="' + id + '" data-next="4">Cancel</button>');
        }
        return out.join(' ');
    }

    function render() {
        var list = cachedEntries.filter(function (e) {
            var s = Number(e.status);
            return activeFilter === 'all' || s === 1 || s === 2;
        });

        $('#queue-empty').toggleClass('d-none', list.length > 0);
        if (!list.length) {
            $('#queue-list').empty();
            return;
        }

        var html = list.map(function (e) {
            var name = AppAjax.escapeHtml(e.customerName);
            var mob = AppAjax.escapeHtml(e.mobileNumber);
            var note = e.notes ? '<div class="small text-teal mt-1"><i class="fa-regular fa-note-sticky me-1"></i>' + AppAjax.escapeHtml(e.notes) + '</div>' : '';
            var borderCls = Number(e.status) === 2 ? 'border-success border-2' : 'border';

            return '<div class="p-3 rounded-4 bg-white ' + borderCls + ' d-flex flex-column flex-md-row align-items-md-center justify-content-between gap-3">' +
                '<div class="d-flex align-items-start gap-3 min-w-0">' +
                '<div class="px-3 py-2 rounded-3 bg-teal-subtle text-teal fw-bold font-mono-num fs-4 text-center flex-shrink-0" style="min-width:68px;">#' + e.tokenNumber + '</div>' +
                '<div class="min-w-0" style="overflow-wrap:anywhere;">' +
                '<div class="d-flex flex-wrap align-items-center gap-2 mb-1">' +
                '<strong class="text-dark">' + name + '</strong>' +
                badgeFor(e.status) +
                '<span class="badge rounded-pill bg-light text-dark border"><i class="fa-solid fa-users me-1"></i>' + e.guestCount + (e.guestCount === 1 ? ' guest' : ' guests') + '</span>' +
                '</div>' +
                '<div class="small text-muted d-flex flex-wrap align-items-center gap-2 gap-sm-3">' +
                '<a href="tel:' + mob + '" class="text-decoration-none text-teal fw-semibold"><i class="fa-solid fa-phone me-1"></i>' + mob + '</a>' +
                '<span><i class="fa-regular fa-clock me-1"></i>' + formatWait(e.joinedAt) + '</span>' +
                '</div>' + note +
                '</div></div>' +
                '<div class="d-flex flex-wrap gap-2 justify-content-md-end flex-shrink-0">' + actionsFor(e) + '</div>' +
                '</div>';
        }).join('');

        $('#queue-list').html(html);
    }

    function applyBoard(data) {
        if (!data) return;
        var sum = data.summary || {};
        $('#q-kpi-waiting').text(sum.waitingParties || 0);
        $('#q-kpi-guests').text(sum.waitingGuests || 0);
        $('#q-kpi-called').text(sum.calledParties || 0);
        $('#q-kpi-seated').text(sum.seatedToday || 0);

        var entries = data.entries || [];
        if (knownIds !== null) {
            var newest = entries.find(function (e) { return !knownIds[e.queueEntryId] && Number(e.status) === 1; });
            if (newest) {
                AppAjax.showAlert(
                    newest.customerName + ' (' + newest.guestCount + ' guests) joined queue as Token #' + newest.tokenNumber + '.',
                    'info',
                    { title: 'New Waitlist Guest' }
                );
            }
        }
        knownIds = {};
        entries.forEach(function (e) { knownIds[e.queueEntryId] = true; });

        cachedEntries = entries;
        $('#q-sync-label').text('Live • Updated just now');
        render();
    }

    function schedule() {
        if (pollTimer) window.clearTimeout(pollTimer);
        if (document.hidden) return;
        pollTimer = window.setTimeout(function () { loadBoard(true); }, 8000);
    }

    function loadBoard(silent) {
        AppAjax.postJson('/Queue/List', {}, { silent: silent })
            .done(function (res) {
                if (res && res.success && res.data) applyBoard(res.data);
            })
            .always(schedule);
    }

    $(function () {
        loadBoard(false);

        $('#btn-refresh-queue').on('click', function () { loadBoard(false); });
        document.addEventListener('visibilitychange', function () {
            if (!document.hidden) loadBoard(true);
        });

        $('.q-filter-btn').on('click', function () {
            activeFilter = String($(this).data('filter'));
            $('.q-filter-btn').removeClass('btn-teal active').addClass('btn-outline-secondary');
            $(this).removeClass('btn-outline-secondary').addClass('btn-teal active');
            render();
        });

        $(document).on('click', '.btn-q-status', function () {
            var $b = $(this).prop('disabled', true);
            AppAjax.postJson('/Queue/UpdateStatus', {
                queueEntryId: Number($b.data('id')),
                newStatus: Number($b.data('next'))
            }).done(function (res) {
                if (res && res.success && res.data) {
                    applyBoard(res.data);
                    AppAjax.showAlert(res.message || 'Queue updated.', 'success');
                } else {
                    AppAjax.showAlert((res && res.message) || 'Could not update queue.', 'danger');
                }
            }).fail(function (xhr) {
                AppAjax.showAlert((xhr.responseJSON && xhr.responseJSON.message) || 'Could not update queue.', 'danger');
            }).always(function () {
                $b.prop('disabled', false);
            });
        });

        $('#btn-copy-queue-url').on('click', function () {
            var url = String($(this).attr('data-url') || '');
            if (!url) return;
            if (navigator.clipboard && navigator.clipboard.writeText) {
                navigator.clipboard.writeText(url).then(function () {
                    AppAjax.showAlert('Entrance waitlist QR link copied!', 'success');
                });
            } else {
                AppAjax.showAlert(url, 'info', { title: 'Waitlist Link' });
            }
        });

        $('#btn-regen-queue-qr').on('click', function () {
            var $btn = $(this);
            AppAjax.confirm({
                title: 'Regenerate Entrance QR?',
                message: 'The previously printed waitlist QR code will stop working immediately. You will need to print or share the new code.',
                confirmText: 'Regenerate QR',
                cancelText: 'Cancel',
                destructive: true
            }).then(function (ok) {
                if (!ok) return;
                $btn.prop('disabled', true);
                AppAjax.postJson('/Queue/RegenerateQr', {})
                    .done(function (res) {
                        if (res && res.success && res.data) {
                            $('#door-qr-img').attr('src', res.data.doorQrDataUri);
                            $('#door-qr-url').text(res.data.doorQrUrl);
                            $('#door-qr-version').text('v' + res.data.version);
                            $('#btn-copy-queue-url').attr('data-url', res.data.doorQrUrl);
                            AppAjax.showAlert(res.message || 'Entrance waitlist QR regenerated!', 'success');
                        } else {
                            AppAjax.showAlert((res && res.message) || 'Could not regenerate QR.', 'danger');
                        }
                    })
                    .fail(function (xhr) {
                        AppAjax.showAlert((xhr.responseJSON && xhr.responseJSON.message) || 'Could not regenerate QR.', 'danger');
                    })
                    .always(function () {
                        $btn.prop('disabled', false);
                    });
            });
        });
    });
})(jQuery);

