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
            $('#brand-enable-receipt-print').prop('checked', b.enableCustomerReceiptPrint !== false);
            $('#brand-google-review-url').val(b.googleReviewUrl || '');
            syncGoogleReviewPreview();
        });
    }

    function isSafeHttpsUrl(val) {
        if (!val) return false;
        try {
            var u = new URL(val);
            return u.protocol === 'https:' && !!u.hostname;
        } catch (_) {
            return false;
        }
    }

    function syncGoogleReviewPreview() {
        var val = ($('#brand-google-review-url').val() || '').trim();
        var $btn = $('#btn-test-google-review');
        if (isSafeHttpsUrl(val)) {
            $btn.attr('href', val).removeClass('disabled').attr('aria-disabled', 'false');
        } else {
            $btn.attr('href', '#').addClass('disabled').attr('aria-disabled', 'true');
        }
    }

    function initLocationAutocomplete() {
        var isSuperAdmin = $('#profile-page-config').data('super-admin') === true;
        if (!isSuperAdmin) return;

        var $city = $('#brand-city');
        var $state = $('#brand-state');
        var $postal = $('#brand-postal');
        var $cityMenu = $('#city-suggestions');
        var $stateMenu = $('#state-suggestions');
        var $pinStatus = $('#postal-lookup-status');

        var cityTimer = null;
        var stateTimer = null;
        var pinTimer = null;
        var lastLookedUpPin = '';
        var cityReqSeq = 0;
        var stateReqSeq = 0;
        var pinReqSeq = 0;

        function closeMenu($menu) {
            $menu.addClass('d-none').empty();
        }

        function setPinStatus(text, cssClass) {
            $pinStatus
                .removeClass('text-success text-danger text-muted text-teal')
                .addClass(cssClass || 'text-muted')
                .html(text || '');
        }

        function bindMenuKeys($input, $menu, onSelect) {
            $input.on('keydown', function (e) {
                if ($menu.hasClass('d-none')) return;
                var $items = $menu.find('.loc-ac-item');
                if (!$items.length) return;
                var idx = $items.index($items.filter('.active'));

                if (e.key === 'ArrowDown') {
                    e.preventDefault();
                    $items.removeClass('active');
                    $items.eq((idx + 1) % $items.length).addClass('active');
                } else if (e.key === 'ArrowUp') {
                    e.preventDefault();
                    $items.removeClass('active');
                    $items.eq(idx <= 0 ? $items.length - 1 : idx - 1).addClass('active');
                } else if (e.key === 'Enter' && idx >= 0) {
                    e.preventDefault();
                    onSelect($items.eq(idx));
                } else if (e.key === 'Escape') {
                    closeMenu($menu);
                }
            });
        }

        function selectCity($item) {
            var c = $item.attr('data-city') || '';
            var s = $item.attr('data-state') || '';
            var p = $item.attr('data-pin') || '';
            if (c) $city.val(c);
            if (s) $state.val(s);
            if (p) {
                $postal.val(p);
                lastLookedUpPin = p;
                setPinStatus('<i class="fa-solid fa-circle-check me-1"></i>Updated PIN: <strong>' + AppAjax.escapeHtml(p) + '</strong> (' + AppAjax.escapeHtml(c + ', ' + s) + ', editable)', 'text-success');
            }
            closeMenu($cityMenu);
        }

        var cityAutoPinSeq = 0;
        var cityAtFocus = '';
        var stateAtFocus = '';
        $city.on('focus', function () { cityAtFocus = ($city.val() || '').trim(); });
        $state.on('focus', function () { stateAtFocus = ($state.val() || '').trim(); });

        function syncPostalFromCityAndState(forceCheck) {
            var c = ($city.val() || '').trim();
            var s = ($state.val() || '').trim();
            if (c.length < 2) return;
            if (!forceCheck && c.toLowerCase() === cityAtFocus.toLowerCase() && s.toLowerCase() === stateAtFocus.toLowerCase()) {
                return;
            }

            var seq = ++cityAutoPinSeq;
            AppAjax.postJson('/Account/SuggestCities', { query: c }, { silent: true }).done(function (res) {
                if (seq !== cityAutoPinSeq) return;
                var list = (res && res.success && Array.isArray(res.data)) ? res.data : [];
                if (!list.length) return;

                // Prefer exact city + state match, then exact city match
                var match = list.find(function (item) {
                    return item.postalCode
                        && item.city.toLowerCase() === c.toLowerCase()
                        && (!s || item.state.toLowerCase() === s.toLowerCase());
                }) || list.find(function (item) {
                    return item.postalCode && item.city.toLowerCase() === c.toLowerCase();
                });

                if (match && match.postalCode && $postal.val().trim() !== match.postalCode) {
                    $postal.val(match.postalCode);
                    lastLookedUpPin = match.postalCode;
                    cityAtFocus = c;
                    stateAtFocus = s || match.state;
                    if (!s && match.state) $state.val(match.state);
                    setPinStatus('<i class="fa-solid fa-circle-check me-1"></i>Updated PIN: <strong>' + AppAjax.escapeHtml(match.postalCode) + '</strong> for ' + AppAjax.escapeHtml(match.city + ', ' + match.state) + ' (editable)', 'text-success');
                }
            });
        }

        function selectState($item) {
            var s = $item.attr('data-state') || '';
            if (s) $state.val(s);
            closeMenu($stateMenu);
        }

        bindMenuKeys($city, $cityMenu, selectCity);
        bindMenuKeys($state, $stateMenu, selectState);

        $cityMenu.on('mousedown', '.loc-ac-item', function (e) {
            e.preventDefault();
            selectCity($(this));
        });

        $stateMenu.on('mousedown', '.loc-ac-item', function (e) {
            e.preventDefault();
            selectState($(this));
        });

        $city.on('input', function () {
            var q = ($city.val() || '').trim();
            if (cityTimer) window.clearTimeout(cityTimer);
            if (q.length < 2) {
                closeMenu($cityMenu);
                return;
            }
            cityTimer = window.setTimeout(function () {
                var seq = ++cityReqSeq;
                $cityMenu.html('<div class="loc-ac-empty"><span class="spinner-border spinner-border-sm me-1 text-teal" aria-hidden="true"></span>Searching cities...</div>').removeClass('d-none');
                AppAjax.postJson('/Account/SuggestCities', { query: q }, { silent: true }).done(function (res) {
                    if (seq !== cityReqSeq) return;
                    var list = (res && res.success && Array.isArray(res.data)) ? res.data : [];
                    if (!list.length) {
                        $cityMenu.html('<div class="loc-ac-empty">No API match — you can keep typing manually.</div>');
                        return;
                    }
                    var html = list.map(function (item) {
                        var meta = item.state + (item.postalCode ? ' • ' + item.postalCode : '');
                        return '<button type="button" class="loc-ac-item" role="option" data-city="' + AppAjax.escapeHtml(item.city) + '" data-state="' + AppAjax.escapeHtml(item.state) + '" data-pin="' + AppAjax.escapeHtml(item.postalCode || '') + '">' +
                            '<span class="fw-semibold">' + AppAjax.escapeHtml(item.city) + '</span>' +
                            '<span class="loc-ac-meta">' + AppAjax.escapeHtml(meta) + '</span>' +
                        '</button>';
                    }).join('');
                    $cityMenu.html(html).removeClass('d-none');
                }).fail(function () {
                    if (seq !== cityReqSeq) return;
                    closeMenu($cityMenu);
                });
            }, 300);
        });

        function fetchStates(query) {
            var seq = ++stateReqSeq;
            AppAjax.postJson('/Account/SuggestStates', { query: query }, { silent: true }).done(function (res) {
                if (seq !== stateReqSeq) return;
                var list = (res && res.success && Array.isArray(res.data)) ? res.data : [];
                if (!list.length) {
                    $stateMenu.html('<div class="loc-ac-empty">No match — you can keep typing manually.</div>').removeClass('d-none');
                    return;
                }
                var html = list.map(function (st) {
                    return '<button type="button" class="loc-ac-item" role="option" data-state="' + AppAjax.escapeHtml(st) + '">' +
                        '<span class="fw-semibold">' + AppAjax.escapeHtml(st) + '</span>' +
                    '</button>';
                }).join('');
                $stateMenu.html(html).removeClass('d-none');
            }).fail(function () {
                if (seq !== stateReqSeq) return;
                closeMenu($stateMenu);
            });
        }

        $state.on('focus', function () {
            fetchStates(($state.val() || '').trim());
        });

        $state.on('input', function () {
            var q = ($state.val() || '').trim();
            if (stateTimer) window.clearTimeout(stateTimer);
            stateTimer = window.setTimeout(function () {
                fetchStates(q);
            }, 180);
        });

        $postal.on('input', function () {
            var digits = ($postal.val() || '').replace(/\D/g, '');
            if (pinTimer) window.clearTimeout(pinTimer);

            if (digits.length < 6) {
                lastLookedUpPin = '';
                setPinStatus('', 'text-muted');
                return;
            }
            if (digits.length !== 6 || digits === lastLookedUpPin) return;

            pinTimer = window.setTimeout(function () {
                var seq = ++pinReqSeq;
                lastLookedUpPin = digits;
                setPinStatus('<span class="spinner-border spinner-border-sm me-1 text-teal" aria-hidden="true"></span>Looking up PIN ' + AppAjax.escapeHtml(digits) + '...', 'text-teal');
                AppAjax.postJson('/Account/LookupPincode', { postalCode: digits }, { silent: true }).done(function (res) {
                    if (seq !== pinReqSeq) return;
                    if (res && res.success && res.data && (res.data.city || res.data.state)) {
                        if (res.data.city) $city.val(res.data.city);
                        if (res.data.state) $state.val(res.data.state);
                        var info = [res.data.city, res.data.state].filter(Boolean).join(', ');
                        if (res.data.isApproximate && res.data.matchedPostalCode) {
                            setPinStatus('<i class="fa-solid fa-circle-info me-1"></i>Exact PIN ' + AppAjax.escapeHtml(digits) + ' not in API — matched nearby PIN ' + AppAjax.escapeHtml(res.data.matchedPostalCode) + ': <strong>' + AppAjax.escapeHtml(info) + '</strong> (editable)', 'text-muted');
                        } else {
                            setPinStatus('<i class="fa-solid fa-circle-check me-1"></i>Filled: ' + AppAjax.escapeHtml(info) + ' (editable)', 'text-success');
                        }
                    } else {
                        setPinStatus('<i class="fa-solid fa-circle-info me-1"></i>' + AppAjax.escapeHtml((res && res.message) || 'PIN not found — enter manually.'), 'text-danger');
                    }
                }).fail(function () {
                    if (seq !== pinReqSeq) return;
                    setPinStatus('<i class="fa-solid fa-circle-info me-1"></i>Lookup unavailable — enter City &amp; State manually.', 'text-muted');
                });
            }, 250);
        });

        $city.on('blur', function () {
            window.setTimeout(function () {
                closeMenu($cityMenu);
                syncPostalFromCityAndState();
            }, 180);
        });
        $state.on('blur', function () {
            window.setTimeout(function () {
                closeMenu($stateMenu);
            }, 160);
        });
        $state.on('change', function () {
            syncPostalFromCityAndState();
        });
    }

    $(function () {
        loadProfile();
        loadBranding();
        initLocationAutocomplete();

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

        var refreshProfPwdChecklist = AppAjax.bindPasswordChecklist('#pwd-new', '#prof-pwd-checklist');

        $('#password-form').on('submit', function (e) {
            e.preventDefault();
            var next = $('#pwd-new').val();
            var confirm = $('#pwd-confirm').val();
            var pwdCheck = AppAjax.validatePassword(next);
            if (!pwdCheck.isValid) {
                AppAjax.showAlert(pwdCheck.error, 'warning', { title: 'Weak Password' });
                $('#pwd-new').trigger('focus');
                return;
            }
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
                    refreshProfPwdChecklist();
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

        $('#brand-google-review-url').on('input change', syncGoogleReviewPreview);

        $('#branding-form').on('submit', function (e) {
            e.preventDefault();
            if ($('#profile-page-config').data('super-admin') !== true) return;
            var reviewUrl = ($('#brand-google-review-url').val() || '').trim();
            if (reviewUrl && !isSafeHttpsUrl(reviewUrl)) {
                AppAjax.showAlert('Google Maps Review Link must start with https:// (for example, https://g.page/r/... or https://maps.app.goo.gl/...).', 'warning', { title: 'Invalid Review Link' });
                $('#brand-google-review-url').trigger('focus');
                return;
            }
            AppAjax.postJson('/Account/UpdateBranding', {
                name: '',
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
                showPrepTime: $('#brand-show-prep-time').is(':checked'),
                enableCustomerReceiptPrint: $('#brand-enable-receipt-print').is(':checked'),
                googleReviewUrl: reviewUrl || null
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

