(function ($) {
    'use strict';

    $(function () {
        $('#om-toggle-enabled').on('change', function () {
            var $chk = $(this);
            var enabled = $chk.is(':checked');
            $chk.prop('disabled', true);

            AppAjax.postJson('/OpenMenu/SetEnabled', { isEnabled: enabled })
                .done(function (res) {
                    if (res && res.success) {
                        var isOn = res.data ? !!res.data.isEnabled : enabled;
                        $('#om-status-badge')
                            .toggleClass('bg-success', isOn)
                            .toggleClass('bg-secondary', !isOn)
                            .text(isOn ? 'Live' : 'Paused');
                        AppAjax.showAlert(res.message || (isOn ? 'Open Menu is live.' : 'Open Menu is paused.'), 'success');
                    } else {
                        $chk.prop('checked', !enabled);
                        AppAjax.showAlert((res && res.message) || 'Could not update Open Menu setting.', 'danger');
                    }
                })
                .fail(function (xhr) {
                    $chk.prop('checked', !enabled);
                    AppAjax.showAlert((xhr.responseJSON && xhr.responseJSON.message) || 'Could not update Open Menu setting.', 'danger');
                })
                .always(function () {
                    $chk.prop('disabled', false);
                });
        });

        $('#btn-copy-open-menu').on('click', function () {
            var url = String($(this).attr('data-url') || $('#om-share-input').val() || '');
            if (!url) return;
            if (navigator.clipboard && navigator.clipboard.writeText) {
                navigator.clipboard.writeText(url).then(function () {
                    AppAjax.showAlert('Open Menu link copied! Ready to share.', 'success');
                });
            } else {
                var input = document.getElementById('om-share-input');
                if (input) {
                    input.select();
                    document.execCommand('copy');
                }
                AppAjax.showAlert(url, 'info', { title: 'Open Menu Link' });
            }
        });
    });
})(jQuery);

