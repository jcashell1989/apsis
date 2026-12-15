import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

// Bottom-center floating slide-rule Hardware OSD (Volume & Brightness).
PanelWindow {
    id: root
    visible: false
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "apsis:panel"
    exclusionMode: ExclusionMode.Ignore
    anchors { bottom: true }
    margins { bottom: 132 }
    implicitWidth: 280
    implicitHeight: 46
    color: "transparent"

    property string osdLabel: "VOL"
    property int osdValue: 0

    function trigger(label, value) {
        osdLabel = label;
        osdValue = Math.max(0, Math.min(100, value));
        visible = true;
        hideTimer.restart();
    }

    Timer {
        id: hideTimer
        interval: 1800
        repeat: false
        onTriggered: root.visible = false
    }

    Rectangle {
        anchors.fill: parent
        radius: 2
        color: Config.isLight ? Qt.rgba(0.92, 0.89, 0.84, 0.82) : Qt.rgba(0.15, 0.21, 0.16, 0.78)
        border.width: 1
        border.color: Config.colors.accent

        Rectangle {
            anchors.fill: parent
            anchors.margins: 5
            radius: 1
            color: Config.colors.bg
            border.width: 1
            border.color: Config.colors.borderInactive

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 10
                spacing: 10

                Text {
                    text: root.osdLabel
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 10
                    font.weight: Font.Bold
                    font.letterSpacing: 1.0
                    color: Config.colors.accent
                    Layout.preferredWidth: 34
                }

                Item {
                    Layout.fillWidth: true
                    height: 12
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width
                        height: 4
                        color: Config.colors.bgVoid
                        border.width: 1
                        border.color: Config.colors.borderInactive
                        Rectangle {
                            anchors.left: parent.left
                            anchors.top: parent.top
                            anchors.bottom: parent.bottom
                            width: parent.width * (root.osdValue / 100.0)
                            color: Config.colors.accent
                        }
                    }
                }

                Text {
                    text: root.osdValue + "%"
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 10
                    font.weight: Font.Bold
                    color: Config.colors.ink
                    Layout.preferredWidth: 34
                    horizontalAlignment: Text.AlignRight
                }
            }
        }
    }
}
