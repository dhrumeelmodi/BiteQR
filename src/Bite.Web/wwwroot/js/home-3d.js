/* ==========================================================================
   Bite — Light-Mode Interactive Round 3D QR Dining Medallion
   100% offline Three.js WebGL (zero external textures/CDNs, strict CSP safe).
   Renders a sculpted round double-sided porcelain & brushed-brass QR Dining
   Plate / Smart Coaster rotating smoothly like a luxury turntable, framed by
   concentric spinning orbital rings, a miniature dining cloche dome, teal &
   gold order-sync pearls, and soft warm studio lighting!
   ========================================================================== */
(function () {
    'use strict';

    var prefersReduced = window.matchMedia && window.matchMedia('(prefers-reduced-motion: reduce)').matches;
    var isTouch = window.matchMedia && window.matchMedia('(pointer: coarse)').matches;
    var isMobile = window.innerWidth < 768;

    /* 1. Soft Daylight Cursor Glow & Scrolled Navbar */
    var cursorGlow = document.getElementById('w3-cursor-glow');
    if (cursorGlow && !isTouch && !prefersReduced) {
        var gx = window.innerWidth * 0.65, gy = window.innerHeight * 0.35, tx = gx, ty = gy;
        window.addEventListener('pointermove', function (e) { tx = e.clientX; ty = e.clientY; }, { passive: true });
        (function tickGlow() {
            gx += (tx - gx) * 0.08;
            gy += (ty - gy) * 0.08;
            cursorGlow.style.transform = 'translate3d(' + (gx - 240) + 'px,' + (gy - 240) + 'px,0)';
            window.requestAnimationFrame(tickGlow);
        })();
    } else if (cursorGlow) {
        cursorGlow.style.display = 'none';
    }

    var nav = document.getElementById('w3-nav');
    var progressBar = document.getElementById('w3-scroll-progress-bar');
    if (nav || progressBar) {
        var onScrollNav = function () {
            var y = window.scrollY || 0;
            if (nav) nav.classList.toggle('is-scrolled', y > 24);
            if (progressBar) {
                var max = Math.max(1, document.documentElement.scrollHeight - window.innerHeight);
                progressBar.style.transform = 'scaleX(' + Math.max(0, Math.min(1, y / max)) + ')';
            }
        };
        window.addEventListener('scroll', onScrollNav, { passive: true });
        window.addEventListener('resize', onScrollNav, { passive: true });
        onScrollNav();
    }

    // Auto-scroll long restaurant/cafe name smoothly right-to-left only when it overflows on narrow screens
    var brandViewport = document.getElementById('w3-brand-viewport');
    var brandTrack = document.getElementById('w3-brand-track');
    if (brandViewport && brandTrack && !prefersReduced) {
        var updateBrandMarquee = function () {
            var firstSpan = brandTrack.querySelector('.w3-brand-name');
            if (!firstSpan) return;
            brandViewport.classList.remove('is-marquee');
            var needsScroll = firstSpan.scrollWidth > brandViewport.clientWidth + 2;
            brandViewport.classList.toggle('is-marquee', needsScroll);
        };
        if (document.fonts && document.fonts.ready) {
            document.fonts.ready.then(updateBrandMarquee);
        } else {
            updateBrandMarquee();
        }
        window.addEventListener('resize', updateBrandMarquee);
        updateBrandMarquee();
    }

    var navToggle = document.getElementById('w3-nav-toggle');
    var navDrawer = document.getElementById('w3-mobile-drawer');
    if (navToggle && navDrawer) {
        navToggle.addEventListener('click', function () {
            var open = navDrawer.classList.toggle('is-open');
            navToggle.setAttribute('aria-expanded', open ? 'true' : 'false');
            navDrawer.setAttribute('aria-hidden', open ? 'false' : 'true');
            if (open) navDrawer.removeAttribute('inert');
            else navDrawer.setAttribute('inert', '');
        });
        navDrawer.querySelectorAll('a').forEach(function (link) {
            link.addEventListener('click', function () {
                navDrawer.classList.remove('is-open');
                navToggle.setAttribute('aria-expanded', 'false');
                navDrawer.setAttribute('aria-hidden', 'true');
                navDrawer.setAttribute('inert', '');
            });
        });
    }

    /* 2. Scroll Reveal */
    var revealEls = document.querySelectorAll('[data-reveal]');
    if (revealEls.length) {
        if (prefersReduced || !('IntersectionObserver' in window)) {
            revealEls.forEach(function (el) { el.classList.add('is-in'); });
        } else {
            var io = new IntersectionObserver(function (entries) {
                entries.forEach(function (entry) {
                    if (entry.isIntersecting) {
                        entry.target.classList.add('is-in');
                        io.unobserve(entry.target);
                    }
                });
            }, { threshold: 0.14, rootMargin: '0px 0px -40px 0px' });
            revealEls.forEach(function (el) { io.observe(el); });
        }
    }

    /* 3. Bento Spotlight & Subtle 3D Card Tilt */
    document.querySelectorAll('.w3-bento-card').forEach(function (card) {
        card.addEventListener('pointermove', function (e) {
            var rect = card.getBoundingClientRect();
            card.style.setProperty('--mx', (e.clientX - rect.left) + 'px');
            card.style.setProperty('--my', (e.clientY - rect.top) + 'px');
        }, { passive: true });
    });
    if (!isTouch && !prefersReduced) {
        document.querySelectorAll('.w3-tilt').forEach(function (el) {
            el.addEventListener('pointermove', function (e) {
                var r = el.getBoundingClientRect();
                var px = (e.clientX - r.left) / r.width - 0.5;
                var py = (e.clientY - r.top) / r.height - 0.5;
                el.style.transform = 'perspective(960px) rotateY(' + (px * 8.5) + 'deg) rotateX(' + (-py * 7) + 'deg) translateY(-5px)';
            }, { passive: true });
            el.addEventListener('pointerleave', function () { el.style.transform = ''; });
        });
        document.querySelectorAll('.w3-tilt-soft').forEach(function (el) {
            el.addEventListener('pointermove', function (e) {
                var r = el.getBoundingClientRect();
                var px = (e.clientX - r.left) / r.width - 0.5;
                var py = (e.clientY - r.top) / r.height - 0.5;
                el.style.transform = 'perspective(1200px) rotateY(' + (px * 3.2) + 'deg) rotateX(' + (-py * 2.4) + 'deg)';
            }, { passive: true });
            el.addEventListener('pointerleave', function () { el.style.transform = ''; });
        });
    }

    /* 4. Procedural Round QR Dining Medallion Canvas Texture (100% offline) */
    function roundRect(ctx, x, y, w, h, r) {
        ctx.beginPath();
        ctx.moveTo(x + r, y);
        ctx.lineTo(x + w - r, y);
        ctx.quadraticCurveTo(x + w, y, x + w, y + r);
        ctx.lineTo(x + w, y + h - r);
        ctx.quadraticCurveTo(x + w, y + h, x + w - r, y + h);
        ctx.lineTo(x + r, y + h);
        ctx.quadraticCurveTo(x, y + h, x, y + h - r);
        ctx.lineTo(x, y + r);
        ctx.quadraticCurveTo(x, y, x + r, y);
        ctx.closePath();
    }

    function drawArcText(ctx, text, cx, cy, radius, startAngle, endAngle, flip) {
        var len = text.length;
        if (!len) return;
        var total = endAngle - startAngle;
        var step = len > 1 ? total / (len - 1) : 0;
        ctx.save();
        for (var i = 0; i < len; i++) {
            var angle = flip ? endAngle - i * step : startAngle + i * step;
            ctx.save();
            ctx.translate(cx + Math.cos(angle) * radius, cy + Math.sin(angle) * radius);
            ctx.rotate(angle + (flip ? -Math.PI / 2 : Math.PI / 2));
            ctx.fillText(text[i], 0, 0);
            ctx.restore();
        }
        ctx.restore();
    }

    function createRoundDiscTexture(THREE, isBack) {
        var size = 768;
        var cx = size / 2, cy = size / 2;
        var c = document.createElement('canvas');
        c.width = size; c.height = size;
        var ctx = c.getContext('2d');

        // Soft warm porcelain radial base
        var bg = ctx.createRadialGradient(cx - 60, cy - 80, 30, cx, cy, 384);
        bg.addColorStop(0, '#FFFFFF');
        bg.addColorStop(0.68, '#FAF7F0');
        bg.addColorStop(0.92, '#EFEAE0');
        bg.addColorStop(1, '#E2DACB');
        ctx.fillStyle = bg;
        ctx.fillRect(0, 0, size, size);

        // Outer hospitality teal band ring
        ctx.save();
        ctx.beginPath();
        ctx.arc(cx, cy, 344, 0, Math.PI * 2);
        ctx.arc(cx, cy, 276, 0, Math.PI * 2, true);
        var bandGrad = ctx.createLinearGradient(0, 0, size, size);
        bandGrad.addColorStop(0, '#0F9B8E');
        bandGrad.addColorStop(0.5, '#0B6E66');
        bandGrad.addColorStop(1, '#074C46');
        ctx.fillStyle = bandGrad;
        ctx.fill();
        ctx.restore();

        // Thin saffron-gold inlaid pinstripes flanking the teal ring
        ctx.strokeStyle = '#E8A33D';
        ctx.lineWidth = 6;
        ctx.beginPath(); ctx.arc(cx, cy, 348, 0, Math.PI * 2); ctx.stroke();
        ctx.beginPath(); ctx.arc(cx, cy, 272, 0, Math.PI * 2); ctx.stroke();

        // Subtle radial dial ticks inside the inner bevel
        ctx.strokeStyle = 'rgba(11, 110, 102, 0.22)';
        ctx.lineWidth = 3;
        for (var k = 0; k < 48; k++) {
            var a = (k / 48) * Math.PI * 2;
            var r0 = k % 4 === 0 ? 244 : 252;
            var r1 = 264;
            ctx.beginPath();
            ctx.moveTo(cx + Math.cos(a) * r0, cy + Math.sin(a) * r0);
            ctx.lineTo(cx + Math.cos(a) * r1, cy + Math.sin(a) * r1);
            ctx.stroke();
        }

        // Top & bottom curved typography on the teal ring (dynamic cafe name from appsettings)
        var rawBrand = (stage && stage.getAttribute('data-brand-name')) ? stage.getAttribute('data-brand-name').trim() : 'Bite';
        var brandUpper = rawBrand.toUpperCase();
        var topLabel = isBack ? (brandUpper.length > 18 ? brandUpper.slice(0, 18) : brandUpper) : (brandUpper.length > 16 ? brandUpper : (brandUpper + ' • SCAN'));
        var bottomLabel = isBack ? 'NO APP REQUIRED' : 'TABLE T01 • ORDER';
        ctx.fillStyle = '#FFFFFF';
        ctx.font = (topLabel.length > 18 ? '700 22px' : '700 26px') + ' "Space Grotesk", "Outfit", sans-serif';
        ctx.textAlign = 'center';
        ctx.textBaseline = 'middle';
        drawArcText(ctx, topLabel, cx, cy, 310, -Math.PI * 0.86, -Math.PI * 0.14, false);
        ctx.fillStyle = '#FFE3A8';
        ctx.font = '700 23px "JetBrains Mono", monospace';
        drawArcText(ctx, bottomLabel, cx, cy, 310, Math.PI * 0.20, Math.PI * 0.80, true);

        // Two gold diamond dots separating top and bottom arcs
        ctx.fillStyle = '#F5C166';
        [0, Math.PI].forEach(function (da) {
            ctx.save();
            ctx.translate(cx + Math.cos(da) * 310, cy + Math.sin(da) * 310);
            ctx.rotate(Math.PI / 4);
            ctx.fillRect(-8, -8, 16, 16);
            ctx.restore();
        });

        // Inner circular ivory well shadow + white QR pedestal
        ctx.fillStyle = '#FFFFFF';
        ctx.shadowColor = 'rgba(11, 45, 42, 0.14)';
        ctx.shadowBlur = 18;
        ctx.beginPath(); ctx.arc(cx, cy, 232, 0, Math.PI * 2); ctx.fill();
        ctx.shadowBlur = 0;

        // Soft QR card mat inside the circular well
        var qBox = 286;
        var qx = cx - qBox / 2;
        var qy = cy - qBox / 2;
        ctx.fillStyle = '#F7F5EF';
        roundRect(ctx, qx - 16, qy - 16, qBox + 32, qBox + 32, 28);
        ctx.fill();
        ctx.strokeStyle = 'rgba(11, 110, 102, 0.24)';
        ctx.lineWidth = 3;
        ctx.stroke();

        ctx.fillStyle = '#FFFFFF';
        roundRect(ctx, qx - 6, qy - 6, qBox + 12, qBox + 12, 18);
        ctx.fill();

        // Crisp QR matrix pattern (deterministic, clean contrast)
        var grid = 21;
        var cell = Math.floor(qBox / grid);
        var ox = Math.floor(cx - (grid * cell) / 2);
        var oy = Math.floor(cy - (grid * cell) / 2);

        function drawFinder(gx, gy) {
            ctx.fillStyle = '#0B6E66';
            roundRect(ctx, ox + gx * cell, oy + gy * cell, 7 * cell, 7 * cell, 10);
            ctx.fill();
            ctx.fillStyle = '#FFFFFF';
            roundRect(ctx, ox + (gx + 1) * cell, oy + (gy + 1) * cell, 5 * cell, 5 * cell, 6);
            ctx.fill();
            ctx.fillStyle = '#0F1A18';
            roundRect(ctx, ox + (gx + 2) * cell, oy + (gy + 2) * cell, 3 * cell, 3 * cell, 4);
            ctx.fill();
        }

        ctx.fillStyle = '#0F1A18';
        for (var r = 0; r < grid; r++) {
            for (var col = 0; col < grid; col++) {
                var inTL = r < 8 && col < 8;
                var inTR = r < 8 && col >= grid - 8;
                var inBL = r >= grid - 8 && col < 8;
                var inCenter = r >= 8 && r <= 12 && col >= 8 && col <= 12;
                if (inTL || inTR || inBL || inCenter) continue;
                var seed = (r * 37 + col * 19 + (isBack ? 9 : 3)) % 11;
                if (seed === 0 || seed === 2 || seed === 3 || seed === 5 || seed === 8) {
                    ctx.beginPath();
                    ctx.arc(ox + col * cell + cell / 2, oy + r * cell + cell / 2, cell * 0.40, 0, Math.PI * 2);
                    ctx.fill();
                }
            }
        }
        drawFinder(0, 0);
        drawFinder(grid - 7, 0);
        drawFinder(0, grid - 7);

        // Center round Bite seal emblem inside the QR matrix
        ctx.fillStyle = '#FFFFFF';
        ctx.beginPath(); ctx.arc(cx, cy, 34, 0, Math.PI * 2); ctx.fill();
        ctx.fillStyle = '#0B6E66';
        ctx.beginPath(); ctx.arc(cx, cy, 26, 0, Math.PI * 2); ctx.fill();
        ctx.fillStyle = '#F5B84B';
        ctx.beginPath(); ctx.arc(cx, cy, 11, 0, Math.PI * 2); ctx.fill();

        var tex = new THREE.CanvasTexture(c);
        tex.anisotropy = 4;
        tex.encoding = THREE.sRGBEncoding;
        return tex;
    }

    /* 5. Build Three.js Scene — Round Spinning QR Dining Medallion */
    var stage = document.getElementById('w3-canvas-wrap');
    var canvas = document.getElementById('w3-hero-canvas');
    var fallback = document.getElementById('w3-3d-fallback');

    if (!stage || !canvas || typeof window.THREE === 'undefined') {
        if (fallback) fallback.classList.remove('d-none');
        if (canvas) canvas.style.display = 'none';
        return;
    }

    var THREE = window.THREE;
    var renderer;
    try {
        renderer = new THREE.WebGLRenderer({ canvas: canvas, alpha: true, antialias: true, powerPreference: 'high-performance' });
    } catch (_) {
        if (fallback) fallback.classList.remove('d-none');
        canvas.style.display = 'none';
        return;
    }

    renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, isMobile ? 1.5 : 2));
    renderer.outputEncoding = THREE.sRGBEncoding;
    renderer.toneMapping = THREE.ACESFilmicToneMapping;
    renderer.toneMappingExposure = 1.08;

    var scene = new THREE.Scene();
    var camera = new THREE.PerspectiveCamera(36, 1, 0.1, 100);
    camera.position.set(0, 0.35, 7.2);

    // Bright warm studio lighting tailored for the alabaster canvas
    scene.add(new THREE.AmbientLight(0xfffaf0, 0.88));
    scene.add(new THREE.HemisphereLight(0xffffff, 0xe8dfd0, 0.92));

    var keyLight = new THREE.DirectionalLight(0xffffff, 1.08);
    keyLight.position.set(4.5, 6.2, 5.8);
    scene.add(keyLight);

    var tealRim = new THREE.PointLight(0x16b8a8, 1.25, 16);
    tealRim.position.set(-4.2, 2.2, 3.0);
    scene.add(tealRim);

    var goldRim = new THREE.PointLight(0xf0b24b, 1.15, 16);
    goldRim.position.set(4.2, -1.5, 2.8);
    scene.add(goldRim);

    // Master rotating round centerpiece group
    var wheel = new THREE.Group();
    scene.add(wheel);

    // Soft floating floor contact shadow disc
    var shCanvas = document.createElement('canvas');
    shCanvas.width = 256; shCanvas.height = 256;
    var sctx = shCanvas.getContext('2d');
    var sGrad = sctx.createRadialGradient(128, 128, 10, 128, 128, 122);
    sGrad.addColorStop(0, 'rgba(11, 45, 42, 0.22)');
    sGrad.addColorStop(0.58, 'rgba(11, 45, 42, 0.08)');
    sGrad.addColorStop(1, 'rgba(11, 45, 42, 0)');
    sctx.fillStyle = sGrad;
    sctx.fillRect(0, 0, 256, 256);
    var shadowPlane = new THREE.Mesh(
        new THREE.PlaneGeometry(4.4, 4.4),
        new THREE.MeshBasicMaterial({ map: new THREE.CanvasTexture(shCanvas), transparent: true, depthWrite: false })
    );
    shadowPlane.rotation.x = -Math.PI / 2;
    shadowPlane.position.y = -2.18;
    scene.add(shadowPlane);

    // Shared luxury hospitality materials
    var tealMetal = new THREE.MeshStandardMaterial({ color: 0x0b6e66, metalness: 0.72, roughness: 0.22 });
    var brassMat = new THREE.MeshStandardMaterial({ color: 0xdfa33e, metalness: 0.88, roughness: 0.20 });
    var porcelainEdge = new THREE.MeshPhysicalMaterial({
        color: 0xfbf8f1,
        metalness: 0.05,
        roughness: 0.16,
        clearcoat: 1.0,
        clearcoatRoughness: 0.09
    });

    // A. Sculpted Round Porcelain & Brass QR Medallion Disc (double-sided)
    var discGroup = new THREE.Group();
    wheel.add(discGroup);

    var discRadius = 1.62;
    var discThickness = 0.20;
    var discBody = new THREE.Mesh(
        new THREE.CylinderGeometry(discRadius, discRadius, discThickness, 64),
        porcelainEdge
    );
    discBody.rotation.x = Math.PI / 2;
    discGroup.add(discBody);

    // Outer beveled brushed-brass rim torus wrapping the round disc
    var outerRim = new THREE.Mesh(new THREE.TorusGeometry(discRadius, 0.085, 22, 96), brassMat);
    discGroup.add(outerRim);

    // Front & back inner deep-teal accent rings framing the round artwork
    var frontInnerRim = new THREE.Mesh(new THREE.TorusGeometry(1.52, 0.032, 16, 80), tealMetal);
    frontInnerRim.position.z = discThickness / 2 + 0.008;
    discGroup.add(frontInnerRim);

    var backInnerRim = new THREE.Mesh(new THREE.TorusGeometry(1.52, 0.032, 16, 80), tealMetal);
    backInnerRim.position.z = -(discThickness / 2 + 0.008);
    discGroup.add(backInnerRim);

    // Round crisp QR dial artwork (front & back faces)
    var frontTex = createRoundDiscTexture(THREE, false);
    var backTex = createRoundDiscTexture(THREE, true);

    var frontDisc = new THREE.Mesh(
        new THREE.CircleGeometry(1.51, 64),
        new THREE.MeshStandardMaterial({ map: frontTex, roughness: 0.24, metalness: 0.04 })
    );
    frontDisc.position.z = discThickness / 2 + 0.006;
    discGroup.add(frontDisc);

    var backDisc = new THREE.Mesh(
        new THREE.CircleGeometry(1.51, 64),
        new THREE.MeshStandardMaterial({ map: backTex, roughness: 0.24, metalness: 0.04 })
    );
    backDisc.rotation.y = Math.PI;
    backDisc.position.z = -(discThickness / 2 + 0.006);
    discGroup.add(backDisc);

    // 12 decorative brass studs around the circular rim (clock/dial feel)
    var studGeo = new THREE.SphereGeometry(0.052, 12, 12);
    for (var s = 0; s < 12; s++) {
        var sa = (s / 12) * Math.PI * 2;
        var stud = new THREE.Mesh(studGeo, tealMetal);
        stud.position.set(Math.cos(sa) * (discRadius + 0.075), Math.sin(sa) * (discRadius + 0.075), 0);
        discGroup.add(stud);
    }

    // B. Concentric Spinning Circular Orbit Rings (lazy-susan halo)
    var outerRing = new THREE.Mesh(new THREE.TorusGeometry(2.14, 0.030, 18, 108), brassMat);
    outerRing.rotation.x = Math.PI * 0.44;
    outerRing.rotation.y = Math.PI * 0.14;
    wheel.add(outerRing);

    var midRing = new THREE.Mesh(
        new THREE.TorusGeometry(1.94, 0.022, 16, 100),
        new THREE.MeshStandardMaterial({ color: 0x0f9b8e, metalness: 0.65, roughness: 0.22, transparent: true, opacity: 0.78 })
    );
    midRing.rotation.x = Math.PI * 0.58;
    midRing.rotation.y = -Math.PI * 0.16;
    wheel.add(midRing);

    // Subtle circular horizontal turntable ring hovering underneath
    var baseRing = new THREE.Mesh(new THREE.TorusGeometry(1.26, 0.042, 16, 72), tealMetal);
    baseRing.rotation.x = Math.PI / 2;
    baseRing.position.y = -1.94;
    wheel.add(baseRing);

    var baseRingGold = new THREE.Mesh(new THREE.TorusGeometry(1.02, 0.020, 12, 64), brassMat);
    baseRingGold.rotation.x = Math.PI / 2;
    baseRingGold.position.y = -1.94;
    wheel.add(baseRingGold);

    // C. Orbiting Miniature 3D Dining Cloche (Service Dome)
    var clocheGroup = new THREE.Group();
    var clochePlate = new THREE.Mesh(new THREE.CylinderGeometry(0.36, 0.30, 0.045, 32), brassMat);
    var clocheDome = new THREE.Mesh(new THREE.SphereGeometry(0.27, 24, 16, 0, Math.PI * 2, 0, Math.PI / 2), tealMetal);
    clocheDome.position.y = 0.02;
    var clocheKnob = new THREE.Mesh(new THREE.SphereGeometry(0.052, 14, 14), brassMat);
    clocheKnob.position.y = 0.31;
    clocheGroup.add(clochePlate, clocheDome, clocheKnob);
    wheel.add(clocheGroup);

    // C2. Orbiting Miniature 3D Porcelain Cafe Cup (opposite side of the disc)
    var cupGroup = new THREE.Group();
    var cupSaucer = new THREE.Mesh(new THREE.CylinderGeometry(0.28, 0.20, 0.036, 28), porcelainEdge);
    var cupRimRing = new THREE.Mesh(new THREE.TorusGeometry(0.16, 0.016, 12, 28), brassMat);
    cupRimRing.rotation.x = Math.PI / 2;
    cupRimRing.position.y = 0.26;
    var cupBody = new THREE.Mesh(new THREE.CylinderGeometry(0.16, 0.12, 0.24, 24), porcelainEdge);
    cupBody.position.y = 0.14;
    var cupCoffee = new THREE.Mesh(
        new THREE.CircleGeometry(0.145, 24),
        new THREE.MeshStandardMaterial({ color: 0x5c3a21, roughness: 0.2, metalness: 0.05 })
    );
    cupCoffee.rotation.x = -Math.PI / 2;
    cupCoffee.position.y = 0.258;
    var cupHandle = new THREE.Mesh(new THREE.TorusGeometry(0.075, 0.018, 10, 20, Math.PI * 1.15), brassMat);
    cupHandle.position.set(0.15, 0.14, 0);
    cupHandle.rotation.z = -Math.PI * 0.55;
    cupGroup.add(cupSaucer, cupBody, cupRimRing, cupCoffee, cupHandle);
    wheel.add(cupGroup);

    // Sculpted Porcelain Turntable Pedestal underneath the hovering rings
    var pedestal = new THREE.Mesh(
        new THREE.CylinderGeometry(1.12, 1.32, 0.11, 56),
        porcelainEdge
    );
    pedestal.position.y = -2.06;
    wheel.add(pedestal);
    var pedestalTrim = new THREE.Mesh(new THREE.TorusGeometry(1.22, 0.022, 12, 72), brassMat);
    pedestalTrim.rotation.x = Math.PI / 2;
    pedestalTrim.position.y = -2.06;
    wheel.add(pedestalTrim);

    // D. Orbiting Order-Sync Pearls (teal & saffron gold)
    var orbs = [];
    var orbGeo = new THREE.SphereGeometry(0.105, 18, 18);
    for (var i = 0; i < 6; i++) {
        var oMat = new THREE.MeshStandardMaterial({
            color: i % 2 === 0 ? 0x0f9b8e : 0xe8a33d,
            metalness: 0.62,
            roughness: 0.18
        });
        var orb = new THREE.Mesh(orbGeo, oMat);
        orb.userData = { angle: (i / 6) * Math.PI * 2, radius: i % 2 === 0 ? 1.94 : 2.14, phase: i * 1.1 };
        wheel.add(orb);
        orbs.push(orb);
    }

    // E. Subtle Ambient Warm Bokeh Particles
    var pCount = isMobile ? 42 : 80;
    var pPos = new Float32Array(pCount * 3);
    var pCol = new Float32Array(pCount * 3);
    var colTeal = new THREE.Color(0x0f9b8e);
    var colGold = new THREE.Color(0xe8a33d);
    for (var p = 0; p < pCount; p++) {
        var rad = 2.4 + Math.random() * 2.5;
        var th = Math.random() * Math.PI * 2;
        pPos[p * 3] = Math.cos(th) * rad;
        pPos[p * 3 + 1] = (Math.random() - 0.5) * 3.9;
        pPos[p * 3 + 2] = Math.sin(th) * rad * 0.55 - 0.4;
        var cc = p % 2 === 0 ? colTeal : colGold;
        pCol[p * 3] = cc.r; pCol[p * 3 + 1] = cc.g; pCol[p * 3 + 2] = cc.b;
    }
    var pGeo = new THREE.BufferGeometry();
    pGeo.setAttribute('position', new THREE.BufferAttribute(pPos, 3));
    pGeo.setAttribute('color', new THREE.BufferAttribute(pCol, 3));
    var pMat = new THREE.PointsMaterial({ size: 0.075, vertexColors: true, transparent: true, opacity: 0.42, depthWrite: false });
    var dust = new THREE.Points(pGeo, pMat);
    scene.add(dust);

    function resize() {
        var w = stage.clientWidth || 320;
        var h = stage.clientHeight || 320;
        renderer.setSize(w, h, false);
        camera.aspect = w / h;
        // Generous distance on narrow phones so round disc + orbiting cloche never clip
        camera.position.z = w < 360 ? 9.4 : (w < 460 ? 8.6 : (w < 680 ? 7.9 : 7.1));
        camera.updateProjectionMatrix();
    }
    resize();
    window.addEventListener('resize', resize);

    // Smooth mouse-follow & touch drag with tactile inertia
    var targetY = 0, targetX = 0, dragY = 0, dragX = 0, velY = 0, dragging = false, lx = 0, ly = 0;
    if (!isTouch) {
        window.addEventListener('pointermove', function (e) {
            targetY = ((e.clientX / Math.max(1, window.innerWidth)) * 2 - 1) * 0.42;
            targetX = ((e.clientY / Math.max(1, window.innerHeight)) * 2 - 1) * 0.24;
        }, { passive: true });
    }
    canvas.addEventListener('pointerdown', function (e) { dragging = true; velY = 0; lx = e.clientX; ly = e.clientY; }, { passive: true });
    window.addEventListener('pointermove', function (e) {
        if (!dragging) return;
        var dx = e.clientX - lx;
        velY = dx * 0.012;
        dragY += velY;
        dragX = Math.max(-0.58, Math.min(0.58, dragX + (e.clientY - ly) * 0.008));
        lx = e.clientX; ly = e.clientY;
    }, { passive: true });
    window.addEventListener('pointerup', function () { dragging = false; }, { passive: true });
    window.addEventListener('pointercancel', function () { dragging = false; }, { passive: true });

    var inView = true;
    if ('IntersectionObserver' in window) {
        new IntersectionObserver(function (entries) {
            inView = entries[0] ? entries[0].isIntersecting : true;
        }, { threshold: 0.01 }).observe(stage);
    }

    var clock = new THREE.Clock();
    var rafId = 0;
    function animate() {
        rafId = window.requestAnimationFrame(animate);
        if (!inView || document.hidden) return;
        var t = clock.getElapsedTime();
        var scrollFactor = Math.min(1, window.scrollY / Math.max(1, window.innerHeight));

        if (!prefersReduced) {
            if (!dragging) {
                dragY += velY;
                velY *= 0.94;
            }
            // Smooth round medallion spin (continuous turntable rotation + inertia + scroll depth)
            var autoSpin = t * 0.42 + scrollFactor * 1.1;
            wheel.rotation.y += ((autoSpin + targetY + dragY) - wheel.rotation.y) * 0.075;
            wheel.rotation.x += ((0.10 + targetX + dragX - scrollFactor * 0.14) - wheel.rotation.x) * 0.075;
            wheel.position.y = Math.sin(t * 1.15) * 0.11 - scrollFactor * 0.26;

            // Gentle counter-rotation on the concentric orbital rings
            outerRing.rotation.z = t * 0.34;
            midRing.rotation.z = -t * 0.40;
            baseRing.rotation.z = t * 0.30;
            baseRingGold.rotation.z = -t * 0.46;

            // Orbit miniature dining cloche & porcelain cafe cup around the medallion
            var ca = t * 0.66;
            clocheGroup.position.set(Math.cos(ca) * 2.18, Math.sin(t * 1.6) * 0.18 + 0.38, Math.sin(ca) * 1.38);
            clocheGroup.rotation.y = -ca;

            var cua = ca + Math.PI;
            cupGroup.position.set(Math.cos(cua) * 2.16, Math.cos(t * 1.45) * 0.16 - 0.18, Math.sin(cua) * 1.34);
            cupGroup.rotation.y = -cua * 0.8;

            for (var i = 0; i < orbs.length; i++) {
                var o = orbs[i], d = o.userData;
                var a = d.angle + t * (i % 2 === 0 ? 0.56 : -0.46);
                o.position.set(Math.cos(a) * d.radius, Math.sin(t * 1.35 + d.phase) * 0.36, Math.sin(a) * d.radius * 0.52);
            }

            dust.rotation.y = t * 0.045;
            shadowPlane.scale.setScalar(1 - Math.sin(t * 1.15) * 0.06);
        }

        renderer.render(scene, camera);
    }
    animate();

    window.addEventListener('beforeunload', function () {
        if (rafId) window.cancelAnimationFrame(rafId);
        try { renderer.dispose(); } catch (_) { }
    });
})();
