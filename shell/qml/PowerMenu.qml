import QtQuick
import Quickshell
import Quickshell.Wayland

// Concentric-Rounded Tarot Power Menu (PowerMenu.qml lineage, locked):
// 14px concentric tray matching the Tarot cards' squircle corners + smooth hover lift.
PanelWindow {
    id: root
    visible: Config.powerMenuOpen
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "apsis:panel"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: Config.isLight ? Qt.rgba(0.96, 0.94, 0.91, 0.20) : Qt.rgba(0.04, 0.06, 0.04, 0.35)

    MouseArea {
        anchors.fill: parent
        onClicked: Config.powerMenuOpen = false
    }

    Item {
        anchors.centerIn: parent
        width: 448
        height: 278

        MouseArea { anchors.fill: parent }

        // Concentric rounded tray
        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: 244
            radius: 14
            color: Config.isLight ? Qt.rgba(0.92, 0.89, 0.84, 0.86) : Qt.rgba(0.15, 0.21, 0.16, 0.82)
            border.width: 1
            border.color: Config.colors.accent
            clip: true

            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.leftMargin: 1
                anchors.rightMargin: 1
                anchors.bottomMargin: 1
                height: 32
                bottomLeftRadius: 13
                bottomRightRadius: 13
                color: Config.colors.bgVoid
                Rectangle {
                    anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                    height: 1; color: Config.colors.accent; opacity: 0.4
                }
                Row {
                    anchors.fill: parent
                    Repeater {
                        model: [
                            { label: "HIBERNATE", col: Config.colors.slate },
                            { label: "REBOOT",    col: Config.colors.accent },
                            { label: "POWEROFF",  col: Config.colors.seal }
                        ]
                        Item {
                            required property var modelData
                            width: parent.width / 3
                            height: parent.height
                            Text {
                                anchors.centerIn: parent
                                text: modelData.label
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 10
                                font.weight: Font.Bold
                                font.letterSpacing: 1.2
                                color: modelData.col
                            }
                        }
                    }
                }
            }
        }

        // Three OKLCH-recolored Tarot cards with generous padding and smooth hover lift
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 42
            spacing: 16

            Repeater {
                model: [
                    { img: "tarot_card_hibernate.svg", cmd: ["systemctl", "suspend-then-hibernate"] },
                    { img: "tarot_card_reboot.svg",    cmd: ["systemctl", "reboot"] },
                    { img: "tarot_card_poweroff.svg",  cmd: ["systemctl", "poweroff"] }
                ]
                Item {
                    required property var modelData
                    width: 128
                    height: 194

                    Image {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 124
                        height: 188
                        source: Config.assetDir + "/tarot/" + modelData.img
                        fillMode: Image.PreserveAspectFit
                        smooth: true
                        y: cardHov.hovered ? -18 : 0
                        Behavior on y { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

                        HoverHandler { id: cardHov; cursorShape: Qt.PointingHandCursor }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                Config.powerMenuOpen = false;
                                Quickshell.execDetached(modelData.cmd);
                            }
                        }
                    }
                }
            }
        }
    }
}
