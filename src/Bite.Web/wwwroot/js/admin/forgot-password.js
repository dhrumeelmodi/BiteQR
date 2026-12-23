(function ($) {
    'use strict';

    var currentEmail = '';

    function showStep(n) {
        $('#fp-step-1,#fp-step-2,#fp-step-3').addClass('d-none');
        $('#fp-step-' + n).removeClass('d-none');
        for (var i = 1; i <= 3; i++) {
            $('#chip-step-' + i)
                .toggleClass('active', i === n)
                .toggleClass('done', i < n);
        }
    }

    $(function () {
        $('#fp-otp').on('input', function () {
            this.value = this.value.replace(/\D/g, '').slice(0, 6);
        });

        $('#fp-email-form').on('submit', function (e) {
            e.preventDefault();
            currentEmail = ($('#fp-email').val() || '').trim();
            AppAjax.postJson('/Account/SendResetOtp', { email: currentEmail })
                .done(function (res) {
                    if (res && res.success) {
                        $('#fp-masked-email').text((res.data && res.data.maskedEmail) || currentEmail);
                        if (res.data && res.data.developmentPreviewOtp) {
                            $('#fp-dev-otp-val').text(res.data.developmentPreviewOtp);
                            $('#fp-dev-otp').removeClass('d-none');
                        } else {
                            $('#fp-dev-otp').addClass('d-none');
                        }
                        AppAjax.showAlert(res.message, 'info');
                        showStep(2);
                    } else {
                        AppAjax.showAlert((res && res.message) || 'Could not send OTP.', 'danger');
                    }
                })
                .fail(function (xhr) {
                    AppAjax.showAlert((xhr.responseJSON && xhr.responseJSON.message) || 'Request failed.', 'danger');
                });
        });

        $('#fp-otp-form').on('submit', function (e) {
            e.preventDefault();
            AppAjax.postJson('/Account/VerifyResetOtp', {
                email: currentEmail,
                otpCode: ($('#fp-otp').val() || '').trim()
            }).done(function (res) {
                if (res && res.success) {
                    AppAjax.showAlert(res.message, 'success');
                    showStep(3);
                } else {
                    AppAjax.showAlert((res && res.message) || 'Invalid OTP.', 'danger');
                }
            }).fail(function (xhr) {
                AppAjax.showAlert((xhr.responseJSON && xhr.responseJSON.message) || 'OTP verification failed.', 'danger');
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
                return;
            }
            AppAjax.postJson('/Account/ResetPassword', { newPassword: next })
                .done(function (res) {
                    if (res && res.success) {
                        AppAjax.showAlert(res.message, 'success');
                        window.setTimeout(function () { window.location.href = '/Admin/Login'; }, 1200);
                    } else {
                        AppAjax.showAlert((res && res.message) || 'Password reset failed.', 'danger');
                    }
                })
                .fail(function (xhr) {
                    AppAjax.showAlert((xhr.responseJSON && xhr.responseJSON.message) || 'Password reset failed.', 'danger');
                });
        });
    });
})(jQuery);

