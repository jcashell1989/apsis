{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services.apsisGreeter;
  apsisAssets = ../../assets;
  palette = (import ../../lib/palette.nix).quickshellPalette;
  hasCoords = cfg.latitude != null && cfg.longitude != null;

  greeterHyprConf = pkgs.writeText "apsis-greeter-hyprland.lua" ''
    hl.monitor({ output = "${cfg.monitorOutput}", mode = "preferred", position = "auto", scale = ${toString cfg.monitorScale} })
    hl.config({
      misc = {
        disable_hyprland_logo = true,
        disable_splash_rendering = true,
        force_default_wallpaper = 0,
      },
      animations = {
        enabled = false,
      },
      input = {
        kb_layout = "${cfg.kbLayout}",
      },
    })
    hl.on("hyprland.start", function()
      hl.exec_cmd("${pkgs.bash}/bin/sh -c '${pkgs.quickshell}/bin/quickshell -p /etc/apsis/greeter >/tmp/apsis-greeter.log 2>&1; ${pkgs.hyprland}/bin/hyprctl dispatch \"hl.dsp.exit()\"'")
    end)
  '';

  greeterConfigJson = builtins.toJSON {
    defaultUser = cfg.defaultUser;
    defaultSession = cfg.defaultSession;
    defaultPolarity = cfg.defaultPolarity;
    allowEmptyPassword = cfg.allowEmptyPassword;
    latitude = cfg.latitude;
    longitude = cfg.longitude;
    palette = palette;
  };

  solarJs =
    if hasCoords then
      ''
        const now = new Date();
        const start = new Date(now.getFullYear(), 0, 0);
        const doy = Math.floor((now - start) / 86400000);
        const lat = ${toString cfg.latitude} * Math.PI / 180.0;
        const lon = ${toString cfg.longitude};
        const tzHrs = -now.getTimezoneOffset() / 60.0;
        const gamma = 2.0 * Math.PI / 365.0 * (doy - 1 + (now.getHours() - 12) / 24.0);
        const eqtime = 229.18 * (0.000075 + 0.001868 * Math.cos(gamma) - 0.032077 * Math.sin(gamma)
            - 0.014615 * Math.cos(2 * gamma) - 0.040849 * Math.sin(2 * gamma));
        const decl = 0.006918 - 0.399912 * Math.cos(gamma) + 0.070257 * Math.sin(gamma)
            - 0.006758 * Math.cos(2 * gamma) + 0.000907 * Math.sin(2 * gamma)
            - 0.002697 * Math.cos(3 * gamma) + 0.00148 * Math.sin(3 * gamma);
        let cosHa = (Math.cos(90.833 * Math.PI / 180.0) / (Math.cos(lat) * Math.cos(decl))) - Math.tan(lat) * Math.tan(decl);
        cosHa = Math.max(-1.0, Math.min(1.0, cosHa));
        const haDeg = Math.acos(cosHa) * 180.0 / Math.PI;
        const sunriseMin = 720.0 - 4.0 * (lon + haDeg) - eqtime + tzHrs * 60.0;
        const sunsetMin  = 720.0 - 4.0 * (lon - haDeg) - eqtime + tzHrs * 60.0;
        const nowMin = now.getHours() * 60.0 + now.getMinutes();
        return nowMin >= sunriseMin && nowMin < sunsetMin;
      ''
    else
      ''
        const now = new Date();
        return now.getHours() >= 7 && now.getHours() < 19;
      '';

  greeterQml = pkgs.writeText "apsis-greeter-shell.qml" ''
    //@ pragma UseQApplication
    //@ pragma Env QS_NO_RELOAD_POPUP=1
    import QtQuick
    import QtQuick.Layouts
    import QtQuick.Controls.Basic
    import Quickshell
    import Quickshell.Io
    import Quickshell.Wayland
    import Quickshell.Services.Greetd
    import Quickshell.Services.UPower

    ShellRoot {
        id: root

        property var cfg: ({
            defaultUser: ${builtins.toJSON cfg.defaultUser},
            defaultSession: ${builtins.toJSON cfg.defaultSession},
            defaultPolarity: ${builtins.toJSON cfg.defaultPolarity},
            allowEmptyPassword: ${if cfg.allowEmptyPassword then "true" else "false"}
        })
        property bool isLight: {
            if (cfg.defaultPolarity === "light") return true;
            if (cfg.defaultPolarity === "dark") return false;
            return solarIsDay;
        }
        property bool solarIsDay: {
            ${solarJs}
        }
        property var pal: isLight
            ? (${builtins.toJSON palette.light})
            : (${builtins.toJSON palette.dark})

        property var usersList: cfg.defaultUser.length > 0 ? [cfg.defaultUser] : []
        property int userIndex: 0
        property var sessionsList: [
            { name: "Hyprland", exec: ["${pkgs.hyprland}/bin/start-hyprland"] }
        ]
        property int sessionIndex: 0

        property string currentUser: usersList.length > 0 ? usersList[userIndex] : cfg.defaultUser
        property var currentSession: sessionsList.length > 0 ? sessionsList[sessionIndex] : ({ name: "Hyprland", exec: ["${pkgs.hyprland}/bin/start-hyprland"] })

        property string statusMessage: ""
        property bool isError: false
        property bool authenticating: false
        property bool userMenuOpen: false
        property bool sessionMenuOpen: false
        property bool powerDrawerOpen: false

        // Dynamically discover human users (UID 1000..60000) from /etc/passwd.
        Process {
            id: userDiscover
            command: ["${pkgs.gawk}/bin/awk", "-F:", "$3 >= 1000 && $3 < 60000 && $7 !~ /(nologin|false)$/ { print $1 }", "/etc/passwd"]
            running: true
            stdout: StdioCollector {
                onStreamFinished: {
                    const lines = text.trim().split("\n").filter(s => s.length > 0);
                    if (lines.length > 0) {
                        root.usersList = lines;
                        const defIdx = root.cfg.defaultUser.length > 0 ? lines.indexOf(root.cfg.defaultUser) : 0;
                        root.userIndex = defIdx >= 0 ? defIdx : 0;
                    }
                }
            }
        }

        // Dynamically discover Wayland sessions (Hyprland, Plasma, Gamescope, etc.) from sessionData.desktops.
        Process {
            id: sessionDiscover
            command: [
                "${pkgs.bash}/bin/sh", "-c",
                "for f in ${config.services.displayManager.sessionData.desktops}/share/wayland-sessions/*.desktop; do " +
                "  [ -f \"$f\" ] || continue; " +
                "  name=$(${pkgs.gnugrep}/bin/grep -m1 '^Name=' \"$f\" | ${pkgs.coreutils}/bin/cut -d= -f2-); " +
                "  exec=$(${pkgs.gnugrep}/bin/grep -m1 '^Exec=' \"$f\" | ${pkgs.coreutils}/bin/cut -d= -f2-); " +
                "  [ -n \"$name\" ] && [ -n \"$exec\" ] && printf '%s\\t%s\\n' \"$name\" \"$exec\"; " +
                "done"
            ]
            running: true
            stdout: StdioCollector {
                onStreamFinished: {
                    const rows = text.trim().split("\n").filter(s => s.indexOf("\t") > 0);
                    const parsed = rows.map(line => {
                        const parts = line.split("\t");
                        return { name: parts[0].trim(), exec: parts[1].trim().split(/\s+/) };
                    });
                    if (parsed.length > 0) {
                        root.sessionsList = parsed;
                        const idx = parsed.findIndex(s => s.name.toLowerCase().indexOf(root.cfg.defaultSession.toLowerCase()) >= 0);
                        root.sessionIndex = idx >= 0 ? idx : 0;
                    }
                }
            }
        }

        function romanNumeral(num) {
            const table = [
                [1000,"M"],[900,"CM"],[500,"D"],[400,"CD"],
                [100,"C"],[90,"XC"],[50,"L"],[40,"XL"],
                [10,"X"],[9,"IX"],[5,"V"],[4,"IV"],[1,"I"]
            ];
            let n = num, out = "";
            for (let i = 0; i < table.length; i++) {
                while (n >= table[i][0]) { out += table[i][1]; n -= table[i][0]; }
            }
            return out;
        }

        property string clockTime: ""
        property string clockLine1: ""
        property string clockLine2: ""

        function updateClock() {
            const d = new Date();
            const days = ["SUN","MON","TUE","WED","THU","FRI","SAT"];
            const mons = ["JAN","FEB","MAR","APR","MAY","JUN","JUL","AUG","SEP","OCT","NOV","DEC"];
            const hh = String(d.getHours()).padStart(2, "0");
            const mm = String(d.getMinutes()).padStart(2, "0");
            clockTime = hh + ":" + mm;
            clockLine1 = days[d.getDay()] + " " + romanNumeral(d.getDate()) + " " + mons[d.getMonth()];
            clockLine2 = romanNumeral(d.getFullYear());
        }

        Timer {
            interval: 1000
            running: true
            repeat: true
            triggeredOnStart: true
            onTriggered: root.updateClock()
        }

        property string pendingPassword: ""

        function submitAuth(pwd) {
            if (authenticating) return;
            if (!currentUser) {
                isError = true;
                statusMessage = "No login user selected";
                return;
            }
            if (!pwd && !cfg.allowEmptyPassword) {
                isError = true;
                statusMessage = "Enter password";
                return;
            }
            isError = false;
            statusMessage = "Authenticating...";
            authenticating = true;
            pendingPassword = pwd;
            if (Greetd.available) {
                Greetd.createSession(currentUser);
            } else {
                authenticating = false;
                isError = true;
                statusMessage = "greetd socket unavailable";
            }
        }

        Connections {
            target: Greetd
            function onAuthMessage(message, error, responseRequired, echoResponse) {
                if (error) {
                    root.isError = true;
                }
                if (message && message.length > 0) {
                    root.statusMessage = message;
                }
                if (responseRequired) {
                    Greetd.respond(root.pendingPassword);
                    root.pendingPassword = "";
                }
            }
            function onReadyToLaunch() {
                root.isError = false;
                root.statusMessage = "Launching " + root.currentSession.name + "...";
                Greetd.launch(root.currentSession.exec, ["XDG_SESSION_TYPE=wayland"]);
            }
            function onAuthFailure(message) {
                root.authenticating = false;
                root.isError = true;
                root.statusMessage = message && message.length > 0 ? message : "Authentication failed";
                Greetd.cancelSession();
            }
            function onError(err) {
                root.authenticating = false;
                root.isError = true;
                root.statusMessage = err;
            }
        }

        Variants {
            model: Quickshell.screens
            PanelWindow {
                id: win
                required property var modelData
                screen: modelData
                anchors { top: true; bottom: true; left: true; right: true }
                WlrLayershell.layer: WlrLayer.Overlay
                WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
                exclusionMode: ExclusionMode.Ignore
                color: root.pal.bgField

                // 1:1 Shared 4K Apsis Wallpaper Plate
                Image {
                    anchors.fill: parent
                    source: root.isLight
                        ? "file:///etc/apsis/assets/wallpapers/apsis-light.png"
                        : "file:///etc/apsis/assets/wallpapers/apsis-dark.png"
                    fillMode: Image.PreserveAspectCrop
                    smooth: true
                }

                // Subtle vignette scrim keeping central astrolabe crisp
                Rectangle {
                    anchors.fill: parent
                    color: root.isLight ? Qt.rgba(0.96, 0.94, 0.91, 0.10) : Qt.rgba(0.06, 0.09, 0.07, 0.18)
                }

                // Quiet top-right battery indicator only (inset past corner bullseye)
                Rectangle {
                    visible: UPower.displayDevice && UPower.displayDevice.isPresent
                    anchors.top: parent.top
                    anchors.right: parent.right
                    anchors.topMargin: 28
                    anchors.rightMargin: 66
                    height: 24
                    width: batText.implicitWidth + 18
                    radius: 2
                    color: Qt.rgba(0, 0, 0, 0.35)
                    border.width: 1
                    border.color: root.pal.border
                    Text {
                        id: batText
                        anchors.centerIn: parent
                        text: UPower.displayDevice ? ("BAT " + Math.round(UPower.displayDevice.percentage * 100) + "%") : ""
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 11
                        color: root.pal.ink
                    }
                }

                // Centered Monumental Sanctuary Dial (aligned 1:1 with wallpaper cy = 49.4%)
                Rectangle {
                    id: dial
                    width: Math.min(parent.width, parent.height) * 0.285
                    height: width
                    radius: width / 2
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: parent.height * 0.494 - height / 2
                    color: root.isLight ? Qt.rgba(0.96, 0.94, 0.91, 0.88) : Qt.rgba(0.09, 0.13, 0.10, 0.86)
                    border.width: 2
                    border.color: root.pal.accent

                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 6
                        radius: width / 2
                        color: "transparent"
                        border.width: 1
                        border.color: root.pal.accent
                        opacity: 0.45
                    }

                    Column {
                        anchors.centerIn: parent
                        spacing: 6
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: root.clockTime
                            font.family: "FreeSans"
                            font.pixelSize: Math.round(dial.width * 0.24)
                            font.weight: Font.Bold
                            font.letterSpacing: 1.5
                            color: root.pal.ink
                        }
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: dial.width * 0.42
                            height: 1
                            color: root.pal.accent
                            opacity: 0.6
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: root.clockLine1
                            font.family: "FreeSans"
                            font.pixelSize: Math.round(dial.width * 0.068)
                            font.letterSpacing: 2.2
                            color: root.pal.muted
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: root.clockLine2
                            font.family: "FreeSans"
                            font.pixelSize: Math.round(dial.width * 0.062)
                            font.letterSpacing: 2.8
                            color: root.pal.accent
                        }
                    }
                }

                // Password Entry Box centered below the astrolabe ring
                Column {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: dial.bottom
                    anchors.topMargin: Math.round(parent.height * 0.065)
                    spacing: 8
                    width: 268

                    Rectangle {
                        width: parent.width
                        height: 36
                        radius: 2
                        color: root.pal.bg
                        border.width: 1
                        border.color: root.isError ? root.pal.seal : root.pal.accent

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 8
                            spacing: 6

                            TextInput {
                                id: pwdInput
                                Layout.fillWidth: true
                                echoMode: TextInput.Password
                                passwordCharacter: "•"
                                font.family: "FreeSans"
                                font.pixelSize: 13
                                color: root.pal.ink
                                selectionColor: root.pal.accent
                                selectedTextColor: root.pal.onAccent
                                focus: true
                                onAccepted: {
                                    root.submitAuth(text);
                                    text = "";
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: root.authenticating ? "Authenticating..." : "Password"
                                    font.family: "FreeSans"
                                    font.pixelSize: 12
                                    color: root.pal.dim
                                    visible: !pwdInput.text && !root.authenticating
                                }
                            }

                            Rectangle {
                                width: 24; height: 22; radius: 1
                                color: root.pal.accent
                                Text {
                                    anchors.centerIn: parent
                                    text: "→"
                                    font.family: "FreeSans"
                                    font.pixelSize: 13
                                    font.weight: Font.Bold
                                    color: root.pal.onAccent
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        root.submitAuth(pwdInput.text);
                                        pwdInput.text = "";
                                    }
                                }
                            }
                        }
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.statusMessage
                        visible: root.statusMessage.length > 0
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 10
                        color: root.isError ? root.pal.seal : root.pal.muted
                    }
                }

                // Bottom-left Inset USER + SESSION Pickers (x = 66, avoiding corner bullseye)
                Row {
                    anchors.left: parent.left
                    anchors.bottom: parent.bottom
                    anchors.leftMargin: 66
                    anchors.bottomMargin: 28
                    spacing: 8

                    // User Picker
                    Item {
                        width: userPill.width
                        height: 28

                        Rectangle {
                            visible: root.userMenuOpen
                            anchors.bottom: userPill.top
                            anchors.bottomMargin: 4
                            width: Math.max(userPill.width, 140)
                            height: userListCol.implicitHeight + 8
                            radius: 2
                            color: root.pal.bg
                            border.width: 1
                            border.color: root.pal.accent
                            Column {
                                id: userListCol
                                anchors.fill: parent
                                anchors.margins: 4
                                spacing: 2
                                Repeater {
                                    model: root.usersList
                                    Rectangle {
                                        width: parent.width; height: 24; radius: 1
                                        color: index === root.userIndex ? root.pal.accent : "transparent"
                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            anchors.left: parent.left; anchors.leftMargin: 8
                                            text: modelData.toUpperCase()
                                            font.family: "FreeSans"; font.pixelSize: 11; font.weight: Font.DemiBold
                                            color: index === root.userIndex ? root.pal.onAccent : root.pal.ink
                                        }
                                        MouseArea {
                                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                            onClicked: { root.userIndex = index; root.userMenuOpen = false; }
                                        }
                                    }
                                }
                            }
                        }

                        Rectangle {
                            id: userPill
                            height: 28
                            width: userPillTxt.implicitWidth + 20
                            radius: 2
                            color: root.pal.bg
                            border.width: 1
                            border.color: root.pal.accent
                            Text {
                                id: userPillTxt
                                anchors.centerIn: parent
                                text: "USER: " + (root.currentUser ? root.currentUser.toUpperCase() : "...") + " ▾"
                                font.family: "FreeSans"; font.pixelSize: 11; font.weight: Font.DemiBold; font.letterSpacing: 0.8
                                color: root.pal.ink
                            }
                            MouseArea {
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: { root.userMenuOpen = !root.userMenuOpen; root.sessionMenuOpen = false; }
                            }
                        }
                    }

                    // Session Picker
                    Item {
                        width: sessPill.width
                        height: 28

                        Rectangle {
                            visible: root.sessionMenuOpen
                            anchors.bottom: sessPill.top
                            anchors.bottomMargin: 4
                            width: Math.max(sessPill.width, 160)
                            height: sessListCol.implicitHeight + 8
                            radius: 2
                            color: root.pal.bg
                            border.width: 1
                            border.color: root.pal.accent
                            Column {
                                id: sessListCol
                                anchors.fill: parent
                                anchors.margins: 4
                                spacing: 2
                                Repeater {
                                    model: root.sessionsList
                                    Rectangle {
                                        width: parent.width; height: 24; radius: 1
                                        color: index === root.sessionIndex ? root.pal.accent : "transparent"
                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            anchors.left: parent.left; anchors.leftMargin: 8
                                            text: modelData.name.toUpperCase()
                                            font.family: "FreeSans"; font.pixelSize: 11; font.weight: Font.DemiBold
                                            color: index === root.sessionIndex ? root.pal.onAccent : root.pal.ink
                                        }
                                        MouseArea {
                                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                            onClicked: { root.sessionIndex = index; root.sessionMenuOpen = false; }
                                        }
                                    }
                                }
                            }
                        }

                        Rectangle {
                            id: sessPill
                            height: 28
                            width: sessPillTxt.implicitWidth + 20
                            radius: 2
                            color: root.pal.bg
                            border.width: 1
                            border.color: root.pal.accent
                            Text {
                                id: sessPillTxt
                                anchors.centerIn: parent
                                text: "SESSION: " + root.currentSession.name.toUpperCase() + " ▾"
                                font.family: "FreeSans"; font.pixelSize: 11; font.weight: Font.DemiBold; font.letterSpacing: 0.8
                                color: root.pal.ink
                            }
                            MouseArea {
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: { root.sessionMenuOpen = !root.sessionMenuOpen; root.userMenuOpen = false; }
                            }
                        }
                    }
                }

                // Bottom-right Inset POWER ▴ Pill + OKLCH Tarot Drawer
                Item {
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.rightMargin: 66
                    anchors.bottomMargin: 28
                    width: powerPill.width
                    height: 28

                    Rectangle {
                        id: tarotDrawer
                        visible: root.powerDrawerOpen
                        anchors.right: parent.right
                        anchors.bottom: powerPill.top
                        anchors.bottomMargin: 8
                        width: 344
                        height: 196
                        radius: 14
                        color: root.isLight ? Qt.rgba(0.92, 0.89, 0.84, 0.90) : Qt.rgba(0.15, 0.21, 0.16, 0.90)
                        border.width: 1
                        border.color: root.pal.accent

                        Row {
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.top: parent.top
                            anchors.topMargin: 12
                            spacing: 12

                            Repeater {
                                model: [
                                    { label: "HIBERNATE", img: "tarot_card_hibernate.svg", cmd: ["${pkgs.systemd}/bin/systemctl", "suspend-then-hibernate"], col: root.pal.slate },
                                    { label: "REBOOT",    img: "tarot_card_reboot.svg",    cmd: ["${pkgs.systemd}/bin/systemctl", "reboot"],                 col: root.pal.accent },
                                    { label: "POWEROFF",  img: "tarot_card_poweroff.svg",  cmd: ["${pkgs.systemd}/bin/systemctl", "poweroff"],               col: root.pal.seal }
                                ]
                                Column {
                                    spacing: 6
                                    width: 96
                                    Item {
                                        width: 96; height: 146
                                        Image {
                                            id: cardImg
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            width: 94; height: 142
                                            fillMode: Image.PreserveAspectFit
                                            source: "file:///etc/apsis/assets/tarot/" + modelData.img
                                            y: cardHover.hovered ? -12 : 0
                                            Behavior on y { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                                            HoverHandler { id: cardHover; cursorShape: Qt.PointingHandCursor }
                                            MouseArea {
                                                anchors.fill: parent
                                                onClicked: Quickshell.execDetached(modelData.cmd)
                                            }
                                        }
                                    }
                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: modelData.label
                                        font.family: "JetBrainsMono Nerd Font"
                                        font.pixelSize: 9
                                        font.weight: Font.Bold
                                        font.letterSpacing: 1.0
                                        color: modelData.col
                                    }
                                }
                            }
                        }
                    }

                    Rectangle {
                        id: powerPill
                        anchors.right: parent.right
                        height: 28
                        width: pwrTxt.implicitWidth + 22
                        radius: 2
                        color: root.pal.bg
                        border.width: 1
                        border.color: root.pal.accent
                        Text {
                            id: pwrTxt
                            anchors.centerIn: parent
                            text: "POWER ▴"
                            font.family: "FreeSans"; font.pixelSize: 11; font.weight: Font.DemiBold; font.letterSpacing: 0.9
                            color: root.pal.accent
                        }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: root.powerDrawerOpen = !root.powerDrawerOpen
                        }
                    }
                }
            }
        }
    }
  '';
