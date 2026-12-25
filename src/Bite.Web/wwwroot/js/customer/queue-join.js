(function ($) {
    'use strict';

    function setGuests(val) {
        var n = Math.max(1, Math.min(30, Number(val) || 1));
        $('#q-guests').val(n);
        $('.btn-guest-quick').each(function () {
            var q = Number($(this).data('guests'));
            $(this).toggleClass('btn-teal', q === n).toggleClass('btn-outline-secondary', q !== n);
        });
    }

    $(function () {
        $('#btn-guests-minus').on('click', function () { setGuests(Number($('#q-guests').val()) - 1); });
        $('#btn-guests-plus').on('click', function () { setGuests(Number($('#q-guests').val()) + 1); });
        $('.btn-guest-quick').on('click', function () { setGuests(Number($(this).data('guests'))); });

        $('#q-mobile').on('input', function () {
            this.value = this.value.replace(/\D/g, '').slice(0, 10);
        });

        $('#queue-join-form').on('submit', function (e) {
            e.preventDefault();
            var $name = $('#q-name');
            var $mobile = $('#q-mobile');
            var name = ($name.val() || '').trim();
            var mobile = ($mobile.val() || '').replace(/\D/g, '');
            var guests = Number($('#q-guests').val()) || 2;
            var notes = ($('#q-notes').val() || '').trim();

            var validName = /^[A-Za-z][A-Za-z\s\.\-']{1,99}$/.test(name);
            var validMobile = /^[6-9]\d{9}$/.test(mobile);

            $name.toggleClass('is-invalid', !validName);
            $mobile.toggleClass('is-invalid', !validMobile);
            if (!validName || !validMobile) return;

            var $btn = $('#btn-join-queue').prop('disabled', true);
            AppAjax.postJson('/Queue/SubmitJoin', {
                customerName: name,
                mobileNumber: mobile,
                guestCount: guests,
                notes: notes || null
            }).done(function (res) {
                if (res && res.success && res.data && res.data.queueCode) {
                    window.location.href = '/Queue/Status/' + encodeURIComponent(res.data.queueCode);
                } else {
                    AppAjax.showAlert((res && res.message) || 'Could not join the waitlist. Please try again.', 'danger');
                    $btn.prop('disabled', false);
                }
            }).fail(function (xhr) {
                AppAjax.showAlert((xhr.responseJSON && xhr.responseJSON.message) || 'Could not join the waitlist. Please try again.', 'danger');
                $btn.prop('disabled', false);
            });
        });
    });
})(jQuery);

