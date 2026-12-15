import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

// Top-center Ephemeris & Calendar Popover (toggled by clicking the TopBar Roman clock).
PanelWindow {
    id: root
    visible: Config.calendarOpen
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "apsis:panel"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"

    property int viewYear: (new Date()).getFullYear()
    property int viewMonth: (new Date()).getMonth() // 0..11

    onVisibleChanged: {
        if (visible) {
            const now = new Date();
            viewYear = now.getFullYear();
            viewMonth = now.getMonth();
        }
    }

    readonly property var monthNames: [
        "JANUARY", "FEBRUARY", "MARCH", "APRIL", "MAY", "JUNE",
        "JULY", "AUGUST", "SEPTEMBER", "OCTOBER", "NOVEMBER", "DECEMBER"
    ]

    readonly property var calendarCells: {
        const firstDay = new Date(viewYear, viewMonth, 1).getDay();
        const daysInMonth = new Date(viewYear, viewMonth + 1, 0).getDate();
        const today = new Date();
        const isCurrentMonth = (today.getFullYear() === viewYear && today.getMonth() === viewMonth);
        const cells = [];
        for (let i = 0; i < firstDay; i++) cells.push({ day: 0, isToday: false });
        for (let d = 1; d <= daysInMonth; d++) cells.push({ day: d, isToday: isCurrentMonth && d === today.getDate() });
        while (cells.length % 7 !== 0) cells.push({ day: 0, isToday: false });
        return cells;
    }

    MouseArea {
        anchors.fill: parent
        onClicked: Config.calendarOpen = false
    }

    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 40
        width: 340
        height: 318
        radius: 2
        color: Config.isLight ? Qt.rgba(0.92, 0.89, 0.84, 0.92) : Qt.rgba(0.15, 0.21, 0.16, 0.90)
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
                Layout.preferredHeight: 34
                Layout.minimumHeight: 34
                Layout.maximumHeight: 34
                color: Config.colors.bgVoid
                Rectangle {
                    anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
                    height: 1; color: Config.colors.accent; opacity: 0.45
                }
                RowLayout {
                    anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12
                    Text {
                        text: "‹"
                        font.family: "FreeSans"; font.pixelSize: 16; font.weight: Font.Bold; color: Config.colors.accent
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (root.viewMonth === 0) { root.viewMonth = 11; root.viewYear -= 1; }
                                else root.viewMonth -= 1;
                            }
                        }
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: root.monthNames[root.viewMonth] + " · " + Config.romanNumeral(root.viewYear)
                        font.family: "Cormorant SC"; font.pixelSize: 13; font.weight: Font.Bold; font.letterSpacing: 1.8
                        color: Config.colors.ink
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: "›"
                        font.family: "FreeSans"; font.pixelSize: 16; font.weight: Font.Bold; color: Config.colors.accent
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (root.viewMonth === 11) { root.viewMonth = 0; root.viewYear += 1; }
                                else root.viewMonth += 1;
                            }
                        }
                    }
                }
            }

            // Inset Calendar + Solar Ephemeris Body
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.margins: 8
                radius: 1
                color: Config.colors.bg
                border.width: 1
                border.color: Config.colors.accent

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 8

                    // Weekday Headers
                    Row {
                        Layout.fillWidth: true
                        Repeater {
                            model: ["SU", "MO", "TU", "WE", "TH", "FR", "SA"]
                            Text {
                                required property string modelData
                                width: parent.width / 7
                                horizontalAlignment: Text.AlignHCenter
                                text: modelData
                                font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 9; font.weight: Font.Bold
                                color: Config.colors.accent
                            }
                        }
                    }

                    // Month Grid
                    Grid {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        columns: 7
                        rowSpacing: 2
                        Repeater {
                            model: root.calendarCells
                            Item {
                                required property var modelData
                                width: parent.width / 7
                                height: 26
                                Rectangle {
                                    anchors.centerIn: parent
                                    width: 24; height: 24; radius: 12
                                    color: modelData.isToday ? Config.colors.accent : "transparent"
                                    Text {
                                        anchors.centerIn: parent
                                        text: modelData.day > 0 ? String(modelData.day) : ""
                                        font.family: "JetBrainsMono Nerd Font"
                                        font.pixelSize: 10
                                        font.weight: modelData.isToday ? Font.Bold : Font.Normal
                                        color: modelData.isToday ? Config.colors.onAccent : Config.colors.ink
                                    }
                                }
                            }
                        }
                    }

                    // Ephemeris Footer (Weather + Solar Day/Night Schedule)
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 46
                        Layout.minimumHeight: 46
                        Layout.maximumHeight: 46
                        radius: 1
                        color: Config.colors.bgVoid
                        border.width: 1
                        border.color: Config.colors.borderInactive

                        RowLayout {
                            anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10
                            Column {
                                spacing: 2
                                Text {
                                    text: Config.weatherEnabled
                                        ? ((Config.weatherLoaded ? (Math.round(Config.weatherTemp) + Config.tempUnitLabel + " · ") : "") + Config.weatherDesc)
                                        : (Config.isLight ? "Rag Parchment" : "Georgian Paint")
                                    font.family: "FreeSans"; font.pixelSize: 11; font.weight: Font.Bold; color: Config.colors.ink
                                }
                                Text {
                                    text: Config.weatherEnabled
                                        ? ("☉ " + Config.sunriseStr + "  ·  ☽ " + Config.sunsetStr + "  ·  " + Math.round(Config.weatherWind) + " " + Config.windUnitLabel)
                                        : "Set apsis.location for solar ephemeris"
                                    font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 8; color: Config.colors.dim
                                }
                            }
                            Item { Layout.fillWidth: true }
                            Rectangle {
                                Layout.preferredHeight: 22
                                Layout.preferredWidth: epPolTxt.implicitWidth + 12
                                radius: 1
                                color: Config.isAutoPolarity ? Config.colors.accent : Config.colors.bg
                                border.width: 1; border.color: Config.colors.accent
                                Text {
                                    id: epPolTxt; anchors.centerIn: parent
                                    text: Config.isAutoPolarity ? "SOLAR AUTO" : (Config.isLight ? "LIGHT" : "DARK")
                                    font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 8; font.weight: Font.Bold
                                    color: Config.isAutoPolarity ? Config.colors.onAccent : Config.colors.accent
                                }
                                MouseArea {
                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                    onClicked: { Config.closePopups(); Config.polarityOpen = true; }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
