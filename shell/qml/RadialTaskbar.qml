import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

Scope {
    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: radialWin
            required property var modelData
            screen: modelData

            WlrLayershell.layer: arcHover.hovered ? WlrLayer.Top : WlrLayer.Bottom
            WlrLayershell.namespace: "apsis:arc-bottom"
            exclusionMode: ExclusionMode.Ignore
            anchors { bottom: true; left: true; right: true }
            implicitHeight: 122
            color: "transparent"

            Item {
                id: arcContainer
                anchors.fill: parent

                HoverHandler { id: arcHover }

                property real arcHalf: Math.min(parent.width * 0.34, 460)
                property point pointA: Qt.point(parent.width / 2 - arcHalf, parent.height)
                property point pointB: Qt.point(parent.width / 2 + arcHalf, parent.height)
                property real curvature: -146

                function pointOnCurve(t) {
                    const cx = (pointA.x + pointB.x) / 2;
                    const cy = (pointA.y + pointB.y) / 2 + curvature;
                    const u = 1 - t;
                    return Qt.point(
                        u * u * pointA.x + 2 * u * t * cx + t * t * pointB.x,
                        u * u * pointA.y + 2 * u * t * cy + t * t * pointB.y
                    );
                }

                // Wallpaper-matched curved orbital relief + gilt/pine rim
                Canvas {
                    id: arcCanvas
                    anchors.fill: parent
                    Connections {
                        target: Config
                        function onPolarityChanged() { arcCanvas.requestPaint(); }
                    }
                    onWidthChanged: requestPaint()
                    onHeightChanged: requestPaint()
                    onPaint: {
                        const ctx = getContext("2d");
                        ctx.clearRect(0, 0, width, height);
                        const cx = (arcContainer.pointA.x + arcContainer.pointB.x) / 2;
                        const cy = (arcContainer.pointA.y + arcContainer.pointB.y) / 2 + arcContainer.curvature;

                        // Outer orbital relief matched to wallpaper surface
                        ctx.beginPath();
                        ctx.moveTo(arcContainer.pointA.x, arcContainer.pointA.y);
                        ctx.quadraticCurveTo(cx, cy, arcContainer.pointB.x, arcContainer.pointB.y);
                        ctx.closePath();
                        ctx.fillStyle = Config.colors.bgField;
                        ctx.fill();
                        ctx.lineWidth = 1.45;
                        ctx.strokeStyle = Config.colors.accent;
                        ctx.stroke();

                        // Subtle concentric inner hairline
                        const ixA = width / 2 - arcContainer.arcHalf * 0.72;
                        const ixB = width / 2 + arcContainer.arcHalf * 0.72;
                        ctx.beginPath();
                        ctx.moveTo(ixA, height);
                        ctx.quadraticCurveTo(width / 2, height - 66, ixB, height);
                        ctx.lineWidth = 0.85;
                        ctx.strokeStyle = Config.colors.accent;
                        ctx.globalAlpha = 0.42;
                        ctx.stroke();
                        ctx.globalAlpha = 1.0;
                    }
                }

                // Left side of arc: Roman Numeral Hyprland Workspaces (I..IV)
                Repeater {
                    model: [1, 2, 3, 4]
                    delegate: Item {
                        required property int modelData
                        required property int index
                        readonly property bool isActive: Hyprland.focusedWorkspace && Hyprland.focusedWorkspace.id === modelData
                        readonly property point pt: arcContainer.pointOnCurve(0.15 + index * 0.088)

                        width: 32; height: 32
                        x: pt.x - width / 2
                        y: pt.y - height / 2

                        // Etched Sun behind active workspace medallion (linux-antiquity lineage)
                        Image {
                            visible: isActive
                            anchors.centerIn: parent
                            width: 50; height: 50
                            source: Config.assetDir + "/widgets/sun.svg"
                            fillMode: Image.PreserveAspectFit
                            smooth: true
                        }

                        Rectangle {
                            anchors.fill: parent
                            radius: width / 2
                            color: isActive ? Config.colors.accent : (wsMedHov.hovered ? Config.colors.bgElev : Config.colors.bgVoid)
                            border.width: 1
                            border.color: Config.colors.accent

                            Text {
                                anchors.centerIn: parent
                                text: Config.romanNumeral(modelData)
                                font.family: "Cormorant SC"
                                font.pixelSize: 13
                                font.weight: Font.Bold
                                color: isActive ? Config.colors.onAccent : Config.colors.ink
                            }
                        }

                        HoverHandler { id: wsMedHov; cursorShape: Qt.PointingHandCursor }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: Hyprland.dispatch('hl.dsp.focus({workspace = "' + modelData + '"})')
                        }
                    }
                }

                // Right side of arc: Pinned Core App Medallions (configured via apsis.shell.dockApps)
                Repeater {
                    model: Config.dockApps
                    delegate: Item {
                        required property var modelData
                        required property int index
                        readonly property point pt: arcContainer.pointOnCurve(0.59 + index * 0.088)

                        width: 32; height: 32
                        x: pt.x - width / 2
                        y: pt.y - height / 2

                        Rectangle {
                            anchors.fill: parent
                            radius: width / 2
                            color: appHov.hovered ? Config.colors.accent : Config.colors.bgVoid
                            border.width: 1
                            border.color: Config.colors.accent

                            Text {
                                anchors.centerIn: parent
                                text: modelData.glyph
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 12
                                font.weight: Font.Bold
                                color: appHov.hovered ? Config.colors.onAccent : Config.colors.accent
                            }
                        }

                        HoverHandler { id: appHov; cursorShape: Qt.PointingHandCursor }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: Quickshell.execDetached(modelData.cmd)
                        }
                    }
                }
            }
        }
    }
}
