import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Concept B · Orbital Almanac (Split Folio) Application Launcher:
// Spacious 920×560 folio, tightened Apsis (IV) header, real desktop app icons (with crisp monogram fallback),
// scrollable ListView with clean clipping, corner-tucked ghostly Voyager 1977 Pulsar Map watermark, /calc & /clip tabs.
PanelWindow {
    id: root
    visible: Config.launcherOpen
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "apsis:panel"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: Config.isLight ? Qt.rgba(0.96, 0.94, 0.91, 0.28) : Qt.rgba(0.04, 0.06, 0.04, 0.46)

    property string activeTab: "ALL" // "ALL" | "PINNED" | "/CALC" | "/CLIP"
    property string query: ""
    property int selectedIdx: 0
    property var clipEntries: []

    readonly property var pinnedNames: Config.pinnedApps

    function iconUrl(iconName) {
        if (!iconName || iconName.length === 0) return "";
        if (iconName.startsWith("/") || iconName.startsWith("file://")) {
            return iconName.startsWith("/") ? ("file://" + iconName) : iconName;
        }
        return Quickshell.iconPath(iconName, true);
    }

    function appMonogram(name) {
        if (!name || name.length === 0) return "?";
        const parts = name.trim().split(/\s+/);
        if (parts.length >= 2) return (parts[0][0] + parts[1][0]).toUpperCase();
        return name.slice(0, 2).toUpperCase();
    }

    onVisibleChanged: {
        if (visible) {
            query = "";
            selectedIdx = 0;
            activeTab = "ALL";
            searchInput.forceActiveFocus();
            clipProc.running = true;
        }
    }

    onSelectedIdxChanged: {
        if (appListView.visible && selectedIdx >= 0 && selectedIdx < appListView.count) {
            appListView.positionViewAtIndex(selectedIdx, ListView.Contain);
        }
    }

    Process {
        id: clipProc
        command: ["sh", "-c", "cliphist list 2>/dev/null | head -n 20"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.clipEntries = text.trim().split("\n").filter(s => s.length > 0);
            }
        }
    }

    readonly property var filteredApps: {
        const all = DesktopEntries.applications.values.filter(app => !app.noDisplay);
        const q = query.trim().toLowerCase();
        if (activeTab === "/CALC" || q.startsWith("=")) return [];
        if (activeTab === "/CLIP") return [];

        let list = all;
        if (activeTab === "PINNED") {
            list = all.filter(app => {
                const n = (app.name || "").toLowerCase();
                const id = (app.id || "").toLowerCase();
                return pinnedNames.some(p => {
                    const needle = String(p).toLowerCase();
                    return needle.length > 0 && (n.indexOf(needle) >= 0 || id.indexOf(needle) >= 0);
                });
            });
        }
        if (q.length > 0) {
            list = list.filter(app =>
                (app.name || "").toLowerCase().indexOf(q) >= 0 ||
                (app.comment || "").toLowerCase().indexOf(q) >= 0 ||
                (app.genericName || "").toLowerCase().indexOf(q) >= 0 ||
                (app.id || "").toLowerCase().indexOf(q) >= 0
            );
        }
        list.sort((a, b) => (a.name || "").localeCompare(b.name || ""));
        return list;
    }

    readonly property string calcResult: {
        const expr = query.replace(/^=/, "").trim();
        if (!expr || !/^[0-9+\-*/().\s%^]+$/.test(expr)) return "";
        try {
            const val = Function("return (" + expr.replace(/\^/g, "**") + ")")();
            return (typeof val === "number" && isFinite(val)) ? String(val) : "";
        } catch (e) {
            return "";
        }
    }

    readonly property var currentApp: filteredApps.length > 0
        ? filteredApps[Math.min(selectedIdx, filteredApps.length - 1)]
        : null

    function launchSelected() {
        if (activeTab === "/CALC" || query.startsWith("=")) {
            if (calcResult.length > 0) {
                Quickshell.execDetached(["sh", "-c", "printf '%s' " + JSON.stringify(calcResult) + " | wl-copy"]);
                Config.launcherOpen = false;
            }
            return;
        }
        if (activeTab === "/CLIP") {
            if (clipEntries.length > 0) {
                const entry = clipEntries[Math.min(selectedIdx, clipEntries.length - 1)];
                Quickshell.execDetached(["sh", "-c", "printf '%s\\n' " + JSON.stringify(entry) + " | cliphist decode | wl-copy"]);
                Config.launcherOpen = false;
            }
            return;
        }
        if (currentApp) {
            currentApp.execute();
            Config.launcherOpen = false;
        }
    }

    // Click outside to close
    MouseArea {
        anchors.fill: parent
        onClicked: Config.launcherOpen = false
    }

    // Concept B Split Folio Frame (scaled generously for 1440p/4K workstations)
    Rectangle {
        id: frame
        anchors.centerIn: parent
        width: Math.min(Math.round(parent.width * 0.62), 920)
        height: Math.min(Math.round(parent.height * 0.64), 560)
        radius: 2
        color: Config.colors.bg
        border.width: 1
        border.color: Config.colors.accent
        clip: true

        MouseArea { anchors.fill: parent }

        // Inset double-hairline bookplate rule
        Rectangle {
            anchors.fill: parent
            anchors.margins: 4
            radius: 1
            color: "transparent"
            border.width: 1
            border.color: Config.colors.accent
            opacity: 0.18
            z: 20
        }

        ColumnLayout {
            anchors.fill: parent
            spacing: 0

            // Top Header: Tightened Apsis (IV) + INDEX PROGRAMMATA + Provider Tabs
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 44
                Layout.minimumHeight: 44
                Layout.maximumHeight: 44
                color: Config.colors.bgVoid
                Rectangle {
                    anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
                    height: 1; color: Config.colors.accent; opacity: 0.35
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 18
                    anchors.rightMargin: 16

                    Row {
                        spacing: 4
                        Layout.alignment: Qt.AlignVCenter
                        Text {
                            text: "Apsis"
                            font.family: "FreeSans"
                            font.pixelSize: 20
                            font.weight: Font.Black
                            font.letterSpacing: -1.0
                            color: Config.colors.accent
                        }
                        Rectangle {
                            width: 18; height: 18; radius: 9
                            anchors.verticalCenter: parent.verticalCenter
                            color: Config.colors.accent
                            Text {
                                anchors.centerIn: parent
                                text: "IV"
                                font.family: "FreeSans"
                                font.pixelSize: 8
                                font.weight: Font.Bold
                                color: Config.colors.onAccent
                            }
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            leftPadding: 10
                            text: "INDEX PROGRAMMATA"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 10
                            font.letterSpacing: 1.5
                            color: Config.colors.dim
                        }
                    }

                    Item { Layout.fillWidth: true }

                    Row {
                        spacing: 5
                        Repeater {
                            model: ["ALL", "PINNED", "/CALC", "/CLIP"]
                            Rectangle {
                                required property string modelData
                                height: 24
                                width: tabLbl.implicitWidth + 18
                                radius: 1
                                color: root.activeTab === modelData ? Config.colors.bg : "transparent"
                                border.width: 1
                                border.color: root.activeTab === modelData ? Config.colors.accent : "transparent"
                                Text {
                                    id: tabLbl
                                    anchors.centerIn: parent
                                    text: modelData
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 10
                                    font.weight: root.activeTab === modelData ? Font.Bold : Font.Normal
                                    color: root.activeTab === modelData ? Config.colors.accent : Config.colors.dim
                                }
                                MouseArea {
                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                    onClicked: { root.activeTab = modelData; root.selectedIdx = 0; }
                                }
                            }
                        }
                    }
                }
            }

            // Search Bar Row
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 48
                Layout.minimumHeight: 48
                Layout.maximumHeight: 48
                color: Config.colors.bg
                Rectangle {
                    anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
                    height: 1; color: Config.colors.accent; opacity: 0.3
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 18
                    anchors.rightMargin: 16
                    spacing: 12

                    Rectangle {
                        width: 24; height: 24; radius: 1
                        color: "transparent"
                        border.width: 1
                        border.color: Config.colors.accent
                        Text {
                            anchors.centerIn: parent
                            text: "/"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 13; font.weight: Font.Bold
                            color: Config.colors.accent
                        }
                    }

                    TextInput {
                        id: searchInput
                        Layout.fillWidth: true
                        font.family: "FreeSans"
                        font.pixelSize: 16
                        color: Config.colors.ink
                        selectionColor: Config.colors.accent
                        selectedTextColor: Config.colors.onAccent
                        text: root.query
                        onTextChanged: {
                            root.query = text;
                            root.selectedIdx = 0;
                        }
                        Keys.onEscapePressed: Config.launcherOpen = false
                        Keys.onReturnPressed: root.launchSelected()
                        Keys.onEnterPressed: root.launchSelected()
                        Keys.onDownPressed: {
                            const max = root.activeTab === "/CLIP" ? root.clipEntries.length : root.filteredApps.length;
                            if (max > 0) root.selectedIdx = (root.selectedIdx + 1) % max;
                        }
                        Keys.onUpPressed: {
                            const max = root.activeTab === "/CLIP" ? root.clipEntries.length : root.filteredApps.length;
                            if (max > 0) root.selectedIdx = (root.selectedIdx - 1 + max) % max;
                        }
                        Keys.onTabPressed: {
                            const tabs = ["ALL", "PINNED", "/CALC", "/CLIP"];
                            root.activeTab = tabs[(tabs.indexOf(root.activeTab) + 1) % tabs.length];
                            root.selectedIdx = 0;
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.activeTab === "/CALC" ? "Type expression (e.g. 3840 / 2)..." : "Search applications, =calc, /clip..."
                            font.family: "FreeSans"; font.pixelSize: 15
                            color: Config.colors.dim
                            visible: !searchInput.text
                        }
                    }

                    Rectangle {
                        width: 40; height: 22; radius: 1
                        color: "transparent"; border.width: 1; border.color: Config.colors.borderInactive
                        Text {
                            anchors.centerIn: parent; text: "ESC"
                            font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 9; color: Config.colors.dim
                        }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: Config.launcherOpen = false
                        }
                    }
                }
            }

            // Split Folio Body (1.42fr Scrollable Indexed List | 1fr Specimen Pane w/ Voyager Pulsar Map)
            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 0

                // Left Column: Clipped Scrollable Numbered Index + Real Desktop App Logos
                Item {
                    Layout.fillHeight: true
                    Layout.preferredWidth: Math.round(frame.width * 0.585)
                    Layout.minimumWidth: Math.round(frame.width * 0.585)
                    Layout.maximumWidth: Math.round(frame.width * 0.585)
                    clip: true

                    // /CALC Result Display
                    Rectangle {
                        visible: root.activeTab === "/CALC" || root.query.startsWith("=")
                        anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                        anchors.margins: 12
                        height: 86; radius: 2
                        color: Config.colors.bgElev
                        border.width: 1; border.color: Config.colors.accent
                        Column {
                            anchors.centerIn: parent; spacing: 4
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: root.calcResult.length > 0 ? root.calcResult : "—"
                                font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 28; font.weight: Font.Bold
                                color: Config.colors.accent
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: "PRESS ↵ TO COPY RESULT"
                                font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 9; color: Config.colors.dim
                            }
                        }
                    }

                    // /CLIP Scrollable History List
                    ListView {
                        visible: root.activeTab === "/CLIP"
                        anchors.fill: parent
                        anchors.margins: 10
                        clip: true
                        spacing: 3
                        model: root.clipEntries
                        delegate: Rectangle {
                            required property string modelData
                            required property int index
                            readonly property bool isSel: index === root.selectedIdx
                            width: ListView.view.width; height: 44; radius: 2
                            color: isSel ? Config.colors.accent : (clipHov.hovered ? Config.colors.bgElev : "transparent")
                            RowLayout {
                                anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12; spacing: 10
                                Text {
                                    text: "#" + String(index + 1).padStart(2, "0")
                                    font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11; font.weight: Font.Bold
                                    color: isSel ? Config.colors.onAccent : Config.colors.dim
                                }
                                Text {
                                    Layout.fillWidth: true; elide: Text.ElideRight
                                    text: modelData.replace(/^[0-9]+\t/, "")
                                    font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11
                                    color: isSel ? Config.colors.onAccent : Config.colors.ink
                                }
                            }
                            HoverHandler { id: clipHov; cursorShape: Qt.PointingHandCursor }
                            MouseArea {
                                anchors.fill: parent
                                onClicked: { root.selectedIdx = index; root.launchSelected(); }
                            }
                        }
                    }

                    // Scrollable Applications List (Real desktop logos + crisp monogram fallback!)
                    ListView {
                        id: appListView
                        visible: root.activeTab !== "/CALC" && !root.query.startsWith("=") && root.activeTab !== "/CLIP"
                        anchors.fill: parent
                        anchors.margins: 10
                        clip: true
                        spacing: 3
                        model: root.filteredApps
                        delegate: Rectangle {
                            required property var modelData
                            required property int index
                            readonly property bool isSel: index === root.selectedIdx
                            readonly property string resolvedIcon: root.iconUrl(modelData.icon)
                            width: ListView.view.width
                            height: 50
                            radius: 2
                            color: isSel ? Config.colors.accent : (rowHov.hovered ? Config.colors.bgElev : "transparent")

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 12
                                anchors.rightMargin: 12
                                spacing: 12

                                Text {
                                    text: "#" + String(index + 1).padStart(2, "0")
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 11; font.weight: Font.Bold
                                    color: isSel ? Config.colors.onAccent : Config.colors.dim
                                    Layout.preferredWidth: 28
                                }

                                // Real Desktop App Logo (28×28) with crisp monogram fallback
                                Item {
                                    Layout.preferredWidth: 28
                                    Layout.preferredHeight: 28
                                    Image {
                                        id: rowIcon
                                        anchors.fill: parent
                                        source: resolvedIcon
                                        sourceSize.width: 48
                                        sourceSize.height: 48
                                        fillMode: Image.PreserveAspectFit
                                        smooth: true
                                    }
                                    Rectangle {
                                        visible: rowIcon.status !== Image.Ready
                                        anchors.fill: parent
                                        radius: 2
                                        color: isSel ? Config.colors.bgVoid : Config.colors.bgElev
                                        border.width: 1
                                        border.color: isSel ? Config.colors.onAccent : Config.colors.accent
                                        Text {
                                            anchors.centerIn: parent
                                            text: root.appMonogram(modelData.name)
                                            font.family: "FreeSans"
                                            font.pixelSize: 11
                                            font.weight: Font.Bold
                                            color: Config.colors.accent
                                        }
                                    }
                                }

                                Column {
                                    Layout.fillWidth: true
                                    spacing: 2
                                    Text {
                                        width: parent.width; elide: Text.ElideRight
                                        text: modelData.name || ""
                                        font.family: "FreeSans"; font.pixelSize: 14; font.weight: Font.Bold
                                        color: isSel ? Config.colors.onAccent : Config.colors.ink
                                    }
                                    Text {
                                        width: parent.width; elide: Text.ElideRight
                                        text: modelData.comment || modelData.genericName || modelData.id || ""
                                        font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 9
                                        color: isSel ? Config.colors.onAccent : Config.colors.dim
                                        opacity: isSel ? 0.85 : 1.0
                                    }
                                }

                                Text {
                                    text: "→"
                                    font.family: "FreeSans"; font.pixelSize: 14; font.weight: Font.Bold
                                    color: isSel ? Config.colors.onAccent : Config.colors.dim
                                }
                            }

                            HoverHandler { id: rowHov; cursorShape: Qt.PointingHandCursor }
                            MouseArea {
                                anchors.fill: parent
                                onClicked: { root.selectedIdx = index; root.launchSelected(); }
                            }
                        }
                    }
                }

                // Vertical Hairline Divider
                Rectangle {
                    Layout.fillHeight: true
                    Layout.preferredWidth: 1
                    color: Config.colors.accent
                    opacity: 0.3
                }

                // Right Column: Specimen Detail Pane + Corner-Tucked Ghostly Voyager 1977 Pulsar Map
                Rectangle {
                    Layout.fillHeight: true
                    Layout.fillWidth: true
                    color: Config.colors.bgElev
                    clip: true

                    // Corner-tucked ghostly Voyager 1977 Pulsar Map (polarity-matched ink, rotated -11°)
                    Image {
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.rightMargin: -58
                        anchors.bottomMargin: -62
                        width: 320
                        height: 320
                        rotation: -11
                        source: Config.pulsarMapPath
                        fillMode: Image.PreserveAspectFit
                        opacity: Config.isLight ? 0.16 : 0.24
                        smooth: true
                    }

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 20
                        spacing: 12
                        visible: root.currentApp !== null

                        // Large Specimen Logo Box (68×68)
                        Rectangle {
                            Layout.preferredWidth: 68
                            Layout.preferredHeight: 68
                            radius: 2
                            color: Config.colors.bg
                            border.width: 1; border.color: Config.colors.accent
                            Image {
                                id: previewIcon
                                anchors.centerIn: parent
                                width: 44; height: 44
                                source: root.currentApp ? root.iconUrl(root.currentApp.icon) : ""
                                sourceSize.width: 64
                                sourceSize.height: 64
                                fillMode: Image.PreserveAspectFit
                                smooth: true
                            }
                            Text {
                                visible: previewIcon.status !== Image.Ready
                                anchors.centerIn: parent
                                text: root.currentApp ? root.appMonogram(root.currentApp.name) : ""
                                font.family: "FreeSans"
                                font.pixelSize: 22
                                font.weight: Font.Bold
                                color: Config.colors.accent
                            }
                        }

                        Text {
                            Layout.fillWidth: true; elide: Text.ElideRight
                            text: root.currentApp ? root.currentApp.name : ""
                            font.family: "FreeSans"; font.pixelSize: 19; font.weight: Font.Bold
                            color: Config.colors.ink
                        }

                        Text {
                            Layout.fillWidth: true
                            wrapMode: Text.WordWrap
                            text: root.currentApp
                                ? ("ID: " + (root.currentApp.id || "—") + "\nPROTOCOL: WAYLAND\n" + (root.currentApp.comment || root.currentApp.genericName || "Desktop application"))
                                : ""
                            font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11; lineHeight: 1.5
                            color: Config.colors.muted
                        }

                        Item { Layout.fillHeight: true }

                        Rectangle {
                            Layout.fillWidth: true; Layout.preferredHeight: 1
                            color: Config.colors.accent; opacity: 0.3
                        }

                        Rectangle {
                            Layout.fillWidth: true; Layout.preferredHeight: 34; radius: 2
                            color: Config.colors.bg
                            border.width: 1; border.color: Config.colors.accent
                            RowLayout {
                                anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12
                                Text { text: "Launch Application"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11; font.weight: Font.Bold; color: Config.colors.ink }
                                Item { Layout.fillWidth: true }
                                Text { text: "↵"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 12; color: Config.colors.accent }
                            }
                            MouseArea {
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: root.launchSelected()
                            }
                        }
                    }
                }
            }

            // Footer
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 28
                Layout.minimumHeight: 28
                Layout.maximumHeight: 28
                color: Config.colors.bgVoid
                Rectangle {
                    anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                    height: 1; color: Config.colors.accent; opacity: 0.35
                }
                RowLayout {
                    anchors.fill: parent; anchors.leftMargin: 18; anchors.rightMargin: 18
                    Text {
                        text: "↵ LAUNCH · ↑↓ SELECT · ⇥ TAB · " + root.filteredApps.length + " APPS"
                        font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 9; font.letterSpacing: 0.9
                        color: Config.colors.dim
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: "PLATE: VOYAGER PULSAR MAP"
                        font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 9; font.letterSpacing: 0.9
                        color: Config.colors.accent
                    }
                }
            }
        }
    }
}
