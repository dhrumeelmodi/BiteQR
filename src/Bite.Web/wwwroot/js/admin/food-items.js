(function ($) {
    'use strict';

    var itemsCache = [];
    var modal;

    function loadCategories() {
        return AppAjax.postJson('/FoodCategories/List', {}, { silent: true }).done(function (res) {
            var cats = (res && res.data) || [];
            var filterHtml = '<option value="">All Categories</option>';
            var formHtml = '';
            cats.forEach(function (c) {
                filterHtml += '<option value="' + c.categoryId + '">' + AppAjax.escapeHtml(c.categoryName) + '</option>';
                formHtml += '<option value="' + c.categoryId + '">' + AppAjax.escapeHtml(c.categoryName) + '</option>';
            });
            $('#item-cat-filter').html(filterHtml);
            $('#item-category').html(formHtml);
        });
    }

    function loadItems() {
        var catVal = $('#item-cat-filter').val();
        AppAjax.postJson('/FoodItems/List', {
            categoryId: catVal ? Number(catVal) : null,
            searchTerm: ($('#item-search').val() || '').trim() || null,
            includeInactive: true,
            pageNumber: 1,
            pageSize: 100
        }).done(function (res) {
            itemsCache = (res && res.data && res.data.items) || [];
            var html = itemsCache.map(function (i) {
                var img = AppAjax.escapeHtml(i.imagePath || '/assets/images/food-main.svg');
                var availBtn = i.isAvailable
                    ? '<button type="button" class="btn btn-sm btn-success-subtle text-success border btn-toggle-avail" data-id="' + i.foodItemId + '" data-next="false">In Stock</button>'
                    : '<button type="button" class="btn btn-sm btn-outline-danger btn-toggle-avail" data-id="' + i.foodItemId + '" data-next="true">Sold Out</button>';
                return '<tr>' +
                    '<td class="mobile-card-title"><div class="d-flex align-items-center gap-3"><img src="' + img + '" alt="" class="item-thumb rounded-3 border flex-shrink-0" /><div class="flex-grow-1 min-w-0"><div class="fw-bold text-truncate">' + AppAjax.escapeHtml(i.itemName) + '</div><div class="small text-muted">~' + i.preparationMinutes + ' mins &bull; ' + AppAjax.escapeHtml(i.categoryName) + '</div></div><div class="d-md-none fw-bold text-teal tabular-nums flex-shrink-0">' + AppAjax.formatCurrency(i.price) + '</div></div></td>' +
                    '<td data-label="Category" class="d-none d-md-table-cell">' + AppAjax.escapeHtml(i.categoryName) + '</td>' +
                    '<td data-label="Type">' + AppAjax.dietBadge(i.foodType) + '</td>' +
                    '<td data-label="Price" class="text-end fw-semibold d-none d-md-table-cell tabular-nums">' + AppAjax.formatCurrency(i.price) + '</td>' +
                    '<td data-label="Availability">' + availBtn + '</td>' +
                    '<td class="text-end mobile-card-actions">' +
                    '<button type="button" class="btn btn-sm btn-outline-secondary btn-edit-item me-1" data-id="' + i.foodItemId + '"><i class="fa-regular fa-pen-to-square me-1" aria-hidden="true"></i>Edit</button>' +
                    '<button type="button" class="btn btn-sm btn-outline-danger btn-del-item" data-id="' + i.foodItemId + '"><i class="fa-regular fa-trash-can me-1" aria-hidden="true"></i>Delete</button>' +
                    '</td></tr>';
            }).join('');
            $('#items-tbody').html(html || '<tr><td colspan="6" class="text-center text-muted py-4">No food items found.</td></tr>');
        });
    }

    $(function () {
        modal = new bootstrap.Modal(document.getElementById('itemModal'));
        loadCategories().always(loadItems);

        $('#item-cat-filter').on('change', loadItems);
        $('#item-search').on('input', loadItems);

        $('#btn-new-item').on('click', function () {
            $('#itemModalLabel').text('Add Food Item');
            $('#item-id').val('0');
            $('#item-name,#item-desc,#item-price,#item-file').val('');
            $('#item-image-path').val('/assets/images/food-main.svg');
            $('#item-preview').attr('src', '/assets/images/food-main.svg');
            $('#item-type').val('1');
            $('#item-prep').val('15');
            $('#item-available,#item-active').prop('checked', true);
            $('#item-featured').prop('checked', false);
            modal.show();
        });

        $(document).on('click', '.btn-edit-item', function () {
            var id = Number($(this).data('id'));
            var i = itemsCache.find(function (x) { return x.foodItemId === id; });
            if (!i) return;
            $('#itemModalLabel').text('Edit Food Item');
            $('#item-id').val(i.foodItemId);
            $('#item-name').val(i.itemName);
            $('#item-category').val(i.categoryId);
            $('#item-desc').val(i.description || '');
            $('#item-price').val(i.price);
            $('#item-type').val(i.foodType);
            $('#item-prep').val(i.preparationMinutes);
            $('#item-image-path').val(i.imagePath || '/assets/images/food-main.svg');
            $('#item-preview').attr('src', i.imagePath || '/assets/images/food-main.svg');
            $('#item-available').prop('checked', i.isAvailable);
            $('#item-featured').prop('checked', i.isFeatured);
            $('#item-active').prop('checked', i.isActive);
            $('#item-file').val('');
            modal.show();
        });

        $('#item-file').on('change', function () {
            var file = this.files && this.files[0];
            if (!file) return;
            var fd = new FormData();
            fd.append('file', file);
            AppAjax.setLoading(true);
            $.ajax({
                url: '/FoodItems/UploadImage',
                type: 'POST',
                data: fd,
                contentType: false,
                processData: false,
                headers: { 'RequestVerificationToken': AppAjax.getCsrfToken() }
            }).done(function (res) {
                if (res && res.success && res.data && res.data.imagePath) {
                    $('#item-image-path').val(res.data.imagePath);
                    $('#item-preview').attr('src', res.data.imagePath);
                    AppAjax.showAlert('Image uploaded securely.', 'success');
                }
            }).fail(function (xhr) {
                AppAjax.showAlert((xhr.responseJSON && xhr.responseJSON.message) || 'Image validation failed.', 'danger');
            }).always(function () {
                AppAjax.setLoading(false);
            });
        });

        $('#item-form').on('submit', function (e) {
            e.preventDefault();
            AppAjax.postJson('/FoodItems/Save', {
                foodItemId: Number($('#item-id').val()),
                categoryId: Number($('#item-category').val()),
                itemName: $('#item-name').val().trim(),
                description: $('#item-desc').val().trim() || null,
                price: Number($('#item-price').val()),
                foodType: Number($('#item-type').val()),
                preparationMinutes: Number($('#item-prep').val()) || 15,
                imagePath: $('#item-image-path').val() || '/assets/images/food-main.svg',
                isAvailable: $('#item-available').is(':checked'),
                isFeatured: $('#item-featured').is(':checked'),
                isActive: $('#item-active').is(':checked'),
                displayOrder: 0
            }).done(function (res) {
                if (res && res.success) {
                    modal.hide();
                    AppAjax.showAlert(res.message, 'success');
                    loadItems();
                } else {
                    AppAjax.showAlert((res && res.message) || 'Save failed.', 'danger');
                }
            }).fail(function (xhr) {
                AppAjax.showAlert((xhr.responseJSON && xhr.responseJSON.message) || 'Save failed.', 'danger');
            });
        });

        $(document).on('click', '.btn-toggle-avail', function () {
            AppAjax.postJson('/FoodItems/SetAvailability', {
                foodItemId: Number($(this).data('id')),
                isAvailable: String($(this).data('next')) === 'true'
            }).done(function (res) {
                AppAjax.showAlert((res && res.message) || 'Updated.', 'success');
                loadItems();
            });
        });

        $(document).on('click', '.btn-del-item', function () {
            var id = Number($(this).data('id'));
            AppAjax.confirm({
                title: 'Remove Food Item?',
                message: 'This dish will be soft-deleted from the customer menu immediately.',
                confirmText: 'Remove',
                cancelText: 'Cancel',
                destructive: true
            }).then(function (ok) {
                if (!ok) return;
                AppAjax.postJson('/FoodItems/Delete', { foodItemId: id }).done(function (res) {
                    AppAjax.showAlert((res && res.message) || 'Deleted.', 'success');
                    loadItems();
                });
            });
        });
    });
})(jQuery);

