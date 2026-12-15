import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Mpris

// Control Panel (linux-antiquity MainMenu.qml 3-column lineage + native Apsis SYS / NET / MIX sub-views).
PanelWindow {
    id: root
    visible: Config.controlPanelOpen
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "apsis:panel"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"

    readonly property var activePlayer: Mpris.players.values.length > 0 ? Mpris.players.values[0] : null
    property var netDevices: []
    property var wifiNetworks: []
    property string tailscaleIp: ""
    property var audioSinks: []
    property var audioStreams: []

    onVisibleChanged: {
        if (visible) {
            refreshNetwork();
            refreshAudio();
        }
    }

    function refreshNetwork() {
        if (!netProc.running) netProc.running = true;
    }

    function refreshAudio() {
        if (!audioProc.running) audioProc.running = true;
    }

    // Native Network / Wi-Fi / Tailscale collector
    Process {
        id: netProc
        command: [
            "sh", "-c",
            "echo '---DEVS---'; " +
            "nmcli -t -f DEVICE,TYPE,STATE,CONNECTION dev 2>/dev/null | grep -v ':loopback:' | grep -v ':wifi-p2p:' || true; " +
            "echo '---TS---'; " +
            "tailscale ip -4 2>/dev/null | head -n1 || true; " +
            "echo '---WIFI---'; " +
            "nmcli -t -f IN-USE,SSID,SIGNAL,SECURITY dev wifi list --rescan no 2>/dev/null | head -n 8 || true"
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n");
                let sec = "";
                const devs = [];
                const wifis = [];
                let ts = "";
                for (let i = 0; i < lines.length; i++) {
                    const ln = lines[i].trim();
                    if (!ln) continue;
                    if (ln === "---DEVS---") { sec = "devs"; continue; }
                    if (ln === "---TS---") { sec = "ts"; continue; }
                    if (ln === "---WIFI---") { sec = "wifi"; continue; }
                    if (sec === "devs") {
                        const p = ln.split(":");
                        if (p.length >= 3) {
                            devs.push({
                                dev: p[0],
                                type: p[1],
                                state: p[2],
                                conn: p.slice(3).join(":") || "—"
                            });
                        }
                    } else if (sec === "ts") {
                        ts = ln;
                    } else if (sec === "wifi") {
                        const p = ln.split(":");
                        if (p.length >= 3 && p[1].length > 0) {
                            wifis.push({
                                inUse: p[0] === "*",
                                ssid: p[1],
                                signal: p[2],
                                sec: p[3] || "Open"
                            });
                        }
                    }
                }
                root.netDevices = devs;
                root.tailscaleIp = ts;
                root.wifiNetworks = wifis;
            }
        }
    }

    // Native PipeWire Sinks & Streams collector via wpctl status
    Process {
        id: audioProc
        command: [
            "sh", "-c",
            "wpctl status 2>/dev/null | awk '" +
            "/^Audio$/ { inAudio=1; next } " +
            "/^Video$/ { inAudio=0 } " +
            "inAudio && /Sinks:/ { sec=\"sinks\"; next } " +
            "inAudio && /Sources:/ { sec=\"\"; next } " +
            "inAudio && /Streams:/ { sec=\"streams\"; next } " +
            "inAudio && sec==\"sinks\" && /[0-9]+\\./ { " +
            "  def = ($0 ~ /\\*/) ? 1 : 0; " +
            "  gsub(/^[[:space:]│├└─*]+/, \"\"); " +
            "  id = $1; sub(/\\.$/, \"\", id); " +
            "  sub(/^[0-9]+\\.[[:space:]]*/, \"\"); " +
            "  print \"SINK|\" def \"|\" id \"|\" $0 " +
            "} " +
            "inAudio && sec==\"streams\" && /[0-9]+\\./ { " +
            "  gsub(/^[[:space:]│├└─*]+/, \"\"); " +
            "  id = $1; sub(/\\.$/, \"\", id); " +
            "  sub(/^[0-9]+\\.[[:space:]]*/, \"\"); " +
            "  print \"STREAM|0|\" id \"|\" $0 " +
            "}'"
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n");
                const sinks = [];
                const streams = [];
                for (let i = 0; i < lines.length; i++) {
                    const p = lines[i].split("|");
                    if (p.length < 4) continue;
                    const entry = {
                        isDefault: p[1] === "1",
                        id: p[2].trim(),
                        label: p.slice(3).join("|").trim()
                    };
                    if (p[0] === "SINK") sinks.push(entry);
                    else if (p[0] === "STREAM") streams.push(entry);
                }
                root.audioSinks = sinks;
                root.audioStreams = streams;
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: Config.controlPanelOpen = false
    }

    // linux-antiquity SidebarPopupWindow double-frame
    Rectangle {
        id: shellFrame
        x: 24
        y: 44
        width: 512
        height: 366
        radius: 2
        color: Config.isLight ? Qt.rgba(0.92, 0.89, 0.84, 0.90) : Qt.rgba(0.15, 0.21, 0.16, 0.88)
        border.width: 1
        border.color: Config.colors.accent
        clip: true

        MouseArea { anchors.fill: parent }

        ColumnLayout {
            anchors.fill: parent
            spacing: 0

            // Top Header backed by linux-antiquity background_pattern SVG
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 34
                Layout.minimumHeight: 34
                Layout.maximumHeight: 34
                color: Config.colors.bgVoid
                clip: true

                Image {
                    source: Config.bgPatternPath
                    x: -160; y: -170; width: 460; height: 280
                    opacity: Config.isLight ? 0.22 : 0.30
                }
                Rectangle {
                    anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
                    height: 1; color: Config.colors.accent; opacity: 0.45
                }
                RowLayout {
                    anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14
                    Text {
                        text: Config.controlPanelTab === "net"
                            ? "CONTROL PANEL · NETWORK"
                            : (Config.controlPanelTab === "mix" ? "CONTROL PANEL · AUDIO MIXER" : "CONTROL PANEL")
                        font.family: "FreeSans"; font.pixelSize: 11; font.weight: Font.Bold; font.letterSpacing: 1.6
                        color: Config.colors.accent
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: "SEC. VII · " + Config.controlPanelTab.toUpperCase()
                        font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 9; color: Config.colors.dim
                    }
                }
            }

            // Inset Body Frame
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
                    x: -110; y: -120; width: 520; height: 340
                    opacity: Config.isLight ? 0.15 : 0.22
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 8
                    spacing: 8

                    // Column 1: Main Instrument Pane (SYS | NET | MIX)
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: 1
                        color: Config.colors.bgVoid
                        border.width: 1
                        border.color: Config.colors.borderInactive
                        clip: true

                        // ── SUB-VIEW A: SYS (Toggles + Brightness + MPRIS) ───────────────
                        ColumnLayout {
                            visible: Config.controlPanelTab === "sys"
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 8

                            GridLayout {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 110
                                Layout.minimumHeight: 110
                                Layout.maximumHeight: 110
                                columns: 2
                                rowSpacing: 8
                                columnSpacing: 8

                                // Network / Wi-Fi quick tile
                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    radius: 1
                                    color: Config.netOk ? Config.colors.bgElev : Config.colors.bg
                                    border.width: 1
                                    border.color: Config.netOk ? Config.colors.accent : Config.colors.borderInactive
                                    Column {
                                        anchors.fill: parent; anchors.margins: 8; spacing: 3
                                        RowLayout {
                                            width: parent.width
                                            Text { text: "NETWORK"; font.family: "FreeSans"; font.pixelSize: 11; font.weight: Font.Bold; color: Config.colors.ink }
                                            Item { Layout.fillWidth: true }
                                            Rectangle { width: 7; height: 7; radius: 4; color: Config.netOk ? Config.colors.sage : Config.colors.dim }
                                        }
                                        Text {
                                            text: Config.vpnOk ? "Online · Tailscale" : (Config.netOk ? "Online" : "Offline")
                                            font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 9; color: Config.colors.dim
                                        }
                                    }
                                    MouseArea {
                                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                        onClicked: { Config.controlPanelTab = "net"; root.refreshNetwork(); }
                                    }
                                }

                                // Nightlight (hyprsunset 4200K)
                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    radius: 1
                                    color: Config.nightlightOn ? Config.colors.bgElev : Config.colors.bg
                                    border.width: 1
                                    border.color: Config.nightlightOn ? Config.colors.accent : Config.colors.borderInactive
                                    Column {
                                        anchors.fill: parent; anchors.margins: 8; spacing: 3
                                        RowLayout {
                                            width: parent.width
                                            Text { text: "NIGHTLIGHT"; font.family: "FreeSans"; font.pixelSize: 11; font.weight: Font.Bold; color: Config.colors.ink }
                                            Item { Layout.fillWidth: true }
                                            Rectangle { width: 7; height: 7; radius: 4; color: Config.nightlightOn ? Config.colors.accent : Config.colors.dim }
                                        }
                                        Text {
                                            text: Config.nightlightOn ? "4200K Warm" : "6500K Daylight"
                                            font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 9; color: Config.colors.dim
                                        }
                                    }
                                    MouseArea {
                                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            if (Config.nightlightOn) {
                                                Quickshell.execDetached(["pkill", "-x", "hyprsunset"]);
                                                Config.nightlightOn = false;
                                            } else {
                                                Quickshell.execDetached(["hyprsunset", "-t", "4200"]);
                                                Config.nightlightOn = true;
                                            }
                                        }
                                    }
                                }

                                // Polarity Surface Switch
                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    radius: 1
                                    color: Config.colors.bgElev
                                    border.width: 1
                                    border.color: Config.colors.accent
                                    Column {
                                        anchors.fill: parent; anchors.margins: 8; spacing: 3
                                        RowLayout {
                                            width: parent.width
                                            Text { text: "SURFACE"; font.family: "FreeSans"; font.pixelSize: 11; font.weight: Font.Bold; color: Config.colors.ink }
                                            Item { Layout.fillWidth: true }
                                            Text {
                                                text: Config.isAutoPolarity ? "AUTO" : (Config.isLight ? "☉" : "☽")
                                                font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 8; font.weight: Font.Bold
                                                color: Config.colors.accent
                                            }
                                        }
                                        Text {
                                            text: Config.isLight ? "Rag Parchment" : "Georgian Paint"
                                            font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 9; color: Config.colors.dim
                                        }
                                    }
                                    MouseArea {
                                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                        onClicked: Config.togglePolarity()
                                    }
                                }

                                // Lock Session
                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    radius: 1
                                    color: Config.colors.bg
                                    border.width: 1
                                    border.color: Config.colors.borderInactive
                                    Column {
                                        anchors.fill: parent; anchors.margins: 8; spacing: 3
                                        RowLayout {
                                            width: parent.width
                                            Text { text: "LOCK"; font.family: "FreeSans"; font.pixelSize: 11; font.weight: Font.Bold; color: Config.colors.ink }
                                            Item { Layout.fillWidth: true }
                                            Rectangle { width: 7; height: 7; radius: 4; color: Config.colors.slate }
                                        }
                                        Text {
                                            text: "Sanctuary Dial"
                                            font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 9; color: Config.colors.dim
                                        }
                                    }
                                    MouseArea {
                                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                        onClicked: { Config.closePopups(); Config.lockActive = true; }
                                    }
                                }
                            }

                            // Brightness Ruler Slider
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 32
                                Layout.minimumHeight: 32
                                Layout.maximumHeight: 32
                                radius: 1
                                color: Config.colors.bg
                                border.width: 1
                                border.color: Config.colors.borderInactive

                                RowLayout {
                                    anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10; spacing: 10
                                    Text { text: "BRT"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 9; font.weight: Font.Bold; color: Config.colors.accent }
                                    Slider {
                                        Layout.fillWidth: true
                                        from: 5; to: 100; stepSize: 5
                                        value: Config.brtPct
                                        onMoved: {
                                            Config.brtPct = Math.round(value);
                                            Quickshell.execDetached(["brightnessctl", "-q", "set", Config.brtPct + "%"]);
                                        }
                                        background: Rectangle {
                                            y: parent.topPadding + parent.availableHeight / 2 - 2
                                            height: 4; color: Config.colors.bgVoid
                                            Rectangle {
                                                width: parent.parent.visualPosition * parent.width
                                                height: parent.height; color: Config.colors.accent
                                            }
                                        }
                                        handle: Rectangle {
                                            x: parent.leftPadding + parent.visualPosition * (parent.availableWidth - width)
                                            y: parent.topPadding + parent.availableHeight / 2 - height / 2
                                            width: 9; height: 14; radius: 1
                                            color: Config.colors.ink; border.width: 1; border.color: Config.colors.accent
                                        }
                                    }
                                    Text { text: Config.brtPct + "%"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 9; color: Config.colors.muted }
                                }
                            }

                            // MPRIS Slide-Rule Media Card
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                radius: 1
                                color: Config.colors.bg
                                border.width: 1
                                border.color: Config.colors.accent

                                ColumnLayout {
                                    anchors.fill: parent; anchors.margins: 10; spacing: 8
                                    RowLayout {
                                        Layout.fillWidth: true; spacing: 10
                                        Rectangle {
                                            Layout.preferredWidth: 42; Layout.preferredHeight: 42
                                            Layout.minimumWidth: 42; Layout.maximumWidth: 42
                                            radius: 1
                                            color: Config.colors.bgElev; border.width: 1; border.color: Config.colors.accent
                                            clip: true
                                            Image {
                                                anchors.fill: parent
                                                source: root.activePlayer ? (root.activePlayer.trackArtUrl || "") : ""
                                                fillMode: Image.PreserveAspectCrop
                                            }
                                            Text {
                                                visible: !root.activePlayer || !root.activePlayer.trackArtUrl
                                                anchors.centerIn: parent; text: "◎"
                                                font.pixelSize: 18; color: Config.colors.accent
                                            }
                                        }
                                        Column {
                                            Layout.fillWidth: true; spacing: 2
                                            Text {
                                                width: parent.width; elide: Text.ElideRight
                                                text: root.activePlayer ? (root.activePlayer.trackTitle || "No Track") : "No Active Player"
                                                font.family: "FreeSans"; font.pixelSize: 12; font.weight: Font.Bold
                                                color: Config.colors.ink
                                            }
                                            Text {
                                                width: parent.width; elide: Text.ElideRight
                                                text: root.activePlayer ? (root.activePlayer.trackArtist || root.activePlayer.identity || "MPRIS") : "MPRIS · Standby"
                                                font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 9
                                                color: Config.colors.dim
                                            }
                                        }
                                        Row {
                                            spacing: 4
                                            Rectangle {
                                                width: 24; height: 24; radius: 1; color: Config.colors.bgVoid; border.width: 1; border.color: Config.colors.borderInactive
                                                Text { anchors.centerIn: parent; text: "‹‹"; font.pixelSize: 10; color: Config.colors.ink }
                                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (root.activePlayer) root.activePlayer.previous() }
                                            }
                                            Rectangle {
                                                width: 24; height: 24; radius: 1; color: Config.colors.accent
                                                Text {
                                                    anchors.centerIn: parent
                                                    text: (root.activePlayer && root.activePlayer.playbackState === MprisPlaybackState.Playing) ? "❚❚" : "▶"
                                                    font.pixelSize: 10; color: Config.colors.onAccent
                                                }
                                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (root.activePlayer) root.activePlayer.togglePlaying() }
                                            }
                                            Rectangle {
                                                width: 24; height: 24; radius: 1; color: Config.colors.bgVoid; border.width: 1; border.color: Config.colors.borderInactive
                                                Text { anchors.centerIn: parent; text: "››"; font.pixelSize: 10; color: Config.colors.ink }
                                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (root.activePlayer) root.activePlayer.next() }
                                            }
                                        }
                                    }

                                    Item { Layout.fillHeight: true }

                                    // Slide-rule tick bar
                                    Rectangle {
                                        Layout.fillWidth: true; Layout.preferredHeight: 4; color: Config.colors.bgVoid
                                        Rectangle {
                                            height: parent.height; color: Config.colors.accent
                                            width: (root.activePlayer && root.activePlayer.length > 0)
                                                ? Math.min(1, root.activePlayer.position / root.activePlayer.length) * parent.width
                                                : 0
                                        }
                                    }
                                }
                            }
                        }

                        // ── SUB-VIEW B: NET (Native Apsis Interfaces + Wi-Fi + Tailscale) ─
                        ColumnLayout {
                            visible: Config.controlPanelTab === "net"
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 7

                            RowLayout {
                                Layout.fillWidth: true
                                Text {
                                    text: "INTERFACES & TAILNET"
                                    font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 9; font.weight: Font.Bold; font.letterSpacing: 1.0
                                    color: Config.colors.accent
                                }
                                Item { Layout.fillWidth: true }
                                Text {
                                    visible: root.tailscaleIp.length > 0
                                    text: "TS " + root.tailscaleIp
                                    font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 9; color: Config.colors.sage
                                }
                            }

                            // Active Interfaces List
                            Column {
                                Layout.fillWidth: true
                                spacing: 4
                                Repeater {
                                    model: root.netDevices
                                    delegate: Rectangle {
                                        required property var modelData
                                        readonly property bool isUp: modelData.state.indexOf("connected") === 0
                                        width: parent.width; height: 30; radius: 1
                                        color: Config.colors.bg
                                        border.width: 1; border.color: isUp ? Config.colors.accent : Config.colors.borderInactive
                                        RowLayout {
                                            anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8; spacing: 8
                                            Rectangle { width: 7; height: 7; radius: 4; color: isUp ? Config.colors.sage : Config.colors.dim }
                                            Text {
                                                text: modelData.dev
                                                font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10; font.weight: Font.Bold
                                                color: Config.colors.ink
                                            }
                                            Text {
                                                Layout.fillWidth: true; elide: Text.ElideRight
                                                text: modelData.conn
                                                font.family: "FreeSans"; font.pixelSize: 10; color: Config.colors.muted
                                            }
                                            Text {
                                                text: modelData.type.toUpperCase()
                                                font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 8; color: Config.colors.dim
                                            }
                                        }
                                    }
                                }
                            }

                            Text {
                                visible: root.wifiNetworks.length > 0
                                text: "WI-FI NETWORKS"
                                font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 9; font.weight: Font.Bold; font.letterSpacing: 1.0
                                color: Config.colors.accent
                            }

                            ListView {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                clip: true
                                spacing: 3
                                model: root.wifiNetworks
                                delegate: Rectangle {
                                    required property var modelData
                                    width: ListView.view.width; height: 28; radius: 1
                                    color: modelData.inUse ? Config.colors.bgElev : Config.colors.bg
                                    border.width: 1; border.color: modelData.inUse ? Config.colors.accent : Config.colors.borderInactive
                                    RowLayout {
                                        anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8; spacing: 6
                                        Text {
                                            text: modelData.inUse ? "●" : "○"
                                            font.pixelSize: 9; color: modelData.inUse ? Config.colors.sage : Config.colors.dim
                                        }
                                        Text {
                                            Layout.fillWidth: true; elide: Text.ElideRight
                                            text: modelData.ssid
                                            font.family: "FreeSans"; font.pixelSize: 10; font.weight: modelData.inUse ? Font.Bold : Font.Normal
                                            color: Config.colors.ink
                                        }
                                        Text {
                                            text: modelData.signal + "%"
                                            font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 9; color: Config.colors.muted
                                        }
                                    }
                                    MouseArea {
                                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            Quickshell.execDetached(["nmcli", "dev", "wifi", "connect", modelData.ssid]);
                                            netRefreshTimer.restart();
                                        }
                                    }
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6
                                Rectangle {
                                    height: 24; width: rescanTxt.implicitWidth + 16; radius: 1
                                    color: Config.colors.bg; border.width: 1; border.color: Config.colors.borderInactive
                                    Text { id: rescanTxt; anchors.centerIn: parent; text: "RESCAN"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 8; font.weight: Font.Bold; color: Config.colors.ink }
                                    MouseArea {
                                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                        onClicked: { Quickshell.execDetached(["nmcli", "dev", "wifi", "rescan"]); netRefreshTimer.restart(); }
                                    }
                                }
                                Item { Layout.fillWidth: true }
                                Rectangle {
                                    height: 24; width: advNetTxt.implicitWidth + 16; radius: 1
                                    color: Config.colors.bg; border.width: 1; border.color: Config.colors.accent
                                    Text { id: advNetTxt; anchors.centerIn: parent; text: "EDITOR ↗"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 8; font.weight: Font.Bold; color: Config.colors.accent }
                                    MouseArea {
                                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                        onClicked: { Quickshell.execDetached(["nm-connection-editor"]); Config.controlPanelOpen = false; }
                                    }
                                }
                            }
                        }

                        // ── SUB-VIEW C: MIX (Native Apsis PipeWire Output Sinks & Streams) ─
                        ColumnLayout {
                            visible: Config.controlPanelTab === "mix"
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 7

                            Text {
                                text: "OUTPUT SINKS"
                                font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 9; font.weight: Font.Bold; font.letterSpacing: 1.0
                                color: Config.colors.accent
                            }

                            ListView {
                                Layout.fillWidth: true
                                Layout.preferredHeight: Math.min(130, Math.max(36, root.audioSinks.length * 36))
                                clip: true
                                spacing: 4
                                model: root.audioSinks
                                delegate: Rectangle {
                                    required property var modelData
                                    width: ListView.view.width; height: 32; radius: 1
                                    color: modelData.isDefault ? Config.colors.bgElev : Config.colors.bg
                                    border.width: 1; border.color: modelData.isDefault ? Config.colors.accent : Config.colors.borderInactive
                                    RowLayout {
                                        anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8; spacing: 8
                                        Text {
                                            text: modelData.isDefault ? "●" : "○"
                                            font.pixelSize: 10; color: modelData.isDefault ? Config.colors.accent : Config.colors.dim
                                        }
                                        Text {
                                            Layout.fillWidth: true; elide: Text.ElideRight
                                            text: modelData.label
                                            font.family: "FreeSans"; font.pixelSize: 10; font.weight: modelData.isDefault ? Font.Bold : Font.Normal
                                            color: Config.colors.ink
                                        }
                                    }
                                    MouseArea {
                                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            Quickshell.execDetached(["wpctl", "set-default", modelData.id]);
                                            audioRefreshTimer.restart();
                                        }
                                    }
                                }
                            }

                            Text {
                                text: "ACTIVE STREAMS"
                                font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 9; font.weight: Font.Bold; font.letterSpacing: 1.0
                                color: Config.colors.accent
                            }

                            ListView {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                clip: true
                                spacing: 3
                                model: root.audioStreams
                                delegate: Rectangle {
                                    required property var modelData
                                    width: ListView.view.width; height: 28; radius: 1
                                    color: Config.colors.bg; border.width: 1; border.color: Config.colors.borderInactive
                                    RowLayout {
                                        anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8
                                        Text {
                                            Layout.fillWidth: true; elide: Text.ElideRight
                                            text: modelData.label
                                            font.family: "FreeSans"; font.pixelSize: 10; color: Config.colors.ink
                                        }
                                    }
                                }
                                Text {
                                    visible: root.audioStreams.length === 0
                                    anchors.centerIn: parent
                                    text: "No active audio streams"
                                    font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 9; color: Config.colors.dim
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6
                                Rectangle {
                                    height: 24; width: muteTxt.implicitWidth + 16; radius: 1
                                    color: Config.muted ? Config.colors.seal : Config.colors.bg
                                    border.width: 1; border.color: Config.muted ? Config.colors.seal : Config.colors.borderInactive
                                    Text {
                                        id: muteTxt; anchors.centerIn: parent
                                        text: Config.muted ? "UNMUTE" : "MUTE"
                                        font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 8; font.weight: Font.Bold
                                        color: Config.muted ? Config.colors.onAccent : Config.colors.ink
                                    }
                                    MouseArea {
                                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                        onClicked: { Quickshell.execDetached(["apsis-osd", "vol-mute"]); audioRefreshTimer.restart(); }
                                    }
                                }
                                Item { Layout.fillWidth: true }
                                Rectangle {
                                    height: 24; width: advMixTxt.implicitWidth + 16; radius: 1
                                    color: Config.colors.bg; border.width: 1; border.color: Config.colors.accent
                                    Text { id: advMixTxt; anchors.centerIn: parent; text: "PAVU ↗"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 8; font.weight: Font.Bold; color: Config.colors.accent }
                                    MouseArea {
                                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                        onClicked: { Quickshell.execDetached(["pavucontrol"]); Config.controlPanelOpen = false; }
                                    }
                                }
                            }
                        }
                    }

                    // Column 2: Fixed-Width Vertical Brass Volume Slider
                    Rectangle {
                        Layout.preferredWidth: 48
                        Layout.minimumWidth: 48
                        Layout.maximumWidth: 48
                        Layout.fillHeight: true
                        radius: 1
                        color: Config.colors.bgVoid
                        border.width: 1
                        border.color: Config.colors.borderInactive

                        ColumnLayout {
                            anchors.fill: parent; anchors.margins: 6; spacing: 6
                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: Config.muted ? "M" : String(Config.volPct)
                                font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10; font.weight: Font.Bold
                                color: Config.colors.accent
                            }
                            Slider {
                                Layout.fillHeight: true
                                Layout.alignment: Qt.AlignHCenter
                                orientation: Qt.Vertical
                                from: 0; to: 100; stepSize: 2
                                value: Config.volPct
                                onMoved: {
                                    Config.volPct = Math.round(value);
                                    Quickshell.execDetached(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", (Config.volPct / 100).toFixed(2)]);
                                }
                                background: Rectangle {
                                    x: parent.leftPadding + parent.availableWidth / 2 - 2
                                    width: 4; color: Config.colors.bgElev
                                    Rectangle {
                                        anchors.bottom: parent.bottom; width: parent.width
                                        height: (1 - parent.parent.visualPosition) * parent.height
                                        color: Config.colors.accent
                                    }
                                }
                                handle: Rectangle {
                                    x: parent.leftPadding + parent.availableWidth / 2 - width / 2
                                    y: parent.topPadding + parent.visualPosition * (parent.availableHeight - height)
                                    width: 16; height: 8; radius: 1
                                    color: Config.colors.ink; border.width: 1; border.color: Config.colors.accent
                                }
                            }
                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: Config.muted ? "×" : "♪"
                                font.pixelSize: 13; color: Config.colors.accent
                                MouseArea {
                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                    onClicked: Quickshell.execDetached(["apsis-osd", "vol-mute"])
                                }
                            }
                        }
                    }

                    // Column 3: Fixed-Width Vertical Mode Switcher (SYS | NET | MIX | POL)
                    Item {
                        Layout.preferredWidth: 48
                        Layout.minimumWidth: 48
                        Layout.maximumWidth: 48
                        Layout.fillHeight: true

                        ColumnLayout {
                            anchors.fill: parent
                            spacing: 6

                            Repeater {
                                model: [
                                    { id: "sys", lbl: "SYS" },
                                    { id: "net", lbl: "NET" },
                                    { id: "mix", lbl: "MIX" },
                                    { id: "pol", lbl: "POL" }
                                ]
                                Rectangle {
                                    required property var modelData
                                    readonly property bool isSel: Config.controlPanelTab === modelData.id
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    radius: 1
                                    color: isSel ? Config.colors.accent : (sqHov.hovered ? Config.colors.bgElev : Config.colors.bgVoid)
                                    border.width: 1
                                    border.color: (isSel || sqHov.hovered) ? Config.colors.accent : Config.colors.borderInactive

                                    Text {
                                        anchors.centerIn: parent
                                        text: modelData.lbl
                                        font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10; font.weight: Font.Bold
                                        color: isSel ? Config.colors.onAccent : Config.colors.accent
                                    }
                                    HoverHandler { id: sqHov; cursorShape: Qt.PointingHandCursor }
                                    MouseArea {
                                        anchors.fill: parent
                                        onClicked: {
                                            if (modelData.id === "pol") {
                                                Config.closePopups();
                                                Config.polarityOpen = true;
                                            } else {
                                                Config.controlPanelTab = modelData.id;
                                                if (modelData.id === "net") root.refreshNetwork();
                                                if (modelData.id === "mix") root.refreshAudio();
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    Timer {
        id: netRefreshTimer
        interval: 1500
        repeat: false
        onTriggered: root.refreshNetwork()
    }
    Timer {
        id: audioRefreshTimer
        interval: 400
        repeat: false
        onTriggered: root.refreshAudio()
    }
}
