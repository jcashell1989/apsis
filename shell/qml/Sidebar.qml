import QtQuick
import Quickshell
import Quickshell.Wayland

Scope {
    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: sideWin
            required property var modelData
            screen: modelData

            WlrLayershell.layer: sideHover.hovered ? WlrLayer.Top : WlrLayer.Bottom
            WlrLayershell.namespace: "apsis:arc-left"
            exclusionMode: ExclusionMode.Ignore
            anchors { left: true; top: true; bottom: true }
            implicitWidth: 168
            color: "transparent"

            Item {
                id: sideContainer
                anchors.fill: parent

                HoverHandler { id: sideHover }

                property point pointA: Qt.point(0, parent.height * 0.22)
                property point pointB: Qt.point(0, parent.height * 0.78)
                property real curvature: 162

                function pointOnCurve(t) {
                    const cx = curvature;
                    const cy = (pointA.y + pointB.y) / 2;
                    const u = 1 - t;
                    return Qt.point(
                        u * u * pointA.x + 2 * u * t * cx + t * t * pointB.x,
                        u * u * pointA.y + 2 * u * t * cy + t * t * pointB.y
                    );
                }

                Canvas {
                    id: sideCanvas
                    anchors.fill: parent
                    Connections {
                        target: Config
                        function onPolarityChanged() { sideCanvas.requestPaint(); }
                    }
                    onWidthChanged: requestPaint()
                    onHeightChanged: requestPaint()
                    onPaint: {
                        const ctx = getContext("2d");
                        ctx.clearRect(0, 0, width, height);
                        const cy = (sideContainer.pointA.y + sideContainer.pointB.y) / 2;

                        ctx.beginPath();
                        ctx.moveTo(sideContainer.pointA.x, sideContainer.pointA.y);
                        ctx.quadraticCurveTo(sideContainer.curvature, cy, sideContainer.pointB.x, sideContainer.pointB.y);
                        ctx.closePath();
                        ctx.fillStyle = Config.colors.bgField;
                        ctx.fill();
                        ctx.lineWidth = 1.45;
                        ctx.strokeStyle = Config.colors.accent;
                        ctx.stroke();

                        // Concentric inner orbital curve
                        ctx.beginPath();
                        ctx.moveTo(0, height * 0.30);
                        ctx.quadraticCurveTo(72, cy, 0, height * 0.70);
                        ctx.lineWidth = 0.85;
                        ctx.strokeStyle = Config.colors.accent;
                        ctx.globalAlpha = 0.42;
                        ctx.stroke();
                        ctx.globalAlpha = 1.0;
                    }
                }

                // 4 Enlarged OKLCH Medallions (44px) with crisp polarity-matched Andrew Bell Copperplate Glyphs (28px):
                // Control Panel · Polarity Folio · Concept B Launcher · Tarot Power Menu
                Repeater {
                    model: [
                        { id: "ctrl", lbl: "CONTROL",  glyph: "bell_mars.png",    t: 0.21, tint: Config.colors.slate },
                        { id: "pol",  lbl: "POLARITY", glyph: "bell_luna.png",    t: 0.40, tint: Config.colors.sage },
                        { id: "app",  lbl: "APPS",     glyph: "bell_mercury.png", t: 0.60, tint: Config.colors.teal },
                        { id: "pwr",  lbl: "POWER",    glyph: "bell_sol.png",     t: 0.79, tint: Config.colors.accent }
                    ]
                    delegate: Item {
                        required property var modelData
                        readonly property point pt: sideContainer.pointOnCurve(modelData.t)

                        width: 44; height: 44
                        x: pt.x - width / 2
                        y: pt.y - height / 2

                        Rectangle {
                            id: medCircle
                            anchors.fill: parent
                            radius: width / 2
                            color: medHov.hovered ? modelData.tint : Config.colors.bgVoid
                            border.width: 2
                            border.color: modelData.tint

                            Image {
                                anchors.centerIn: parent
                                width: 28; height: 28
                                // On hover, tint flips to contrasting ink; at rest, uses dark-ink in Light Mode & cream-ink in Dark Mode
                                source: Config.glyphPath(modelData.glyph, medHov.hovered ? !Config.isLight : Config.isLight)
                                fillMode: Image.PreserveAspectFit
                                smooth: true
                            }
                        }

                        // Crisp inline tooltip tag on hover
                        Rectangle {
                            visible: medHov.hovered
                            anchors.left: medCircle.right
                            anchors.leftMargin: 8
                            anchors.verticalCenter: medCircle.verticalCenter
                            height: 22
                            width: tipTxt.implicitWidth + 14
                            radius: 2
                            color: Config.colors.bgVoid
                            border.width: 1
                            border.color: modelData.tint

                            Text {
                                id: tipTxt
                                anchors.centerIn: parent
                                text: modelData.lbl
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 9
                                font.weight: Font.Bold
                                font.letterSpacing: 1.0
                                color: Config.colors.ink
                            }
                        }

                        HoverHandler { id: medHov; cursorShape: Qt.PointingHandCursor }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                if (modelData.id === "ctrl") {
                                    Config.openControlPanel("sys");
                                } else if (modelData.id === "pol") {
                                    const next = !Config.polarityOpen;
                                    Config.closePopups();
                                    Config.polarityOpen = next;
                                } else if (modelData.id === "app") {
                                    const next = !Config.launcherOpen;
                                    Config.closePopups();
                                    Config.launcherOpen = next;
                                } else if (modelData.id === "pwr") {
                                    const next = !Config.powerMenuOpen;
                                    Config.closePopups();
                                    Config.powerMenuOpen = next;
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
