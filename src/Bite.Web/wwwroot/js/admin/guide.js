(function ($) {
    'use strict';

    var steps = [
        {
            actor: 'Your Team (One-Time Setup)',
            icon: 'fa-qrcode',
            title: '1. Print & Place Your Table QR Cards',
            ctaText: 'Open Tables & QR',
            ctaUrl: '/Tables/Index',
            summary: 'Add every dining table in your restaurant, print each table\'s unique card, and place it on the right table.',
            tips: [
                'Go to Tables & QR Codes and tap Add Table (for example: T01, Patio 4).',
                'Tap Print QR to print a neat standee card, or PNG to save the image for a designer.',
                'Double-check that card T01 goes on Table 1 so food always reaches the right guests!'
            ]
        },
        {
            actor: 'Your Guest',
            icon: 'fa-camera',
            title: '2. Guest Scans the Card With Their Phone',
            ctaText: 'See Table Cards',
            ctaUrl: '/Tables/Index',
            summary: 'Guests open their phone camera, point at the QR card, and tap the link. No app download or login is needed.',
            tips: [
                'Your restaurant logo, name, and their exact table number appear automatically.',
                'If someone scans an old replaced card, the screen politely asks them to use the current table card.'
            ]
        },
        {
            actor: 'Your Guest',
            icon: 'fa-utensils',
            title: '3. Guest Browses Menu & Picks Dishes',
            ctaText: 'Manage Menu Items',
            ctaUrl: '/FoodItems/Index',
            summary: 'Guests browse categories, filter Veg / Non-Veg / Vegan dishes, search by name, and add items to their cart.',
            tips: [
                'Mark unavailable items as Sold Out so guests never order something you ran out of.',
                'Add clear appetizing photos and short descriptions to help guests decide faster.',
                'Guests see live prices, quantity totals, and tax clearly before placing the order.'
            ]
        },
        {
            actor: 'Your Guest',
            icon: 'fa-user-check',
            title: '4. Guest Enters Details & Submits Directly',
            ctaText: 'Open User Guide',
            ctaUrl: '/Guide/Index',
            summary: 'Ordering is fast and frictionless — guests enter their name and mobile number (email and cooking notes are optional) and tap Place Order right away.',
            tips: [
                'Full name and mobile number are required so staff can identify the order easily.',
                'No SMS wait or OTP code needed for guests placing table orders.',
                'Kitchen alerts pop up immediately with the table number and all chosen items.'
            ]
        },
        {
            actor: 'Automatic Confirmation',
            icon: 'fa-circle-check',
            title: '5. Order Is Saved & Receipt Appears',
            ctaText: 'View Live Orders',
            ctaUrl: '/Orders/Index',
            summary: 'Once submitted, the guest immediately gets an order number receipt showing their table, dishes, total, and current status — plus an optional Print Receipt button.',
            tips: [
                'The cart clears automatically so the guest won\'t accidentally submit twice.',
                'If enabled in My Profile (SuperAdmin), guests can tap Print Receipt to save or print their full bill with restaurant GST & address details.',
                'Guests can tap Order More Items anytime if they want extra drinks or dessert.'
            ]
        },
        {
            actor: 'Front Desk / Kitchen',
            icon: 'fa-bell',
            title: '6. New Order Pops Up Automatically',
            ctaText: 'Open Live Orders',
            ctaUrl: '/Orders/Index',
            summary: 'You don\'t need to keep reloading the browser! New orders appear automatically on Live Orders and Dashboard, and a sticky Refresh button is always within reach.',
            tips: [
                'Tap the sticky Refresh button anytime when multiple staff members are updating orders.',
                'Every order clearly shows Table Number, Guest Name, Phone, Dishes, Special Notes, and Total.'
            ]
        },
        {
            actor: 'Kitchen & Serving Staff',
            icon: 'fa-fire-burner',
            title: '7. Accept, Cook, Mark Ready & Serve',
            ctaText: 'Manage Orders',
            ctaUrl: '/Orders/Index',
            summary: 'Tap the fixed-position buttons on each order card as work moves along: Start → Start Preparing → Mark Ready → Served.',
            tips: [
                'Action buttons stay locked in the exact same spot on every status so kitchen staff never miss-tap during rush hour.',
                'If an order must be cancelled, tap Cancel and type a short reason for your records.',
                'Open Details on any order to view the full timeline of who updated what and when.'
            ]
        },
        {
            actor: 'Manager / Owner',
            icon: 'fa-chart-column',
            title: '8. Check Sales, Reports & Team Activity',
            ctaText: 'Open Reports',
            ctaUrl: '/Reports/Index',
            summary: 'Review today\'s charts on the Dashboard, download Excel/PDF/CSV business reports, and review staff activity in Audit Logs.',
            tips: [
                'Finished sales and cancelled orders are always separated so your totals are crystal clear.',
                'Pick from 10 ready-made reports (Daily, Monthly, Yearly, Best-Selling Dishes, Table Sales, and more).'
            ]
        }
    ];

    var currentIndex = 0;

    function renderStep(index) {
        currentIndex = Math.max(0, Math.min(steps.length - 1, index));
        var s = steps[currentIndex];

        $('.flow-step').each(function () {
            var idx = Number($(this).data('step'));
            $(this)
                .toggleClass('active', idx === currentIndex)
                .toggleClass('completed', idx < currentIndex)
                .attr('aria-selected', String(idx === currentIndex));
        });

        var pct = ((currentIndex + 1) / steps.length) * 100;
        $('#flow-progress-bar').css('width', pct + '%');
        $('#flow-progress-wrap').attr('aria-valuenow', currentIndex + 1);
        $('#flow-progress-label').text('Step ' + (currentIndex + 1) + ' of ' + steps.length);

        $('#fd-actor').text(s.actor);
        $('#fd-title').text(s.title);
        $('#fd-summary').text(s.summary);
        $('#fd-icon').attr('class', 'fa-solid ' + s.icon);
        $('#fd-cta').text(s.ctaText).attr('href', s.ctaUrl);
        $('#fd-tips-list').html(s.tips.map(function (t) { return '<li>' + AppAjax.escapeHtml(t) + '</li>'; }).join(''));

        $('#btn-prev-step').prop('disabled', currentIndex === 0);
        $('#btn-next-step').prop('disabled', currentIndex === steps.length - 1);
    }

    function renderAllStepsForPrint() {
        var $target = $('#guide-print-all-steps');
        if (!$target.length) return;
        var html = steps.map(function (s, idx) {
            var tipsHtml = s.tips.map(function (t) {
                return '<li>' + AppAjax.escapeHtml(t) + '</li>';
            }).join('');
            return '<div class="gp-step-card">' +
                '<div class="gp-step-head">' +
                '<span class="gp-step-num">' + (idx + 1) + '</span>' +
                '<div>' +
                '<div class="gp-step-actor">' + AppAjax.escapeHtml(s.actor) + '</div>' +
                '<div class="gp-step-title">' + AppAjax.escapeHtml(s.title) + '</div>' +
                '</div></div>' +
                '<p class="gp-step-summary">' + AppAjax.escapeHtml(s.summary) + '</p>' +
                '<ul class="gp-step-tips">' + tipsHtml + '</ul>' +
                '</div>';
        }).join('');
        $target.html(html);
    }

    $(function () {
        renderStep(0);
        renderAllStepsForPrint();
        $('.flow-step').on('click', function () { renderStep(Number($(this).data('step'))); });
        $('#btn-prev-step').on('click', function () { renderStep(currentIndex - 1); });
        $('#btn-next-step').on('click', function () { renderStep(currentIndex + 1); });
        $('#btn-print-guide').on('click', function () { window.print(); });

        $('#guide-search').on('input', function () {
            var q = ($(this).val() || '').trim().toLowerCase();
            $('.guide-searchable').each(function () {
                var $el = $(this);
                var hay = (String($el.data('keywords') || '') + ' ' + $el.text()).toLowerCase();
                $el.toggleClass('d-none', q.length > 0 && hay.indexOf(q) === -1);
            });
        });
    });
})(jQuery);
