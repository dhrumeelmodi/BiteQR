(function ($) {
    'use strict';

    function renderCart(summary) {
        if (!summary || !summary.items || summary.items.length === 0) {
            $('#cart-content, #mobile-cart-cta').addClass('d-none');
            $('#cart-empty').removeClass('d-none');
            return;
        }

        var sym = summary.currencySymbol || '₹';
        var html = '';
        summary.items.forEach(function (item) {
            var safeName = AppAjax.escapeHtml(item.itemName);
            var img = AppAjax.escapeHtml(item.imagePath || '/assets/images/food-main.svg');
            var jainBadge = item.preference === 'Jain'
                ? ' <span class="badge rounded-pill bg-success-subtle text-success border border-success-subtle" style="font-size:0.7rem;">Jain</span>'
                : '';
            var extraPrice = Number(item.extraPrice || 0);
            var variantBadge = item.variant
                ? ' <span class="badge rounded-pill bg-secondary-subtle text-dark border border-secondary-subtle" style="font-size:0.7rem;">' + AppAjax.escapeHtml(item.variant) + (extraPrice > 0 ? ' (+' + AppAjax.escapeHtml(sym) + extraPrice.toFixed(0) + ')' : '') + '</span>'
                : '';
            var effectiveUnit = Number(item.unitPrice || 0) + extraPrice;
            var noteLine = item.cookingRequest
                ? '<div class="small text-teal mt-1"><i class="fa-regular fa-note-sticky me-1" aria-hidden="true"></i>' + AppAjax.escapeHtml(item.cookingRequest) + '</div>'
                : '';
            html +=
                '<div class="cart-row d-flex align-items-center gap-3 pb-3 border-bottom" data-id="' + item.foodItemId + '">' +
                '<img src="' + img + '" alt="' + safeName + '" class="cart-thumb rounded-3 border" />' +
                '<div class="flex-grow-1 min-w-0">' +
                '<div class="d-flex flex-wrap align-items-center gap-2"><div class="fw-bold text-truncate">' + safeName + '</div>' + variantBadge + jainBadge + '</div>' +
                '<div class="small text-muted">' + AppAjax.formatCurrency(effectiveUnit, sym) + ' each</div>' +
                noteLine +
                '</div>' +
                '<div class="qty-control d-flex align-items-center gap-2">' +
                '<button type="button" class="btn btn-outline-secondary btn-sm btn-qty" data-id="' + item.foodItemId + '" data-delta="-1" aria-label="Decrease quantity of ' + safeName + '"><i class="fa-solid fa-minus" aria-hidden="true"></i></button>' +
                '<span class="fw-bold px-1 item-qty">' + item.quantity + '</span>' +
                '<button type="button" class="btn btn-outline-teal btn-sm btn-qty" data-id="' + item.foodItemId + '" data-delta="1" aria-label="Increase quantity of ' + safeName + '"><i class="fa-solid fa-plus" aria-hidden="true"></i></button>' +
                '</div>' +
                '<div class="text-end" style="min-width:90px;">' +
                '<div class="fw-bold item-line-total">' + AppAjax.formatCurrency(item.lineTotal, sym) + '</div>' +
                '<button type="button" class="btn btn-link text-danger btn-sm p-0 btn-remove" data-id="' + item.foodItemId + '">Remove</button>' +
                '</div></div>';
        });

        $('#cart-items-container').html(html);
        $('#summary-subtotal').text(AppAjax.formatCurrency(summary.subtotal, sym));
        var taxRate = Number(summary.taxRatePercent || 0);
        $('#summary-tax-rate').text(taxRate);
        $('#summary-tax').text(AppAjax.formatCurrency(summary.taxAmount, sym));
        $('#summary-tax-row').toggleClass('d-none', taxRate <= 0);
        $('#summary-total, #mobile-summary-total').text(AppAjax.formatCurrency(summary.grandTotal, sym));
        $('#cart-empty').addClass('d-none');
        $('#cart-content, #mobile-cart-cta').removeClass('d-none');
    }

    function sendUpdate(payload) {
        AppAjax.postJson('/Customer/UpdateCart', payload)
            .done(function (res) {
                if (res && res.success) {
                    renderCart(res.data);
                } else {
                    AppAjax.showAlert((res && res.message) || 'Unable to update cart.', 'danger');
                }
            })
            .fail(function (xhr) {
                AppAjax.showAlert((xhr.responseJSON && xhr.responseJSON.message) || 'Failed to update cart.', 'danger');
            });
    }

    $(function () {
        $(document).on('click', '.btn-qty', function () {
            sendUpdate({ foodItemId: Number($(this).data('id')), delta: Number($(this).data('delta')) });
        });

        $(document).on('click', '.btn-remove', function () {
            sendUpdate({ foodItemId: Number($(this).data('id')), quantity: 0 });
        });

        $('#btn-clear-cart').on('click', function () {
            AppAjax.postJson('/Customer/ClearCart', {})
                .done(function () { renderCart(null); });
        });
    });
})(jQuery);

