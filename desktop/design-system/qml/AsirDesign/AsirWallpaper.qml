import QtQuick

Item {
    id: wallpaper
    property string themeId: AsirTheme.themeId
    property bool darkMode: AsirTheme.darkMode
    property color accentColor: AsirTheme.accent

    Canvas {
        id: canvas
        anchors.fill: parent
        renderStrategy: Canvas.Cooperative

        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()

        Connections {
            target: wallpaper
            function onThemeIdChanged() { canvas.requestPaint() }
            function onDarkModeChanged() { canvas.requestPaint() }
            function onAccentColorChanged() { canvas.requestPaint() }
        }

        onPaint: {
            var ctx = getContext("2d");
            var w = width;
            var h = height;
            if (w <= 0 || h <= 0) return;

            var tid = wallpaper.themeId;
            var bg = ctx.createLinearGradient(0, 0, w, h);

            // Refined original abstract backgrounds for each Fusion theme
            if (!wallpaper.darkMode || tid === "fusion-light") {
                // Fusion Light: pearl-white & soft glacier sky
                bg.addColorStop(0.0, "#E7F0FA");
                bg.addColorStop(0.48, "#F4F7FB");
                bg.addColorStop(1.0, "#E5ECF6");
            } else if (tid === "fusion-aurora") {
                // Fusion Aurora: deep emerald & misty teal
                bg.addColorStop(0.0, "#051414");
                bg.addColorStop(0.5, "#0B2423");
                bg.addColorStop(1.0, "#07181A");
            } else if (tid === "fusion-graphite") {
                // Fusion Graphite: calm architectural slate
                bg.addColorStop(0.0, "#0E1014");
                bg.addColorStop(0.5, "#161A22");
                bg.addColorStop(1.0, "#101319");
            } else {
                // Fusion Midnight & Adaptive: deep navy graphite
                bg.addColorStop(0.0, "#070C17");
                bg.addColorStop(0.5, "#0E172A");
                bg.addColorStop(1.0, "#091020");
            }
            ctx.fillStyle = bg;
            ctx.fillRect(0, 0, w, h);

            function drawGlow(cx, cy, r, c0, c1) {
                var g = ctx.createRadialGradient(cx, cy, 0, cx, cy, r);
                g.addColorStop(0.0, c0);
                g.addColorStop(0.55, c1);
                g.addColorStop(1.0, "rgba(0,0,0,0)");
                ctx.fillStyle = g;
                ctx.fillRect(0, 0, w, h);
            }

            if (!wallpaper.darkMode || tid === "fusion-light") {
                drawGlow(w * 0.22, h * 0.20, w * 0.48, "rgba(14, 165, 233, 0.22)", "rgba(56, 189, 248, 0.06)");
                drawGlow(w * 0.80, h * 0.28, w * 0.44, "rgba(99, 102, 241, 0.14)", "rgba(148, 163, 184, 0.04)");
                drawGlow(w * 0.62, h * 0.82, w * 0.46, "rgba(2, 132, 199, 0.16)", "rgba(186, 230, 253, 0.04)");
            } else if (tid === "fusion-aurora") {
                drawGlow(w * 0.22, h * 0.24, w * 0.48, "rgba(20, 184, 166, 0.34)", "rgba(13, 148, 136, 0.08)");
                drawGlow(w * 0.78, h * 0.26, w * 0.46, "rgba(16, 185, 129, 0.28)", "rgba(5, 150, 105, 0.06)");
                drawGlow(w * 0.56, h * 0.78, w * 0.50, "rgba(56, 189, 248, 0.18)", "rgba(15, 118, 110, 0.05)");
            } else if (tid === "fusion-graphite") {
                drawGlow(w * 0.26, h * 0.22, w * 0.45, "rgba(226, 232, 240, 0.10)", "rgba(148, 163, 184, 0.03)");
                drawGlow(w * 0.76, h * 0.74, w * 0.45, "rgba(100, 116, 139, 0.12)", "rgba(51, 65, 85, 0.03)");
            } else {
                drawGlow(w * 0.22, h * 0.22, w * 0.48,
                         Qt.rgba(accentColor.r, accentColor.g, accentColor.b, 0.32),
                         Qt.rgba(accentColor.r, accentColor.g, accentColor.b, 0.08));
                drawGlow(w * 0.78, h * 0.30, w * 0.44, "rgba(148, 163, 184, 0.18)", "rgba(30, 58, 138, 0.05)");
                drawGlow(w * 0.60, h * 0.80, w * 0.48, "rgba(59, 130, 246, 0.20)", "rgba(15, 23, 42, 0.05)");
            }

            // Sculpted architectural silk ribbons (calm 2035 aesthetic)
            function drawRibbon(yBase, amp, colorTop, colorBottom) {
                ctx.beginPath();
                ctx.moveTo(0, h);
                ctx.lineTo(0, h * yBase);
                ctx.bezierCurveTo(
                    w * 0.30, h * (yBase - amp),
                    w * 0.65, h * (yBase + amp * 0.95),
                    w, h * (yBase - amp * 0.30)
                );
                ctx.lineTo(w, h);
                ctx.closePath();
                var wg = ctx.createLinearGradient(0, h * (yBase - amp), 0, h);
                wg.addColorStop(0.0, colorTop);
                wg.addColorStop(1.0, colorBottom);
                ctx.fillStyle = wg;
                ctx.fill();
            }

            if (!wallpaper.darkMode || tid === "fusion-light") {
                drawRibbon(0.64, 0.10, "rgba(255, 255, 255, 0.55)", "rgba(255, 255, 255, 0.0)");
                drawRibbon(0.78, 0.07, "rgba(14, 165, 233, 0.09)", "rgba(255, 255, 255, 0.0)");
            } else {
                drawRibbon(0.64, 0.10, "rgba(255, 255, 255, 0.04)", "rgba(5, 9, 20, 0.0)");
                drawRibbon(0.78, 0.07, Qt.rgba(accentColor.r, accentColor.g, accentColor.b, 0.08), "rgba(5, 9, 20, 0.16)");
            }
        }
    }
}
