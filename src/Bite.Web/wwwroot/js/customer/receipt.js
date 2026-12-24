(function () {
    'use strict';
    var btn = document.getElementById('btn-print-receipt');
    if (btn) {
        btn.addEventListener('click', function () {
            window.print();
        });
    }
})();

