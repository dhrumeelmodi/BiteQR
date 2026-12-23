(function ($) {
    'use strict';

    var itemsCache = [];
    var modal;

    function setVideoPreview(videoPath) {
        var player = document.getElementById('item-video-preview');
        if (videoPath) {
            $('#item-video-path').val(videoPath);
            $('#item-video-preview-wrap').removeClass('d-none');
            $('#btn-remove-video').removeClass('d-none');
            if (player) {
                player.src = videoPath;
                player.load();
            }
        } else {
            $('#item-video-path').val('');
            $('#item-video-preview-wrap').addClass('d-none');
            $('#btn-remove-video').addClass('d-none');
            if (player) {
                player.pause();
                player.removeAttribute('src');
                player.load();
            }
        }
    }

    function buildOptionRow(opt) {
        var label = AppAjax.escapeHtml((opt && opt.label) || '');
        var extra = (opt && typeof opt.extraPrice === 'number') ? opt.extraPrice : 0;
        var desc = AppAjax.escapeHtml((opt && opt.description) || '');
        return '<div class="item-opt-row border rounded-3 p-2 bg-white">' +
            '<div class="row g-2 align-items-center">' +
            '<div class="col-7 col-md-4"><input type="text" class="form-control form-control-sm opt-label" maxlength="60" placeholder="Option name (e.g. Red Curry)" value="' + label + '" autocomplete="off" /></div>' +
            '<div class="col-5 col-md-2"><div class="input-group input-group-sm"><span class="input-group-text">₹</span><input type="number" class="form-control form-control-sm opt-extra" step="0.01" min="0" max="100000" value="' + extra + '" autocomplete="off" /></div></div>' +
            '<div class="col-10 col-md-5"><input type="text" class="form-control form-control-sm opt-desc" maxlength="100" placeholder="Short description (optional)" value="' + desc + '" autocomplete="off" /></div>' +
            '<div class="col-2 col-md-1 text-end"><button type="button" class="btn btn-sm btn-outline-danger btn-remove-opt-row" aria-label="Remove option"><i class="fa-solid fa-xmark" aria-hidden="true"></i></button></div>' +
            '</div></div>';
    }

    function syncOptionsEmptyState() {
        var count = $('#item-options-list .item-opt-row').length;
        $('#item-options-empty').toggleClass('d-none', count > 0);
    }

    function setOptionsEditor(groupName, rawJson) {
        $('#item-option-group').val(groupName || '');
        var $list = $('#item-options-list').empty();
        var opts = [];
        if (rawJson) {
            try {
                var parsed = typeof rawJson === 'string' ? JSON.parse(rawJson) : rawJson;
                if (Array.isArray(parsed)) opts = parsed;
            } catch (_) { opts = []; }
        }
        opts.forEach(function (o) { $list.append(buildOptionRow(o)); });
        syncOptionsEmptyState();
    }

    function collectOptionsPayload() {
        var opts = [];
        $('#item-options-list .item-opt-row').each(function () {
            var $row = $(this);
            var label = ($row.find('.opt-label').val() || '').trim();
            if (!label) return;
            var extra = Number($row.find('.opt-extra').val() || 0);
            if (!isFinite(extra) || extra < 0) extra = 0;
            var desc = ($row.find('.opt-desc').val() || '').trim();
            opts.push({
                label: label,
                extraPrice: extra,
                description: desc || null
            });
        });
        return {
            optionGroupName: opts.length ? (($('#item-option-group').val() || '').trim() || 'Choose Option') : null,
            customOptionsJson: opts.length ? JSON.stringify(opts) : null
        };
    }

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
                var videoChip = i.videoPath
                    ? ' <span class="badge bg-teal-subtle text-teal border border-teal-subtle rounded-pill ms-1" style="font-size:0.66rem;" title="Has recipe video"><i class="fa-solid fa-play me-1" aria-hidden="true"></i>Video</span>'
                    : '';
                var jainChip = i.supportsJain
                    ? ' <span class="badge bg-success-subtle border rounded-pill ms-1" style="font-size:0.66rem;" title="Regular & Jain options">Jain</span>'
                    : '';
                var optCount = 0;
                if (i.customOptionsJson) {
                    try { var arr = JSON.parse(i.customOptionsJson); if (Array.isArray(arr)) optCount = arr.length; } catch (_) { }
                }
                var optChip = optCount > 0
                    ? ' <span class="badge bg-secondary-subtle border rounded-pill ms-1" style="font-size:0.66rem;" title="Additional options configured">' + optCount + ' opt</span>'
                    : '';
                return '<tr>' +
                    '<td class="mobile-card-title"><div class="d-flex align-items-center gap-3"><img src="' + img + '" alt="" class="item-thumb rounded-3 border flex-shrink-0" /><div class="flex-grow-1 min-w-0"><div class="fw-bold text-truncate">' + AppAjax.escapeHtml(i.itemName) + videoChip + jainChip + optChip + '</div><div class="small text-muted">~' + i.preparationMinutes + ' mins &bull; ' + AppAjax.escapeHtml(i.categoryName) + '</div></div><div class="d-md-none fw-bold text-teal tabular-nums flex-shrink-0">' + AppAjax.formatCurrency(i.price) + '</div></div></td>' +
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
            $('#item-name,#item-desc,#item-price,#item-file,#item-video-file').val('');
            $('#item-image-path').val('/assets/images/food-main.svg');
            $('#item-preview').attr('src', '/assets/images/food-main.svg');
            setVideoPreview('');
            $('#item-type').val('1');
            $('#item-prep').val('15');
            $('#item-available,#item-active').prop('checked', true);
            $('#item-featured,#item-supports-jain').prop('checked', false);
            setOptionsEditor('', '');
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
            $('#item-supports-jain').prop('checked', !!i.supportsJain);
            $('#item-active').prop('checked', i.isActive);
            setOptionsEditor(i.optionGroupName || '', i.customOptionsJson || '');
            $('#item-file,#item-video-file').val('');
            setVideoPreview(i.videoPath || '');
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

        $('#item-video-file').on('change', function () {
            var file = this.files && this.files[0];
            if (!file) return;
            var fd = new FormData();
            fd.append('file', file);
            AppAjax.setLoading(true);
            $.ajax({
                url: '/FoodItems/UploadVideo',
                type: 'POST',
                data: fd,
                contentType: false,
                processData: false,
                headers: { 'RequestVerificationToken': AppAjax.getCsrfToken() }
            }).done(function (res) {
                if (res && res.success && res.data && res.data.videoPath) {
                    setVideoPreview(res.data.videoPath);
                    AppAjax.showAlert('Recipe video uploaded securely. Click Save Item to publish.', 'success');
                }
            }).fail(function (xhr) {
                AppAjax.showAlert((xhr.responseJSON && xhr.responseJSON.message) || 'Video upload failed.', 'danger');
                $('#item-video-file').val('');
            }).always(function () {
                AppAjax.setLoading(false);
            });
        });

        $('#btn-remove-video').on('click', function () {
            $('#item-video-file').val('');
            setVideoPreview('');
            AppAjax.showAlert('Video removed. Click Save Item to apply.', 'info');
        });

        $('#itemModal').on('hidden.bs.modal', function () {
            var player = document.getElementById('item-video-preview');
            if (player) player.pause();
        });

        $('#btn-add-option-row').on('click', function () {
            if ($('#item-options-list .item-opt-row').length >= 15) {
                AppAjax.showAlert('Maximum 15 options per item.', 'warning');
                return;
            }
            $('#item-options-list').append(buildOptionRow({ label: '', extraPrice: 0, description: '' }));
            syncOptionsEmptyState();
            $('#item-options-list .item-opt-row:last .opt-label').trigger('focus');
        });

        $(document).on('click', '.btn-remove-opt-row', function () {
            $(this).closest('.item-opt-row').remove();
            syncOptionsEmptyState();
        });

        $('#item-form').on('submit', function (e) {
            e.preventDefault();
            var optPayload = collectOptionsPayload();
            AppAjax.postJson('/FoodItems/Save', {
                foodItemId: Number($('#item-id').val()),
                categoryId: Number($('#item-category').val()),
                itemName: $('#item-name').val().trim(),
                description: $('#item-desc').val().trim() || null,
                price: Number($('#item-price').val()),
                foodType: Number($('#item-type').val()),
                preparationMinutes: Number($('#item-prep').val()) || 15,
                imagePath: $('#item-image-path').val() || '/assets/images/food-main.svg',
                videoPath: $('#item-video-path').val().trim() || null,
                isAvailable: $('#item-available').is(':checked'),
                isFeatured: $('#item-featured').is(':checked'),
                supportsJain: $('#item-supports-jain').is(':checked'),
                optionGroupName: optPayload.optionGroupName,
                customOptionsJson: optPayload.customOptionsJson,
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

