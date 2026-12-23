(function ($) {
    'use strict';

    var list = [];
    var isSuperAdmin = false;
    var currentUserId = 0;
    var modal = null;

    function loadAdmins() {
        AppAjax.postJson('/Account/ListAdmins', {}).done(function (res) {
            list = (res && res.data) || [];
            var html = list.map(function (a) {
                var roleBadge = a.roleName === 'SuperAdmin'
                    ? '<span class="badge bg-teal-subtle text-teal border border-teal-subtle rounded-pill px-2 py-1">SuperAdmin</span>'
                    : '<span class="badge bg-light text-dark border rounded-pill px-2 py-1">Admin</span>';
                var statusBadge = a.isLockedOut
                    ? '<span class="badge bg-warning text-dark rounded-pill px-2 py-1"><i class="fa-solid fa-lock me-1" aria-hidden="true"></i>Locked</span>'
                    : (a.isActive
                        ? '<span class="badge bg-success-subtle text-success border border-success-subtle rounded-pill px-2 py-1">Active</span>'
                        : '<span class="badge bg-secondary-subtle text-secondary border rounded-pill px-2 py-1">Inactive</span>');

                var actions = '';
                if (isSuperAdmin) {
                    var isSelf = a.adminUserId === currentUserId;
                    actions = '<td class="text-end text-nowrap mobile-card-actions">' +
                        (a.isLockedOut ? '<button type="button" class="btn btn-sm btn-outline-warning btn-unlock me-1" data-id="' + a.adminUserId + '">Unlock</button>' : '') +
                        '<button type="button" class="btn btn-sm btn-outline-secondary btn-edit me-1" data-id="' + a.adminUserId + '">Edit</button>' +
                        (!isSelf ? '<button type="button" class="btn btn-sm btn-outline-danger btn-del" data-id="' + a.adminUserId + '">Delete</button>' : '') +
                        '</td>';
                }

                return '<tr>' +
                    '<td class="mobile-card-title"><div class="d-flex justify-content-between align-items-center gap-2"><div><div class="fw-bold">' + AppAjax.escapeHtml(a.fullName) + (a.adminUserId === currentUserId ? ' <span class="badge bg-light text-teal border ms-1">You</span>' : '') + '</div><div class="small text-muted">@' + AppAjax.escapeHtml(a.username) + '</div></div><div class="d-md-none">' + statusBadge + '</div></div></td>' +
                    '<td data-label="Email">' + AppAjax.escapeHtml(a.email) + '</td>' +
                    '<td data-label="Role">' + roleBadge + '</td>' +
                    '<td data-label="Status" class="d-none d-md-table-cell">' + statusBadge + '</td>' +
                    '<td data-label="Last Login" class="small text-muted">' + AppAjax.formatUtcDateTime(a.lastLoginAt) + '</td>' +
                    actions + '</tr>';
            }).join('');
            $('#admins-tbody').html(html || '<tr><td colspan="6" class="text-center text-muted py-4">No admins found.</td></tr>');
        });
    }

    $(function () {
        var $cfg = $('#admins-config');
        isSuperAdmin = String($cfg.data('super-admin')) === 'true';
        currentUserId = Number($cfg.data('current-user-id')) || 0;
        var modalEl = document.getElementById('adminModal');
        if (modalEl) modal = new bootstrap.Modal(modalEl);

        loadAdmins();
        var refreshAdmPwdChecklist = AppAjax.bindPasswordChecklist('#adm-password', '#adm-pwd-checklist');

        $('#btn-new-admin').on('click', function () {
            $('#adminModalLabel').text('Add Admin');
            $('#adm-id').val('0');
            $('#adm-username,#adm-fullname,#adm-email,#adm-password').val('');
            $('#adm-role').val('Admin');
            $('#adm-active').prop('checked', true);
            $('#adm-username-wrap,#adm-password-wrap').removeClass('d-none');
            $('#adm-active-wrap').addClass('d-none');
            refreshAdmPwdChecklist();
            modal.show();
        });

        $(document).on('click', '.btn-edit', function () {
            var id = Number($(this).data('id'));
            var a = list.find(function (x) { return x.adminUserId === id; });
            if (!a) return;
            $('#adminModalLabel').text('Edit Admin — ' + a.username);
            $('#adm-id').val(a.adminUserId);
            $('#adm-fullname').val(a.fullName);
            $('#adm-email').val(a.email);
            $('#adm-role').val(a.roleName);
            $('#adm-active').prop('checked', a.isActive);
            $('#adm-username-wrap,#adm-password-wrap').addClass('d-none');
            $('#adm-active-wrap').removeClass('d-none');
            modal.show();
        });

        $('#admin-form').on('submit', function (e) {
            e.preventDefault();
            var id = Number($('#adm-id').val());
            if (id <= 0) {
                var pwdCheck = AppAjax.validatePassword($('#adm-password').val());
                if (!pwdCheck.isValid) {
                    AppAjax.showAlert(pwdCheck.error, 'warning', { title: 'Weak Password' });
                    $('#adm-password').trigger('focus');
                    return;
                }
            }
            var url = id > 0 ? '/Account/UpdateAdmin' : '/Account/CreateAdmin';
            var payload = id > 0 ? {
                adminUserId: id,
                fullName: $('#adm-fullname').val().trim(),
                email: $('#adm-email').val().trim(),
                roleName: $('#adm-role').val(),
                isActive: $('#adm-active').is(':checked')
            } : {
                username: $('#adm-username').val().trim(),
                fullName: $('#adm-fullname').val().trim(),
                email: $('#adm-email').val().trim(),
                password: $('#adm-password').val(),
                roleName: $('#adm-role').val()
            };

            AppAjax.postJson(url, payload).done(function (res) {
                if (res && res.success) {
                    modal.hide();
                    AppAjax.showAlert(res.message, 'success');
                    loadAdmins();
                } else {
                    AppAjax.showAlert((res && res.message) || 'Save failed.', 'danger');
                }
            }).fail(function (xhr) {
                AppAjax.showAlert((xhr.responseJSON && xhr.responseJSON.message) || 'Save failed.', 'danger');
            });
        });

        $(document).on('click', '.btn-unlock', function () {
            AppAjax.postJson('/Account/UnlockAdmin', { adminUserId: Number($(this).data('id')) }).done(function (res) {
                AppAjax.showAlert((res && res.message) || 'Unlocked.', 'success');
                loadAdmins();
            });
        });

        $(document).on('click', '.btn-del', function () {
            var id = Number($(this).data('id'));
            AppAjax.confirm({
                title: 'Delete Admin Account?',
                message: 'This will soft-delete the admin account and revoke all active sessions immediately.',
                confirmText: 'Delete',
                cancelText: 'Keep',
                destructive: true
            }).then(function (ok) {
                if (!ok) return;
                AppAjax.postJson('/Account/DeleteAdmin', { adminUserId: id })
                    .done(function (res) {
                        AppAjax.showAlert((res && res.message) || 'Deleted.', res && res.success ? 'success' : 'danger');
                        loadAdmins();
                    })
                    .fail(function (xhr) {
                        AppAjax.showAlert((xhr.responseJSON && xhr.responseJSON.message) || 'Delete failed.', 'danger');
                    });
            });
        });
    });
})(jQuery);

