import QtQuick

Item {
    id: wallpaper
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
            function onDarkModeChanged() { canvas.requestPaint() }
            function onAccentColorChanged() { canvas.requestPaint() }
        }

        onPaint: {
            var ctx = getContext("2d");
            var w = width;
            var h = height;
            if (w <= 0 || h <= 0) return;

            // 1. Deep base sky gradient
            var bg = ctx.createLinearGradient(0, 0, w, h);
            if (wallpaper.darkMode) {
                bg.addColorStop(0.0, "#050914");
                bg.addColorStop(0.45, "#0B1328");
                bg.addColorStop(1.0, "#090D1D");
            } else {
                bg.addColorStop(0.0, "#DCEBFF");
                bg.addColorStop(0.5, "#EEF4FF");
                bg.addColorStop(1.0, "#E5E7FF");
            }
            ctx.fillStyle = bg;
            ctx.fillRect(0, 0, w, h);

            // Helper for soft aurora orbs
            function drawOrb(cx, cy, r, c0, c1) {
                var g = ctx.createRadialGradient(cx, cy, 0, cx, cy, r);
                g.addColorStop(0.0, c0);
                g.addColorStop(0.55, c1);
                g.addColorStop(1.0, "rgba(0,0,0,0)");
                ctx.fillStyle = g;
                ctx.fillRect(0, 0, w, h);
            }

            if (wallpaper.darkMode) {
                // Primary sapphire/accent aurora upper-left
                drawOrb(w * 0.20, h * 0.22, w * 0.48,
                        Qt.rgba(accentColor.r, accentColor.g, accentColor.b, 0.46),
                        Qt.rgba(accentColor.r, accentColor.g, accentColor.b, 0.12));
                // Cyan-teal luminous wash upper-right
                drawOrb(w * 0.80, h * 0.26, w * 0.45,
                        "rgba(6, 182, 212, 0.36)",
                        "rgba(14, 116, 144, 0.08)");
                // Amethyst nebula lower-center-right
                drawOrb(w * 0.65, h * 0.78, w * 0.50,
                        "rgba(139, 92, 246, 0.38)",
                        "rgba(109, 40, 217, 0.10)");
                // Warm dawn rose-amber glow lower-left horizon
                drawOrb(w * 0.18, h * 0.84, w * 0.40,
                        "rgba(236, 72, 153, 0.26)",
                        "rgba(217, 119, 6, 0.06)");
            } else {
                drawOrb(w * 0.22, h * 0.20, w * 0.50,
                        Qt.rgba(accentColor.r, accentColor.g, accentColor.b, 0.34),
                        Qt.rgba(accentColor.r, accentColor.g, accentColor.b, 0.08));
                drawOrb(w * 0.82, h * 0.24, w * 0.46,
                        "rgba(56, 189, 248, 0.34)",
                        "rgba(125, 211, 252, 0.08)");
                drawOrb(w * 0.68, h * 0.80, w * 0.48,
                        "rgba(167, 139, 250, 0.32)",
                        "rgba(196, 181, 253, 0.08)");
                drawOrb(w * 0.20, h * 0.85, w * 0.42,
                        "rgba(251, 146, 60, 0.24)",
                        "rgba(253, 186, 116, 0.06)");
            }

            // 2. Sculpted Plasma-style translucent silk horizon waves
            function drawWave(yBase, amp, colorTop, colorBottom) {
                ctx.beginPath();
                ctx.moveTo(0, h);
                ctx.lineTo(0, h * yBase);
                ctx.bezierCurveTo(
                    w * 0.28, h * (yBase - amp),
                    w * 0.62, h * (yBase + amp * 1.15),
                    w, h * (yBase - amp * 0.35)
                );
                ctx.lineTo(w, h);
                ctx.closePath();
                var wg = ctx.createLinearGradient(0, h * (yBase - amp), 0, h);
                wg.addColorStop(0.0, colorTop);
                wg.addColorStop(1.0, colorBottom);
                ctx.fillStyle = wg;
                ctx.fill();
            }

            if (wallpaper.darkMode) {
                drawWave(0.62, 0.12, "rgba(255, 255, 255, 0.05)", "rgba(5, 9, 20, 0.0)");
                drawWave(0.74, 0.09, "rgba(96, 165, 250, 0.07)", "rgba(5, 9, 20, 0.18)");
                drawWave(0.85, 0.06, "rgba(167, 139, 250, 0.06)", "rgba(5, 9, 20, 0.35)");
            } else {
                drawWave(0.64, 0.11, "rgba(255, 255, 255, 0.42)", "rgba(255, 255, 255, 0.0)");
                drawWave(0.76, 0.08, "rgba(59, 130, 246, 0.10)", "rgba(255, 255, 255, 0.0)");
                drawWave(0.87, 0.05, "rgba(139, 92, 246, 0.09)", "rgba(255, 255, 255, 0.12)");
            }
        }
    }
}
