import QtQuick
import Quickshell
import Quickshell.Wayland

// Centerpiece Hippocratic Weather Widget (approved v5 architectural diamond nested 1:1
// inside the wallpaper's central heptagram, OKLCH mineral-pigment quadrants, polarity-reactive
// Georgian Paint / Rag Parchment sanctuary core, etched Sun + Face + atmospheric overlays).
Scope {
    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: weatherWin
            required property var modelData
            screen: modelData
            visible: Config.weatherEnabled
            WlrLayershell.layer: WlrLayer.Bottom
            WlrLayershell.namespace: "apsis:weather"
            exclusionMode: ExclusionMode.Ignore
            anchors { top: true; bottom: true; left: true; right: true }
            color: "transparent"

            // Click-through mask so desktop interactions pass freely
            mask: Region {}

            readonly property int wCode: Config.weatherCode
            readonly property bool isWet: wCode >= 51 && wCode <= 99
            readonly property bool isSnow: (wCode >= 71 && wCode <= 77) || wCode === 85 || wCode === 86
            readonly property bool isFog: wCode === 45 || wCode === 48
            readonly property bool isCloudy: wCode >= 2 && wCode <= 3
            readonly property bool isWindy: Config.weatherWindKmh >= 26
            readonly property bool isHot: Config.weatherTempC >= 29
            readonly property bool isCool: Config.weatherTempC <= 14

            readonly property string elementSvg: {
                if (isWet) return "element_water_artwork.svg";
                if (isHot) return "element_fire_artwork.svg";
                if (isCool) return "element_earth_artwork.svg";
                return "element_air_artwork.svg";
            }
            readonly property string elementGlyph: {
                if (isWet) return "▽";
                if (isHot) return "◬";
                if (isCool) return "⊕";
                return "⚖";
            }

            // OKLCH mineral-pigment quadrant colors matched to v5 mockup & active polarity
            readonly property string topCol: isHot
                ? Config.colors.humorHot
                : (isWet ? Config.colors.humorCold : Config.colors.slate)
            readonly property string botCol: isWet
                ? Config.colors.humorWet
                : Config.colors.humorDry
            readonly property string leftCol: isHot
                ? Config.colors.seal
                : (isWet ? Config.colors.slate : Config.colors.teal)
            readonly property string rightCol: isHot
                ? Config.colors.humorHot
                : (isWet ? Config.colors.teal : Config.colors.sage)

            // Scale proportionally to display height so it nests cleanly inside the wallpaper heptagram
            readonly property real uiScale: Math.max(0.75, height / 1440.0)
            readonly property int boxSize: Math.round(300 * uiScale)
            readonly property real diamondR: 98.0 * uiScale

            Item {
                id: widgetRoot
                width: weatherWin.boxSize
                height: weatherWin.boxSize
                anchors.horizontalCenter: parent.horizontalCenter
                y: Math.round(parent.height * 0.494 + 14 * weatherWin.uiScale - height / 2)

                // Layer 1: Architectural Diamond Backdrop + 4 OKLCH Humor Quadrants
                Canvas {
                    id: outerDiamond
                    anchors.fill: parent
                    Connections {
                        target: Config
                        function onPolarityChanged() { outerDiamond.requestPaint(); }
                        function onWeatherTempCChanged() { outerDiamond.requestPaint(); }
                        function onWeatherCodeChanged() { outerDiamond.requestPaint(); }
                    }
                    onWidthChanged: requestPaint()
                    onHeightChanged: requestPaint()
                    onPaint: {
                        const ctx = getContext("2d");
                        ctx.clearRect(0, 0, width, height);
                        const cx = width / 2;
                        const cy = height / 2;
                        const R = weatherWin.diamondR;
                        const m = R * 0.45;
                        const inner = R * 0.10;

                        function poly(pts, fill, stroke, lw, alpha) {
                            ctx.save();
                            ctx.globalAlpha = alpha !== undefined ? alpha : 1.0;
                            ctx.beginPath();
                            ctx.moveTo(cx + pts[0][0], cy + pts[0][1]);
                            for (let i = 1; i < pts.length; i++) ctx.lineTo(cx + pts[i][0], cy + pts[i][1]);
                            ctx.closePath();
                            if (fill) { ctx.fillStyle = fill; ctx.fill(); }
                            if (stroke) { ctx.strokeStyle = stroke; ctx.lineWidth = lw || 1.5; ctx.stroke(); }
                            ctx.restore();
                        }

                        // Soft shadow backing behind the astrolabe diamond
                        const sh = R * 1.045;
                        poly([[0, -sh], [sh, 0], [0, sh], [-sh, 0]],
                            Config.isLight ? "rgba(41, 35, 28, 0.14)" : "rgba(0, 0, 0, 0.45)", null, 0, 1.0);

                        // Outer base diamond matched to active Georgian Paint / Rag Parchment surface
                        poly([[0, -R], [R, 0], [0, R], [-R, 0]],
                            Config.colors.bg, Config.colors.accent, 2.0, 0.96);

                        // Four OKLCH mineral-pigment corner triangles
                        poly([[0, -R], [m, -R + m], [0, -inner], [-m, -R + m]],
                            weatherWin.topCol, Config.colors.bg, 1.5, Config.isLight ? 0.78 : 0.84);
                        poly([[0, R], [m, R - m], [0, inner], [-m, R - m]],
                            weatherWin.botCol, Config.colors.bg, 1.5, Config.isLight ? 0.76 : 0.84);
                        poly([[-R, 0], [-R + m, -m], [-inner, 0], [-R + m, m]],
                            weatherWin.leftCol, Config.colors.bg, 1.5, Config.isLight ? 0.76 : 0.84);
                        poly([[R, 0], [R - m, -m], [inner, 0], [R - m, m]],
                            weatherWin.rightCol, Config.colors.bg, 1.5, Config.isLight ? 0.76 : 0.84);
                    }
                }

                // Layer 2: Unclipped elemental engraving artwork across the quadrants
                Image {
                    anchors.centerIn: parent
                    width: Math.round(weatherWin.diamondR * 1.88)
                    height: Math.round(weatherWin.diamondR * 1.88)
                    source: Config.assetDir + "/widgets/" + weatherWin.elementSvg
                    fillMode: Image.PreserveAspectFit
                    opacity: Config.isLight ? 0.65 : 0.78
                    smooth: true
                }

                // Layer 3: Inner Sanctuary Core Diamond + Crisp Double Gilt/Pine Rim
                Canvas {
                    id: coreDiamond
                    anchors.fill: parent
                    Connections {
                        target: Config
                        function onPolarityChanged() { coreDiamond.requestPaint(); }
                    }
                    onWidthChanged: requestPaint()
                    onHeightChanged: requestPaint()
                    onPaint: {
                        const ctx = getContext("2d");
                        ctx.clearRect(0, 0, width, height);
                        const cx = width / 2;
                        const cy = height / 2;
                        const R = weatherWin.diamondR;
                        const cR = R * 0.55;

                        // Inner sanctuary core diamond holding temperature
                        ctx.beginPath();
                        ctx.moveTo(cx, cy - cR);
                        ctx.lineTo(cx + cR, cy);
                        ctx.lineTo(cx, cy + cR);
                        ctx.lineTo(cx - cR, cy);
                        ctx.closePath();
                        ctx.fillStyle = Config.colors.bg;
                        ctx.fill();
                        ctx.lineWidth = 1.8;
                        ctx.strokeStyle = Config.colors.accent;
                        ctx.stroke();

                        // Crisp outer rim stroke over the elemental art
                        ctx.beginPath();
                        ctx.moveTo(cx, cy - R);
                        ctx.lineTo(cx + R, cy);
                        ctx.lineTo(cx, cy + R);
                        ctx.lineTo(cx - R, cy);
                        ctx.closePath();
                        ctx.lineWidth = 2.0;
                        ctx.strokeStyle = Config.colors.accent;
                        ctx.stroke();
                    }
                }

                // Layer 4: Crisp Helvetica Temperature + Bottom Elemental Glyph (no "humoral" label)
                Text {
                    anchors.centerIn: parent
                    text: Config.weatherLoaded ? (Math.round(Config.weatherTemp) + Config.tempUnitLabel) : "..."
                    font.family: "FreeSans"
                    font.pixelSize: Math.round(27 * weatherWin.uiScale)
                    font.weight: Font.Bold
                    font.letterSpacing: -0.5
                    color: weatherWin.isHot ? Config.colors.humorHot : Config.colors.ink
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: Math.round(parent.height / 2 + weatherWin.diamondR * 0.65)
                    text: weatherWin.elementGlyph
                    font.family: "FreeSans"
                    font.pixelSize: Math.round(18 * weatherWin.uiScale)
                    color: Config.colors.bg
                }

                // Layer 5: Etched Sun + Face perched cleanly on the top diamond apex
                Image {
                    id: sunImg
                    visible: !weatherWin.isWet || weatherWin.isHot
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: Math.round(parent.height / 2 - weatherWin.diamondR * 0.78 - height / 2)
                    width: Math.round(weatherWin.diamondR * 1.10)
                    height: width
                    source: Config.assetDir + "/widgets/sun.svg"
                    fillMode: Image.PreserveAspectFit
                    smooth: true
                }

                Image {
                    visible: sunImg.visible
                    anchors.centerIn: sunImg
                    width: Math.round(sunImg.width * 0.34)
                    height: width
                    source: Config.assetDir + "/widgets/" + (weatherWin.isHot || weatherWin.isWet ? "face_livid.svg" : "face_content.svg")
                    fillMode: Image.PreserveAspectFit
                    opacity: 0.78
                    smooth: true
                }

                // Layer 6: Atmospheric Overlays (Clouds / Rain / Snow / Fog / Extreme Heat)
                Image {
                    visible: weatherWin.isCloudy || weatherWin.isWet || weatherWin.isFog
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: Math.round(parent.height / 2 - weatherWin.diamondR * 0.68)
                    width: Math.round(weatherWin.diamondR * 1.92)
                    height: Math.round(weatherWin.diamondR * 0.94)
                    source: Config.assetDir + "/widgets/" + (weatherWin.isWindy ? "windy_clouds_thick.svg" : "regular_clouds.svg")
                    fillMode: Image.PreserveAspectFit
                    smooth: true
                }
                Image {
                    visible: weatherWin.isWet && !weatherWin.isSnow
                    anchors.centerIn: parent
                    width: Math.round(weatherWin.diamondR * 1.90)
                    height: width
                    source: Config.assetDir + "/widgets/rain_lines.svg"
                    fillMode: Image.PreserveAspectFit
                    opacity: 0.78
                    smooth: true
                }
                Image {
                    visible: weatherWin.isSnow
                    anchors.centerIn: parent
                    width: Math.round(weatherWin.diamondR * 1.90)
                    height: width
                    source: Config.assetDir + "/widgets/snow_lines.svg"
                    fillMode: Image.PreserveAspectFit
                    opacity: 0.82
                    smooth: true
                }
                Image {
                    visible: weatherWin.isFog
                    anchors.centerIn: parent
                    width: Math.round(weatherWin.diamondR * 1.90)
                    height: width
                    source: Config.assetDir + "/widgets/fog_atmosphere.svg"
                    fillMode: Image.PreserveAspectFit
                    opacity: 0.72
                    smooth: true
                }
                Image {
                    visible: weatherWin.isHot
                    anchors.centerIn: parent
                    width: Math.round(weatherWin.diamondR * 2.20)
                    height: width
                    source: Config.assetDir + "/widgets/extreme_heat.svg"
                    fillMode: Image.PreserveAspectFit
                    opacity: 0.55
                    smooth: true
                }
            }
        }
    }
}
