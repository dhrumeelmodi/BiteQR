(function ($) {
    'use strict';

    function setSidebarOpen(open) {
        $('.admin-sidebar').toggleClass('open', open);
        $('#admin-sidebar-backdrop').toggleClass('show', open);
    }

    $(function () {
        $('#btn-toggle-sidebar, #btn-dock-more').on('click', function () {
            setSidebarOpen(!$('.admin-sidebar').hasClass('open'));
        });

        $('#admin-sidebar-backdrop').on('click', function () {
            setSidebarOpen(false);
        });
    });
})(jQuery);
