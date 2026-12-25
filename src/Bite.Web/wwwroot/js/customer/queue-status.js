(function ($) {
    'use strict';

    var pollTimer = null;
    var lastStatus = Number($('#queue-status-root').data('status')) || 1;
    var queueCode = String($('#queue-status-root').data('code') || '');

    function applyStatus(entry) {
        if (!entry) return;
        var st = Number(entry.status);
        $('#qs-parties-ahead').text(entry.partiesAhead || 0);
        $('#qs-guests-ahead').text(entry.guestsAhead || 0);

        var $pill = $('#qs-status-pill');
        $pill.removeClass('bg-success bg-primary bg-warning bg-secondary text-dark');
        if (st === 2) {
            $pill.addClass('bg-success').text('Table Ready — Please Come In');
            $('#qs-called-banner').removeClass('d-none');
            if (lastStatus !== 2) {
                AppAjax.showAlert('Your table is ready! Please walk up to the host desk.', 'success', { title: 'Table Ready!' });
                if (navigator.vibrate) {
                    try { navigator.vibrate([250, 120, 250]); } catch (_) { }
                }
            }
        } else if (st === 3) {
            $pill.addClass('bg-primary').text('Seated — Enjoy your meal!');
            $('#qs-called-banner').addClass('d-none');
            $('#qs-auto-hint').text('Your party has been seated. Have a great time!');
        } else if (st === 1) {
            $pill.addClass('bg-warning text-dark').text('Waiting');
            $('#qs-called-banner').addClass('d-none');
        } else {
            $pill.addClass('bg-secondary').text(st === 5 ? 'No Show' : 'Cancelled');
            $('#qs-called-banner').addClass('d-none');
            $('#qs-auto-hint').text('This ticket is closed.');
        }

        lastStatus = st;
    }

    function schedule() {
        if (pollTimer) window.clearTimeout(pollTimer);
        if (document.hidden || lastStatus >= 3) return;
        pollTimer = window.setTimeout(function () { refresh(true); }, 8000);
    }

    function refresh(silent) {
        if (!queueCode) return;
        AppAjax.postJson('/Queue/CheckStatus', { queueCode: queueCode }, { silent: silent })
            .done(function (res) {
                if (res && res.success && res.data) applyStatus(res.data);
            })
            .always(schedule);
    }

    $(function () {
        $('#btn-refresh-ticket').on('click', function () { refresh(false); });
        document.addEventListener('visibilitychange', function () {
            if (!document.hidden && lastStatus < 3) refresh(true);
        });
        schedule();
    });
})(jQuery);

