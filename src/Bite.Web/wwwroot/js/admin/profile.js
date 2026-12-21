(function ($) {
    'use strict';

    function loadProfile() {
        AppAjax.postJson('/Account/GetMyProfile', {}, { silent: true }).done(function (res) {
            if (!res || !res.success || !res.data) return;
            $('#prof-username').val(res.data.username);
            $('#prof-role').val(res.data.roleName);
            $('#prof-fullname').val(res.data.fullName);
            $('#prof-email').val(res.data.email);
        });
    }

    function loadBranding() {
        AppAjax.postJson('/Account/GetBranding', {}, { silent: true }).done(function (res) {
            if (!res || !res.success || !res.data) return;
            var b = res.data;
            $('#brand-tagline').val(b.tagline || '');
            $('#brand-logo-path').val(b.logoPath || '');
            $('#brand-logo-preview').attr('src', b.logoPath || '/assets/images/restaurant-logo.svg');
            $('#brand-phone').val(b.phone || '');
            $('#brand-email').val(b.email || '');
            $('#brand-gst').val(b.gstNumber || '');
            $('#brand-tax').val(b.taxRatePercent);
            $('#brand-code').val(b.currencyCode || 'INR');
            $('#brand-address').val(b.address || '');
            $('#brand-city').val(b.city || '');
            $('#brand-state').val(b.state || '');
            $('#brand-postal').val(b.postalCode || '');
            $('#brand-dietary-mode').val(String(b.dietaryMode || 1));
            $('#brand-show-prep-time').prop('checked', b.showPrepTime !== false);
        });
    }

    $(function () {
        loadProfile();
        loadBranding();

        $('#profile-form').on('submit', function (e) {
            e.preventDefault();
            AppAjax.postJson('/Account/UpdateMyProfile', {
                fullName: $('#prof-fullname').val().trim(),
                email: $('#prof-email').val().trim()
            }).done(function (res) {
                if (res && res.success) {
                    AppAjax.showAlert(res.message || 'Profile updated.', 'success');
                } else {
                    AppAjax.showAlert((res && res.message) || 'Could not update profile.', 'danger');
                }
            }).fail(function (xhr) {
                AppAjax.showAlert((xhr.responseJSON && xhr.responseJSON.message) || 'Update failed.', 'danger');
            });
        });

        $('#password-form').on('submit', function (e) {
            e.preventDefault();
            var next = $('#pwd-new').val();
            var confirm = $('#pwd-confirm').val();
            if (next !== confirm) {
                AppAjax.showAlert('New password and confirmation do not match.', 'warning');
                return;
            }
            AppAjax.postJson('/Account/ChangePassword', {
                currentPassword: $('#pwd-current').val(),
                newPassword: next
            }).done(function (res) {
                if (res && res.success) {
                    $('#pwd-current,#pwd-new,#pwd-confirm').val('');
                    AppAjax.showAlert(res.message || 'Password updated.', 'success');
                } else {
                    AppAjax.showAlert((res && res.message) || 'Password update failed.', 'danger');
                }
            }).fail(function (xhr) {
                AppAjax.showAlert((xhr.responseJSON && xhr.responseJSON.message) || 'Password update failed.', 'danger');
            });
        });

        $('#brand-logo-file').on('change', function () {
            var file = this.files && this.files[0];
            if (!file) return;
            var fd = new FormData();
            fd.append('file', file);
            AppAjax.setLoading(true);
            $.ajax({
                url: '/Account/UploadLogo',
                type: 'POST',
                data: fd,
                contentType: false,
                processData: false,
                headers: { 'RequestVerificationToken': AppAjax.getCsrfToken() }
            }).done(function (res) {
                if (res && res.success && res.data && res.data.logoPath) {
                    $('#brand-logo-path').val(res.data.logoPath);
                    $('#brand-logo-preview').attr('src', res.data.logoPath);
                    AppAjax.showAlert(res.message || 'Logo uploaded.', 'success');
                }
            }).fail(function (xhr) {
                AppAjax.showAlert((xhr.responseJSON && xhr.responseJSON.message) || 'Logo validation failed.', 'danger');
            }).always(function () {
                AppAjax.setLoading(false);
            });
        });

        $('#branding-form').on('submit', function (e) {
            e.preventDefault();
            if ($('#profile-page-config').data('super-admin') !== true) return;
            AppAjax.postJson('/Account/UpdateBranding', {
                name: 'Bite',
                tagline: $('#brand-tagline').val().trim() || null,
                logoPath: $('#brand-logo-path').val().trim() || null,
                phone: $('#brand-phone').val().trim() || null,
                email: $('#brand-email').val().trim() || null,
                gstNumber: $('#brand-gst').val().trim() || null,
                taxRatePercent: ($('#brand-tax').val() || '').trim() === '' ? 0 : Math.max(0, Number($('#brand-tax').val()) || 0),
                currencySymbol: '₹',
                currencyCode: $('#brand-code').val().trim() || 'INR',
                address: $('#brand-address').val().trim() || null,
                city: $('#brand-city').val().trim() || null,
                state: $('#brand-state').val().trim() || null,
                postalCode: $('#brand-postal').val().trim() || null,
                dietaryMode: Number($('#brand-dietary-mode').val()) || 1,
                showPrepTime: $('#brand-show-prep-time').is(':checked')
            }).done(function (res) {
                if (res && res.success) {
                    AppAjax.showAlert('Branding saved! Refreshing page to apply everywhere...', 'success');
                    window.setTimeout(function () { window.location.reload(); }, 900);
                } else {
                    AppAjax.showAlert((res && res.message) || 'Failed to save branding.', 'danger');
                }
            }).fail(function (xhr) {
                AppAjax.showAlert((xhr.responseJSON && xhr.responseJSON.message) || 'Failed to save branding.', 'danger');
            });
        });
    });
})(jQuery);

