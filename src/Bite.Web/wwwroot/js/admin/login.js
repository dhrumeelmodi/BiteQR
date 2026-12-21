(function ($) {
    'use strict';

    $(function () {
        $('#btn-toggle-pwd').on('click', function () {
            var $pwd = $('#Password');
            var $btn = $(this);
            var isHidden = $pwd.attr('type') === 'password';
            $pwd.attr('type', isHidden ? 'text' : 'password');
            $btn.attr('aria-pressed', String(isHidden))
                .attr('aria-label', isHidden ? 'Hide password' : 'Show password');
            $btn.find('i').toggleClass('fa-eye', !isHidden).toggleClass('fa-eye-slash', isHidden);
        });

        $('#admin-login-form').on('submit', function (e) {
            var u = ($('#UsernameOrEmail').val() || '').trim();
            var p = $('#Password').val() || '';
            if (!u || !p) {
                e.preventDefault();
                if (window.GlassAlert) {
                    window.GlassAlert.warning('Please enter both your username/email and password.', { title: 'Missing Credentials' });
                }
            }
        });
    });
})(jQuery);

