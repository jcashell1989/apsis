import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.SystemTray
import Quickshell.Services.UPower

Scope {
    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: bar
            required property var modelData
            screen: modelData
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.namespace: "apsis:topbar"
            anchors { top: true; left: true; right: true }
            implicitHeight: 28
            exclusiveZone: 28
            color: Config.colors.bgVoid

            // Crisp 1px gilt/pine bottom hairline
            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: 1
                color: Config.colors.accent
                opacity: 0.45
            }

            // Left: Interactive DSKY Annunciator Lamps + Clickable Workspaces + Focused Window Title
            Row {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 10
                spacing: 5

                Repeater {
                    model: (Config.vpnLampEnabled
                        ? [{ id: "vpn", label: Config.vpnLampLabel, active: Config.vpnOk, col: Config.colors.sage }]
                        : []).concat([
                        { id: "net",  label: "NET",  active: Config.netOk,      col: Config.colors.slate },
                        { id: "pwr",  label: "PWR",  active: true,              col: Config.colors.accent },
                        { id: "alrt", label: "ALRT", active: Config.alrtActive, col: Config.colors.seal }
                    ])
                    Rectangle {
                        required property var modelData
                        height: 18
                        width: lampTxt.implicitWidth + 10
                        radius: 1
                        color: modelData.active ? modelData.col : (lampHov.hovered ? Config.colors.bgElev : "transparent")
                        border.width: 1
                        border.color: (modelData.active || lampHov.hovered) ? modelData.col : Config.colors.borderInactive
                        opacity: (modelData.active || lampHov.hovered) ? 1.0 : 0.55

                        Text {
                            id: lampTxt
                            anchors.centerIn: parent
                            text: modelData.label
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 9
                            font.weight: Font.Bold
                            font.letterSpacing: 0.5
                            color: modelData.active ? Config.colors.onAccent : Config.colors.dim
                        }

                        HoverHandler { id: lampHov; cursorShape: Qt.PointingHandCursor }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                if (modelData.id === "vpn" || modelData.id === "net") {
                                    Config.openControlPanel("net");
                                } else if (modelData.id === "pwr") {
                                    const next = !Config.powerMenuOpen;
                                    Config.closePopups();
                                    Config.powerMenuOpen = next;
                                } else {
                                    Config.openControlPanel("sys");
                                }
                            }
                        }
                    }
                }

                Rectangle {
                    width: 1
                    height: 14
                    anchors.verticalCenter: parent.verticalCenter
                    color: Config.colors.borderInactive
                    opacity: 0.6
                }

                // Compact Clickable Roman Workspace Strip (scroll wheel also cycles workspaces)
                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 3
                    Repeater {
                        model: [1, 2, 3, 4]
                        Rectangle {
                            required property int modelData
                            readonly property bool isActive: Hyprland.focusedWorkspace && Hyprland.focusedWorkspace.id === modelData
                            height: 18
                            width: Math.max(20, wsTxt.implicitWidth + 10)
                            radius: 1
                            color: isActive ? Config.colors.accent : (wsHov.hovered ? Config.colors.bgElev : "transparent")
                            border.width: 1
                            border.color: isActive ? Config.colors.accent : (wsHov.hovered ? Config.colors.borderInactive : "transparent")

                            Text {
                                id: wsTxt
                                anchors.centerIn: parent
                                text: Config.romanNumeral(modelData)
                                font.family: "Cormorant SC"
                                font.pixelSize: 11
                                font.weight: Font.Bold
                                color: isActive ? Config.colors.onAccent : Config.colors.muted
                            }

                            HoverHandler { id: wsHov; cursorShape: Qt.PointingHandCursor }
                            MouseArea {
                                anchors.fill: parent
                                onClicked: Hyprland.dispatch('hl.dsp.focus({workspace = "' + modelData + '"})')
                                onWheel: wheel => {
                                    const cur = Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 1;
                                    const nxt = wheel.angleDelta.y > 0 ? Math.max(1, cur - 1) : Math.min(9, cur + 1);
                                    Hyprland.dispatch('hl.dsp.focus({workspace = "' + nxt + '"})');
                                }
                            }
                        }
                    }
                }

                Rectangle {
                    visible: Config.activeWindowTitle.length > 0
                    width: 1
                    height: 14
                    anchors.verticalCenter: parent.verticalCenter
                    color: Config.colors.borderInactive
                    opacity: 0.6
                }

                // Live Focused Window Title
                Text {
                    visible: Config.activeWindowTitle.length > 0
                    anchors.verticalCenter: parent.verticalCenter
                    text: Config.activeWindowTitle
                    font.family: "FreeSans"
                    font.pixelSize: 11
                    color: Config.colors.muted
                    elide: Text.ElideRight
                    width: Math.min(implicitWidth, bar.width * 0.22)
                }
            }

            // Center: Clickable Roman Small-Caps Date & Clock → Ephemeris & Calendar Popover
            Rectangle {
                anchors.centerIn: parent
                height: 22
                width: clockTxt.implicitWidth + 18
                radius: 2
                color: (Config.calendarOpen || clockHov.hovered) ? Config.colors.bgElev : "transparent"
                border.width: 1
                border.color: (Config.calendarOpen || clockHov.hovered) ? Config.colors.accent : "transparent"

                Text {
                    id: clockTxt
                    anchors.centerIn: parent
                    text: Config.clockTopBar
                    font.family: "Cormorant SC"
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                    font.letterSpacing: 2.2
                    color: Config.colors.ink
                }

                HoverHandler { id: clockHov; cursorShape: Qt.PointingHandCursor }
                MouseArea {
                    anchors.fill: parent
                    onClicked: Config.toggleCalendar()
                }
            }

            // Right: Interactive Telemetry (btop, volume wheel/mute/mixer, solar polarity toggle) + System Tray
            Row {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.rightMargin: 10
                spacing: 6

                // CPU & MEM pill (click → ghostty -e btop)
                Rectangle {
                    height: 20
                    width: statTxt.implicitWidth + 12
                    radius: 1
                    color: statHov.hovered ? Config.colors.bgElev : "transparent"
                    border.width: 1
                    border.color: statHov.hovered ? Config.colors.accent : "transparent"
                    Text {
                        id: statTxt
                        anchors.centerIn: parent
                        text: "CPU " + Config.cpuPct + "% · MEM " + Config.memPct + "%"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 10
                        color: Config.colors.muted
                    }
                    HoverHandler { id: statHov; cursorShape: Qt.PointingHandCursor }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: Quickshell.execDetached(Config.monitorCommand)
                    }
                }

                // VOL pill (click → mute, right-click → MIX panel, wheel → volume up/down w/ OSD)
                Rectangle {
                    height: 20
                    width: volTxt.implicitWidth + 12
                    radius: 1
                    color: volHov.hovered ? Config.colors.bgElev : "transparent"
                    border.width: 1
                    border.color: volHov.hovered ? Config.colors.accent : "transparent"
                    Text {
                        id: volTxt
                        anchors.centerIn: parent
                        text: "VOL " + (Config.muted ? "MUTE" : (Config.volPct + "%"))
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 10
                        color: Config.muted ? Config.colors.seal : Config.colors.muted
                    }
                    HoverHandler { id: volHov; cursorShape: Qt.PointingHandCursor }
                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: mouse => {
                            if (mouse.button === Qt.RightButton) {
                                Config.openControlPanel("mix");
                            } else {
                                Quickshell.execDetached(["apsis-osd", "vol-mute"]);
                            }
                        }
                        onWheel: wheel => {
                            if (wheel.angleDelta.y > 0) Quickshell.execDetached(["apsis-osd", "vol-up"]);
                            else if (wheel.angleDelta.y < 0) Quickshell.execDetached(["apsis-osd", "vol-down"]);
                        }
                    }
                }

                // Battery pill (laptops only)
                Rectangle {
                    visible: UPower.displayDevice && UPower.displayDevice.isPresent
                    height: 20
                    width: batTxt.implicitWidth + 12
                    radius: 1
                    color: batHov.hovered ? Config.colors.bgElev : "transparent"
                    border.width: 1
                    border.color: batHov.hovered ? Config.colors.accent : "transparent"
                    Text {
                        id: batTxt
                        anchors.centerIn: parent
                        text: UPower.displayDevice ? ("BAT " + Math.round(UPower.displayDevice.percentage * 100) + "%") : ""
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 10
                        color: Config.colors.muted
                    }
                    HoverHandler { id: batHov; cursorShape: Qt.PointingHandCursor }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: Config.openControlPanel("sys")
                    }
                }

                // Polarity / Solar Mode pill (left-click → Polarity Folio, right-click → flip polarity)
                Rectangle {
                    height: 20
                    width: polTxt.implicitWidth + 12
                    radius: 1
                    color: (Config.polarityOpen || polHov.hovered) ? Config.colors.bgElev : "transparent"
                    border.width: 1
                    border.color: (Config.polarityOpen || polHov.hovered) ? Config.colors.accent : Config.colors.borderInactive
                    Text {
                        id: polTxt
                        anchors.centerIn: parent
                        text: (Config.isLight ? "☉" : "☽") + (Config.isAutoPolarity ? " AUTO" : "")
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 10
                        font.weight: Font.Bold
                        color: Config.colors.accent
                    }
                    HoverHandler { id: polHov; cursorShape: Qt.PointingHandCursor }
                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: mouse => {
                            if (mouse.button === Qt.RightButton) {
                                Config.togglePolarity();
                            } else {
                                const next = !Config.polarityOpen;
                                Config.closePopups();
                                Config.polarityOpen = next;
                            }
                        }
                    }
                }

                // System Tray icons
                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 5
                    Repeater {
                        model: SystemTray.items
                        Item {
                            required property var modelData
                            width: 16
                            height: 16
                            Image {
                                anchors.fill: parent
                                source: modelData.icon
                                fillMode: Image.PreserveAspectFit
                                smooth: true
                            }
                            MouseArea {
                                anchors.fill: parent
                                acceptedButtons: Qt.LeftButton | Qt.RightButton
                                cursorShape: Qt.PointingHandCursor
                                onClicked: mouse => {
                                    if (mouse.button === Qt.LeftButton) modelData.activate();
                                    else modelData.secondaryActivate();
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