in
{
  options.services.apsisGreeter = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Enable the Apsis Quickshell greetd login greeter.";
    };
    defaultUser = lib.mkOption {
      type = lib.types.str;
      default = "";
      description = "Optional pre-selected user in the Apsis greetd greeter (defaults to the first regular user in /etc/passwd).";
    };
    defaultSession = lib.mkOption {
      type = lib.types.str;
      default = "Hyprland";
      description = "Default pre-selected Wayland session name in the Apsis greeter.";
    };
    defaultPolarity = lib.mkOption {
      type = lib.types.enum [
        "auto"
        "dark"
        "light"
      ];
      default = "auto";
      description = "Default polarity for the greeter: auto (solar day/night), dark (Georgian Paint), or light (Rag Parchment).";
    };
    latitude = lib.mkOption {
      type = lib.types.nullOr lib.types.number;
      default = null;
      example = 34.0522;
      description = "Optional latitude in decimal degrees for offline NOAA solar auto-polarity in the greeter.";
    };
    longitude = lib.mkOption {
      type = lib.types.nullOr lib.types.number;
      default = null;
      example = -118.2437;
      description = "Optional longitude in decimal degrees for offline NOAA solar auto-polarity in the greeter.";
    };
    monitorOutput = lib.mkOption {
      type = lib.types.str;
      default = "";
      description = "Hyprland output name for the greeter session (empty string matches all monitors).";
    };
    monitorScale = lib.mkOption {
      type = lib.types.number;
      default = 1;
      description = "Hyprland output scale factor for the greeter session (e.g. 2 on 4K HiDPI).";
    };
    kbLayout = lib.mkOption {
      type = lib.types.str;
      default = "us";
      description = "XKB keyboard layout for the greeter session.";
    };
    allowEmptyPassword = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Allow submitting an empty password to trigger fprintd PAM authentication.";
    };
  };

  config = {
    # Hyprland compositor + XWayland + portals
    programs.hyprland = {
      enable = true;
      xwayland.enable = lib.mkDefault true;
    };

    # Native GTK4 file manager (Nautilus) + GVfs (Trash/SMB/SFTP) + thumbnails
    services.gvfs.enable = lib.mkDefault true;
    services.tumbler.enable = lib.mkDefault true;

    xdg.portal = {
      enable = true;
      extraPortals = [
        pkgs.xdg-desktop-portal-hyprland
        pkgs.xdg-desktop-portal-gtk
      ];
      config.hyprland = {
        default = [
          "hyprland"
          "gtk"
        ];
        "org.freedesktop.impl.portal.FileChooser" = [ "gtk" ];
      };
    };

    # System services for Wi-Fi, Bluetooth, battery, power profiles, and PAM
    networking.networkmanager.enable = lib.mkDefault true;
    hardware.bluetooth = {
      enable = lib.mkDefault true;
      powerOnBoot = lib.mkDefault true;
    };
    services.upower.enable = lib.mkDefault true;
    services.power-profiles-daemon.enable = lib.mkDefault true;
    services.accounts-daemon.enable = lib.mkDefault true;
    security.polkit.enable = lib.mkDefault true;

    # PAM service used by Apsis Quickshell WlSessionLock
    security.pam.services.apsis-lock = { };

    # Polkit authentication agent scoped strictly to Hyprland sessions
    systemd.user.services.polkit-gnome-authentication-agent-1 = {
      description = "Polkit GNOME authentication agent";
      wantedBy = [ "hyprland-session.target" ];
      after = [ "hyprland-session.target" ];
      partOf = [ "hyprland-session.target" ];
      serviceConfig = {
        Type = "simple";
        ExecStart = "${pkgs.polkit_gnome}/libexec/polkit-gnome-authentication-agent-1";
        Restart = "on-failure";
        RestartSec = 1;
        TimeoutStopSec = 10;
      };
    };

    # World-readable greeter QML + shared 4K wallpapers & Tarot SVGs for greetd
    environment.etc = lib.mkIf cfg.enable {
      "apsis/greeter-hyprland.lua".source = greeterHyprConf;
      "apsis/greeter/shell.qml".source = greeterQml;
      "apsis/greeter/config.json".text = greeterConfigJson;
      "apsis/assets/wallpapers/apsis-dark.png".source = "${apsisAssets}/wallpapers/dark/apsis-dark.png";
      "apsis/assets/wallpapers/apsis-light.png".source = "${apsisAssets}/wallpapers/light/apsis-light.png";
      "apsis/assets/tarot/tarot_card_hibernate.svg".source = "${apsisAssets}/tarot/tarot_card_hibernate.svg";
      "apsis/assets/tarot/tarot_card_reboot.svg".source = "${apsisAssets}/tarot/tarot_card_reboot.svg";
      "apsis/assets/tarot/tarot_card_poweroff.svg".source = "${apsisAssets}/tarot/tarot_card_poweroff.svg";
    };

    # Apsis Quickshell Greeter on greetd
    services.greetd = lib.mkIf cfg.enable {
      enable = true;
      settings = {
        default_session = {
          command = "${pkgs.hyprland}/bin/Hyprland -c /etc/apsis/greeter-hyprland.lua";
          user = "greeter";
        };
      };
    };

    # Run Electron / Chromium apps natively on Wayland for crisp HiDPI.
    environment.sessionVariables = {
      NIXOS_OZONE_WL = lib.mkDefault "1";
    };

    # Apsis typography
    fonts.packages = import ../fonts.nix pkgs;

    # Quickshell runtime and Wayland desktop utilities required by Apsis
    environment.systemPackages = with pkgs; [
      brightnessctl
      cliphist
      ffmpegthumbnailer
      grim
      hyprsunset
      imagemagick
      libnotify
      nautilus
      networkmanagerapplet
      pavucontrol
      playerctl
      poppler-utils
      quickshell
      qt6.qt5compat
      qt6.qtsvg
      qt6.qtwayland
      satty
      slurp
      wl-clipboard
    ];
  };
}
