(function ($) {
    'use strict';

    $(function () {
        $('#btn-print-dev-guide').on('click', function () {
            window.print();
        });

        $('#dev-search').on('input', function () {
            var q = ($(this).val() || '').trim().toLowerCase();
            $('.dev-searchable').each(function () {
                var $el = $(this);
                var hay = (String($el.data('keywords') || '') + ' ' + $el.text()).toLowerCase();
                $el.toggleClass('d-none', q.length > 0 && hay.indexOf(q) === -1);
            });
        });
    });
})(jQuery);

