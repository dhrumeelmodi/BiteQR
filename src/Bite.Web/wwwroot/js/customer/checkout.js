(function ($) {
    'use strict';

    $(function () {
        $('#checkout-form').on('submit', function (e) {
            e.preventDefault();
            var $btn = $('#btn-place-order');
            if ($btn.prop('disabled')) return;

            var name = ($('#customerName').val() || '').trim();
            var mobile = ($('#mobileNumber').val() || '').replace(/\D/g, '');
            var email = ($('#email').val() || '').trim();
            var notes = ($('#specialInstructions').val() || '').trim();

            var errors = [];
            if (name.length < 2) { $('#customerName').addClass('is-invalid'); errors.push('Please enter your full name.'); } else { $('#customerName').removeClass('is-invalid'); }
            if (mobile.length < 10 || mobile.length > 15) { $('#mobileNumber').addClass('is-invalid'); errors.push('Please enter a valid 10 to 15 digit mobile number.'); } else { $('#mobileNumber').removeClass('is-invalid'); }
            if (email && !/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(email)) { $('#email').addClass('is-invalid'); errors.push('Please enter a valid email address.'); } else { $('#email').removeClass('is-invalid'); }
            if (errors.length > 0) {
                AppAjax.showAlert(errors[0], 'warning', { title: 'Check Your Details' });
                return;
            }

            $btn.prop('disabled', true);
            AppAjax.postJson('/Customer/PlaceOrder', {
                customerName: name,
                mobileNumber: mobile,
                email: email || null,
                specialInstructions: notes || null
            }).done(function (res) {
                if (res && res.success && res.data && res.data.orderNumber) {
                    window.location.href = '/Customer/OrderConfirmation/' + encodeURIComponent(res.data.orderNumber);
                } else {
                    $btn.prop('disabled', false);
                    AppAjax.showAlert((res && res.message) || 'Could not place your order.', 'danger');
                }
            }).fail(function (xhr) {
                $btn.prop('disabled', false);
                AppAjax.showAlert((xhr.responseJSON && xhr.responseJSON.message) || 'Unable to place your order right now.', 'danger');
            });
        });
    });
})(jQuery);
