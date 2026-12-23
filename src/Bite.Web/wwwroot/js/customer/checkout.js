(function ($) {
    'use strict';

    var NAME_REGEX = /^[A-Za-z][A-Za-z .'\-]{1,99}$/;
    var INDIAN_MOBILE_REGEX = /^[6-9]\d{9}$/;
    var EMAIL_REGEX = /^[^@\s]+@[^@\s]+\.[^@\s]+$/;

    function normalizeMobile(raw) {
        var digits = String(raw || '').replace(/\D/g, '');
        if (digits.length === 12 && digits.indexOf('91') === 0) {
            digits = digits.slice(2);
        } else if (digits.length === 11 && digits.charAt(0) === '0') {
            digits = digits.slice(1);
        }
        return digits.slice(0, 10);
    }

    function sanitizeName(raw) {
        return String(raw || '')
            .replace(/[^A-Za-z .'\-]/g, '')
            .replace(/\s{2,}/g, ' ')
            .replace(/^[^A-Za-z]+/, '')
            .slice(0, 100);
    }

    $(function () {
        var $name = $('#customerName');
        var $mobile = $('#mobileNumber');
        var $email = $('#email');

        // Block numbers & invalid characters live while typing or pasting in Full Name
        $name.on('keydown', function (e) {
            if (e.ctrlKey || e.metaKey || e.altKey || e.key.length > 1) return;
            if (!/[A-Za-z .'\-]/.test(e.key)) {
                e.preventDefault();
            }
        }).on('input', function () {
            var orig = $(this).val() || '';
            var cleaned = sanitizeName(orig);
            if (orig !== cleaned) {
                $(this).val(cleaned);
            }
            var trimmed = cleaned.trim();
            if (trimmed.length >= 2 && NAME_REGEX.test(trimmed)) {
                $(this).removeClass('is-invalid');
            }
        }).on('blur', function () {
            var trimmed = ($(this).val() || '').trim();
            $(this).val(trimmed);
            $(this).toggleClass('is-invalid', trimmed.length > 0 && !NAME_REGEX.test(trimmed));
        });

        // Digits only, max 10 digits, strip +91/0 prefix on paste in Mobile Number
        $mobile.on('keydown', function (e) {
            if (e.ctrlKey || e.metaKey || e.altKey || e.key.length > 1) return;
            if (!/\d/.test(e.key)) {
                e.preventDefault();
            } else if ((this.value || '').length >= 10 && this.selectionStart === this.selectionEnd) {
                e.preventDefault();
            }
        }).on('input', function () {
            var orig = $(this).val() || '';
            var cleaned = normalizeMobile(orig);
            if (orig !== cleaned) {
                $(this).val(cleaned);
            }
            if (INDIAN_MOBILE_REGEX.test(cleaned)) {
                $(this).removeClass('is-invalid');
            }
        }).on('blur', function () {
            var cleaned = normalizeMobile($(this).val());
            $(this).val(cleaned);
            $(this).toggleClass('is-invalid', cleaned.length > 0 && !INDIAN_MOBILE_REGEX.test(cleaned));
        });

        // Ensure pre-filled values are normalized on load
        if ($name.val()) $name.val(sanitizeName($name.val()).trim());
        if ($mobile.val()) $mobile.val(normalizeMobile($mobile.val()));

        $('#checkout-form').on('submit', function (e) {
            e.preventDefault();
            var $btn = $('#btn-place-order');
            if ($btn.prop('disabled')) return;

            var name = sanitizeName($name.val()).trim();
            var mobile = normalizeMobile($mobile.val());
            var email = ($email.val() || '').trim();
            var notes = ($('#specialInstructions').val() || '').trim();

            $name.val(name);
            $mobile.val(mobile);

            var errors = [];
            if (!NAME_REGEX.test(name)) {
                $name.addClass('is-invalid');
                errors.push('Full name must contain letters only (no numbers, min 2 characters).');
            } else {
                $name.removeClass('is-invalid');
            }

            if (!INDIAN_MOBILE_REGEX.test(mobile)) {
                $mobile.addClass('is-invalid');
                errors.push('Please enter a valid 10-digit mobile number starting with 6-9.');
            } else {
                $mobile.removeClass('is-invalid');
            }

            if (email && !EMAIL_REGEX.test(email)) {
                $email.addClass('is-invalid');
                errors.push('Please enter a valid email address.');
            } else {
                $email.removeClass('is-invalid');
            }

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
                    // Replace history entry so Back button does not reopen submitted checkout form
                    window.location.replace('/Customer/OrderConfirmation/' + encodeURIComponent(res.data.orderNumber));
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
