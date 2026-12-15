import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

// Polarity Folio (Theme 1 · Locked): Compact two-plate Georgian Paint (☽) vs Rag Parchment (☉)
// switcher with Andrew Bell copperplate medallions, 5-swatch OKLCH pigment strips, and Solar Auto mode.
PanelWindow {
    id: root
    visible: Config.polarityOpen
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "apsis:panel"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"

    MouseArea {
        anchors.fill: parent
        onClicked: Config.polarityOpen = false
    }

    Rectangle {
        x: 24
        y: 120
        width: 420
        height: 282
        radius: 2
        color: Config.isLight ? Qt.rgba(0.92, 0.89, 0.84, 0.90) : Qt.rgba(0.15, 0.21, 0.16, 0.88)
        border.width: 1
        border.color: Config.colors.accent
        clip: true

        MouseArea { anchors.fill: parent }

        ColumnLayout {
            anchors.fill: parent
            spacing: 0

            // Header
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 32
                Layout.minimumHeight: 32
                Layout.maximumHeight: 32
                color: Config.colors.bgVoid
                clip: true
                Image {
                    source: Config.bgPatternPath
                    x: -40; y: -30; width: 400; height: 240
                    opacity: Config.isLight ? 0.22 : 0.30
                }
                Rectangle {
                    anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
                    height: 1; color: Config.colors.accent; opacity: 0.45
                }
                RowLayout {
                    anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12
                    Text {
                        text: "POLARITY"
                        font.family: "FreeSans"; font.pixelSize: 11; font.weight: Font.Bold; font.letterSpacing: 1.6
                        color: Config.colors.accent
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: "SUNRISE " + Config.sunriseStr + " · SUNSET " + Config.sunsetStr
                        font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 8; color: Config.colors.dim
                    }
                }
            }

            // Inset Body
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.margins: 8
                radius: 1
                color: Config.colors.bg
                border.width: 1
                border.color: Config.colors.accent
                clip: true

                Image {
                    source: Config.bgPatternPath
                    x: -180; y: -80; width: 440; height: 280
                    opacity: Config.isLight ? 0.16 : 0.24
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 10

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 10

                        // Dark Plate: Georgian Paint (☽)
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: 2
                            color: "#18221A"
                            border.width: !Config.isLight ? 2 : 1
                            border.color: !Config.isLight ? Config.colors.accent : Config.colors.borderInactive
                            clip: true

                            ColumnLayout {
                                anchors.fill: parent
                                spacing: 0

                                // Upper Plate w/ Andrew Bell Luna Medallion
                                Item {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    Rectangle {
                                        anchors.fill: parent
                                        gradient: Gradient {
                                            GradientStop { position: 0.0; color: "#26352A" }
                                            GradientStop { position: 1.0; color: "#18221A" }
                                        }
                                    }
                                    Rectangle {
                                        anchors.centerIn: parent
                                        width: 68; height: 68; radius: 34
                                        color: Qt.rgba(0.06, 0.09, 0.06, 0.55)
                                        border.width: 1; border.color: "#A68B58"
                                        Rectangle {
                                            anchors.fill: parent; anchors.margins: 5; radius: 29
                                            color: "transparent"; border.width: 1; border.color: "#A68B58"; opacity: 0.55
                                        }
                                        Image {
                                            anchors.centerIn: parent; width: 34; height: 34
                                            source: Config.glyphPath("bell_luna.png", false)
                                            fillMode: Image.PreserveAspectFit; smooth: true
                                        }
                                    }
                                }

                                // Fixed-height 5-swatch OKLCH strip (plain Item wrapper prevents vertical stretch!)
                                Item {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 9
                                    Layout.minimumHeight: 9
                                    Layout.maximumHeight: 9
                                    Row {
                                        anchors.fill: parent
                                        Repeater {
                                            model: ["#18221A", "#26352A", "#A68B58", "#7AA583", "#7298AF"]
                                            Rectangle {
                                                required property string modelData
                                                width: parent.width / 5
                                                height: parent.height
                                                color: modelData
                                            }
                                        }
                                    }
                                }

                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 30
                                    Layout.minimumHeight: 30
                                    Layout.maximumHeight: 30
                                    color: "#101610"
                                    RowLayout {
                                        anchors.fill: parent; anchors.leftMargin: 9; anchors.rightMargin: 9
                                        Text { text: "Georgian Paint"; font.family: "FreeSans"; font.pixelSize: 11; font.weight: Font.Bold; color: "#F5F0E8" }
                                        Item { Layout.fillWidth: true }
                                        Text { text: "DARK"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 8; font.weight: Font.Bold; color: "#A68B58" }
                                    }
                                }
                            }

                            MouseArea {
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: Config.setPolarity("dark")
                            }
                        }

                        // Light Plate: Rag Parchment (☉)
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: 2
                            color: "#F5F0E8"
                            border.width: Config.isLight ? 2 : 1
                            border.color: Config.isLight ? Config.colors.accent : Config.colors.borderInactive
                            clip: true

                            ColumnLayout {
                                anchors.fill: parent
                                spacing: 0

                                // Upper Plate w/ Dark-Ink Andrew Bell Sol Medallion
                                Item {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    Rectangle {
                                        anchors.fill: parent
                                        gradient: Gradient {
                                            GradientStop { position: 0.0; color: "#F5F0E8" }
                                            GradientStop { position: 1.0; color: "#E6DEC9" }
                                        }
                                    }
                                    Rectangle {
                                        anchors.centerIn: parent
                                        width: 68; height: 68; radius: 34
                                        color: Qt.rgba(0.96, 0.94, 0.91, 0.72)
                                        border.width: 1; border.color: "#26352A"
                                        Rectangle {
                                            anchors.fill: parent; anchors.margins: 5; radius: 29
                                            color: "transparent"; border.width: 1; border.color: "#816420"; opacity: 0.55
                                        }
                                        Image {
                                            anchors.centerIn: parent; width: 34; height: 34
                                            source: Config.glyphPath("bell_sol.png", true)
                                            fillMode: Image.PreserveAspectFit; smooth: true
                                        }
                                    }
                                }

                                // Fixed-height 5-swatch OKLCH strip
                                Item {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 9
                                    Layout.minimumHeight: 9
                                    Layout.maximumHeight: 9
                                    Row {
                                        anchors.fill: parent
                                        Repeater {
                                            model: ["#F5F0E8", "#EBE4D7", "#26352A", "#816420", "#396044"]
                                            Rectangle {
                                                required property string modelData
                                                width: parent.width / 5
                                                height: parent.height
                                                color: modelData
                                            }
                                        }
                                    }
                                }

                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 30
                                    Layout.minimumHeight: 30
                                    Layout.maximumHeight: 30
                                    color: "#EBE4D7"
                                    RowLayout {
                                        anchors.fill: parent; anchors.leftMargin: 9; anchors.rightMargin: 9
                                        Text { text: "Rag Parchment"; font.family: "FreeSans"; font.pixelSize: 11; font.weight: Font.Bold; color: "#29231C" }
                                        Item { Layout.fillWidth: true }
                                        Text { text: "LIGHT"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 8; font.weight: Font.Bold; color: "#26352A" }
                                    }
                                }
                            }

                            MouseArea {
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: Config.setPolarity("light")
                            }
                        }
                    }

                    // Footer: Solar Auto-Polarity Toggle + Manual Toggle
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 24
                        Layout.minimumHeight: 24
                        Layout.maximumHeight: 24
                        spacing: 6

                        Text {
                            text: "SYNC: GTK · HYPR · ZED · ZEN · GHOSTTY"
                            font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 8; color: Config.colors.dim
                        }

                        Item { Layout.fillWidth: true }

                        Rectangle {
                            Layout.preferredHeight: 22
                            Layout.preferredWidth: autoTxt.implicitWidth + 14
                            radius: 1
                            color: Config.isAutoPolarity ? Config.colors.accent : Config.colors.bgVoid
                            border.width: 1
                            border.color: Config.colors.accent
                            Text {
                                id: autoTxt; anchors.centerIn: parent
                                text: Config.isAutoPolarity ? "AUTO · SOLAR ✓" : "AUTO · SOLAR"
                                font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 8; font.weight: Font.Bold
                                color: Config.isAutoPolarity ? Config.colors.onAccent : Config.colors.accent
                            }
                            MouseArea {
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: Config.setAutoPolarity()
                            }
                        }

                        Rectangle {
                            Layout.preferredHeight: 22
                            Layout.preferredWidth: togTxt.implicitWidth + 14
                            radius: 1
                            color: Config.colors.bgVoid; border.width: 1; border.color: Config.colors.borderInactive
                            Text {
                                id: togTxt; anchors.centerIn: parent; text: "FLIP ⇄"
                                font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 8; font.weight: Font.Bold
                                color: Config.colors.ink
                            }
                            MouseArea {
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: Config.togglePolarity()
                            }
                        }
                    }
                }
            }
        }
    }
}
