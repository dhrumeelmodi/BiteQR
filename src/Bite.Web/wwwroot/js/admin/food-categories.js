(function ($) {
    'use strict';
    var list = [];
    var modal;

    function load() {
        AppAjax.postJson('/FoodCategories/List', {}).done(function (res) {
            list = (res && res.data) || [];
            var html = list.map(function (c) {
                var badge = c.isActive
                    ? '<span class="badge bg-success-subtle text-success border">Active</span>'
                    : '<span class="badge bg-secondary-subtle text-secondary border">Inactive</span>';
                return '<tr>' +
                       '<td class="mobile-card-title"><div class="d-flex justify-content-between align-items-center gap-2"><span class="fw-bold">' + AppAjax.escapeHtml(c.categoryName) + '</span>' + badge + '</div></td>' +
                       '<td data-label="Order" class="fw-semibold">' + c.displayOrder + '</td>' +
                       '<td data-label="Description" class="small text-muted">' + AppAjax.escapeHtml(c.description || '-') + '</td>' +
                       '<td data-label="Items" class="text-md-center fw-semibold">' + c.itemCount + '</td>' +
                       '<td data-label="Status" class="d-none d-md-table-cell">' + badge + '</td>' +
                       '<td class="text-end mobile-card-actions">' +
                       '<button type="button" class="btn btn-sm btn-outline-secondary btn-edit me-1" data-id="' + c.categoryId + '"><i class="fa-regular fa-pen-to-square me-1" aria-hidden="true"></i>Edit</button>' +
                       '<button type="button" class="btn btn-sm btn-outline-danger btn-del" data-id="' + c.categoryId + '"><i class="fa-regular fa-trash-can me-1" aria-hidden="true"></i>Delete</button>' +
                       '</td></tr>';
            }).join('');
            $('#cat-tbody').html(html || '<tr><td colspan="6" class="text-center text-muted py-4">No categories yet.</td></tr>');
        });
    }

    $(function () {
        modal = new bootstrap.Modal(document.getElementById('catModal'));
        load();

        $('#btn-new-cat').on('click', function () {
            $('#catModalLabel').text('Add Category');
            $('#cat-id').val('0');
            $('#cat-name,#cat-desc').val('');
            $('#cat-order').val('0');
            $('#cat-active').prop('checked', true);
            modal.show();
        });

        $(document).on('click', '.btn-edit', function () {
            var id = Number($(this).data('id'));
            var c = list.find(function (x) { return x.categoryId === id; });
            if (!c) return;
            $('#catModalLabel').text('Edit Category');
            $('#cat-id').val(c.categoryId);
            $('#cat-name').val(c.categoryName);
            $('#cat-desc').val(c.description || '');
            $('#cat-order').val(c.displayOrder);
            $('#cat-active').prop('checked', c.isActive);
            modal.show();
        });

        $('#cat-form').on('submit', function (e) {
            e.preventDefault();
            AppAjax.postJson('/FoodCategories/Save', {
                categoryId: Number($('#cat-id').val()),
                categoryName: $('#cat-name').val().trim(),
                description: $('#cat-desc').val().trim() || null,
                displayOrder: Number($('#cat-order').val()) || 0,
                isActive: $('#cat-active').is(':checked')
            }).done(function (res) {
                if (res && res.success) {
                    modal.hide();
                    AppAjax.showAlert(res.message, 'success');
                    load();
                } else {
                    AppAjax.showAlert((res && res.message) || 'Save failed.', 'danger');
                }
            }).fail(function (xhr) {
                AppAjax.showAlert((xhr.responseJSON && xhr.responseJSON.message) || 'Save failed.', 'danger');
            });
        });

        $(document).on('click', '.btn-del', function () {
            var id = Number($(this).data('id'));
            AppAjax.confirm({
                title: 'Delete Category?',
                message: 'Categories with assigned food items cannot be deleted until items are moved or removed.',
                confirmText: 'Delete',
                cancelText: 'Cancel',
                destructive: true
            }).then(function (ok) {
                if (!ok) return;
                AppAjax.postJson('/FoodCategories/Delete', { categoryId: id })
                    .done(function (res) {
                        AppAjax.showAlert((res && res.message) || 'Deleted.', res && res.success ? 'success' : 'warning');
                        load();
                    })
                    .fail(function (xhr) {
                        AppAjax.showAlert((xhr.responseJSON && xhr.responseJSON.message) || 'Cannot delete category.', 'warning');
                    });
            });
        });
    });
})(jQuery);

