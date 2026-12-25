(function ($) {
    'use strict';

    var currentEmail = '';
    var expiryTimer = null;
    var cooldownTimer = null;

    function formatMmSs(secs) {
        var s = Math.max(0, Math.floor(secs));
        var m = Math.floor(s / 60);
        var r = s % 60;
        return (m < 10 ? '0' : '') + m + ':' + (r < 10 ? '0' : '') + r;
    }

    function clearTimers() {
        if (expiryTimer) { window.clearInterval(expiryTimer); expiryTimer = null; }
        if (cooldownTimer) { window.clearInterval(cooldownTimer); cooldownTimer = null; }
    }

    function startTimers(expiresInSeconds, resendCooldownSeconds) {
        clearTimers();

        var expLeft = Math.max(0, Number(expiresInSeconds) || 300);
        var $exp = $('#fp-expiry-text');
        function renderExp() {
            if (expLeft > 0) {
                $exp.removeClass('text-danger').addClass('text-teal').text('Code expires in ' + formatMmSs(expLeft));
            } else {
                $exp.removeClass('text-teal').addClass('text-danger').text('Code expired — please resend a new code.');
                window.clearInterval(expiryTimer);
                expiryTimer = null;
            }
        }
        renderExp();
        expiryTimer = window.setInterval(function () {
            expLeft -= 1;
            renderExp();
        }, 1000);

        var cdLeft = Math.max(0, Number(resendCooldownSeconds) || 60);
        var $resend = $('#btn-resend-otp');
        function renderCd() {
            if (cdLeft > 0) {
                $resend.prop('disabled', true).text('Resend code in ' + cdLeft + 's');
            } else {
                $resend.prop('disabled', false).html('<i class="fa-solid fa-rotate-right me-1" aria-hidden="true"></i>Resend code');
                window.clearInterval(cooldownTimer);
                cooldownTimer = null;
            }
        }
        renderCd();
        cooldownTimer = window.setInterval(function () {
            cdLeft -= 1;
            renderCd();
        }, 1000);
    }

    function showStep(n) {
        $('#fp-step-1,#fp-step-2,#fp-step-3').addClass('d-none');
        $('#fp-step-' + n).removeClass('d-none');
        for (var i = 1; i <= 3; i++) {
            $('#chip-step-' + i)
                .toggleClass('active', i === n)
                .toggleClass('done', i < n);
        }
    }

    function setBusy($btn, busy, busyLabel, defaultHtml) {
        if (busy) {
            $btn.prop('disabled', true).html('<span class="spinner-border spinner-border-sm me-2" role="status" aria-hidden="true"></span>' + busyLabel);
        } else {
            $btn.prop('disabled', false).html(defaultHtml);
        }
    }

    function dispatchOtp(email, $btn, defaultHtml) {
        setBusy($btn, true, 'Sending...', defaultHtml);
        return AppAjax.postJson('/Account/SendResetOtp', { email: email })
            .done(function (res) {
                if (res && res.success) {
                    var data = res.data || {};
                    $('#fp-masked-email').text(data.maskedEmail || email);
                    $('#fp-otp').val('');
                    startTimers(data.expiresInSeconds, data.resendCooldownSeconds);
                    AppAjax.showAlert(res.message || 'Verification code sent.', 'info');
                    showStep(2);
                    window.setTimeout(function () { $('#fp-otp').trigger('focus'); }, 120);
                } else {
                    AppAjax.showAlert((res && res.message) || 'Could not send verification code.', 'danger');
                }
            })
            .fail(function (xhr) {
                AppAjax.showAlert((xhr.responseJSON && xhr.responseJSON.message) || 'Unable to send verification code. Please try again.', 'danger');
            })
            .always(function () {
                setBusy($btn, false, '', defaultHtml);
            });
    }

    $(function () {
        var sendDefault = '<i class="fa-solid fa-paper-plane me-2" aria-hidden="true"></i>Send Verification Code';
        var resendDefault = '<i class="fa-solid fa-rotate-right me-1" aria-hidden="true"></i>Resend code';
        var verifyDefault = '<i class="fa-solid fa-check-double me-2" aria-hidden="true"></i>Verify Code';
        var resetDefault = '<i class="fa-solid fa-key me-2" aria-hidden="true"></i>Reset Password';

        $('#fp-otp').on('input', function () {
            this.value = this.value.replace(/\D/g, '').slice(0, 6);
        });

        $('#fp-email-form').on('submit', function (e) {
            e.preventDefault();
            currentEmail = ($('#fp-email').val() || '').trim();
            if (!currentEmail) {
                AppAjax.showAlert('Please enter your registered email address.', 'warning');
                $('#fp-email').trigger('focus');
                return;
            }
            dispatchOtp(currentEmail, $('#btn-send-otp'), sendDefault);
        });

        $('#btn-resend-otp').on('click', function () {
            if (!currentEmail) {
                showStep(1);
                return;
            }
            dispatchOtp(currentEmail, $(this), resendDefault);
        });

        $('#btn-change-email').on('click', function () {
            clearTimers();
            $('#fp-otp').val('');
            showStep(1);
            $('#fp-email').trigger('focus');
        });

        $('#fp-otp-form').on('submit', function (e) {
            e.preventDefault();
            var code = ($('#fp-otp').val() || '').trim();
            if (!/^\d{6}$/.test(code)) {
                AppAjax.showAlert('Please enter the 6-digit numeric verification code.', 'warning');
                $('#fp-otp').trigger('focus');
                return;
            }
            var $btn = $('#btn-verify-otp');
            setBusy($btn, true, 'Verifying...', verifyDefault);
            AppAjax.postJson('/Account/VerifyResetOtp', { otpCode: code })
                .done(function (res) {
                    if (res && res.success) {
                        clearTimers();
                        AppAjax.showAlert(res.message || 'Code verified.', 'success');
                        showStep(3);
                        window.setTimeout(function () { $('#fp-new-pwd').trigger('focus'); }, 120);
                    } else {
                        AppAjax.showAlert((res && res.message) || 'Invalid verification code.', 'danger');
                        $('#fp-otp').val('').trigger('focus');
                    }
                })
                .fail(function (xhr) {
                    AppAjax.showAlert((xhr.responseJSON && xhr.responseJSON.message) || 'Verification failed.', 'danger');
                    $('#fp-otp').val('').trigger('focus');
                })
                .always(function () {
                    setBusy($btn, false, '', verifyDefault);
                });
        });

        AppAjax.bindPasswordChecklist('#fp-new-pwd', '#fp-pwd-checklist');

        $('#fp-reset-form').on('submit', function (e) {
            e.preventDefault();
            var next = $('#fp-new-pwd').val();
            var confirm = $('#fp-confirm-pwd').val();
            var pwdCheck = AppAjax.validatePassword(next);
            if (!pwdCheck.isValid) {
                AppAjax.showAlert(pwdCheck.error, 'warning', { title: 'Weak Password' });
                $('#fp-new-pwd').trigger('focus');
                return;
            }
            if (next !== confirm) {
                AppAjax.showAlert('Passwords do not match.', 'warning');
                $('#fp-confirm-pwd').trigger('focus');
                return;
            }
            var $btn = $('#btn-reset-pwd');
            setBusy($btn, true, 'Resetting...', resetDefault);
            AppAjax.postJson('/Account/ResetPassword', { newPassword: next })
                .done(function (res) {
                    if (res && res.success) {
                        AppAjax.showAlert(res.message || 'Password reset successfully.', 'success');
                        window.setTimeout(function () { window.location.href = '/Admin/Login'; }, 1200);
                    } else {
                        AppAjax.showAlert((res && res.message) || 'Password reset failed.', 'danger');
                    }
                })
                .fail(function (xhr) {
                    AppAjax.showAlert((xhr.responseJSON && xhr.responseJSON.message) || 'Password reset failed.', 'danger');
                })
                .always(function () {
                    setBusy($btn, false, '', resetDefault);
                });
        });
    });
})(jQuery);
