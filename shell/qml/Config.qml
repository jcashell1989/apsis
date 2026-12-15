pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

Singleton {
    id: root

    readonly property string homeDir: Quickshell.env("HOME")
    readonly property string assetDir: "file://" + homeDir + "/.local/share/apsis"
    readonly property string wallpaperDir: "file://" + homeDir + "/Pictures/Wallpapers/apsis"

    // User-configurable shell settings (overridden on load from ./config.json)
    property var shellConfig: ({
        location: { latitude: null, longitude: null },
        weather: { enabled: false, units: "metric" },
        vpnLamp: { enabled: false, label: "VPN" },
        monitorCommand: ["ghostty", "-e", "btop"],
        dockApps: [
            { glyph: ">_", cmd: ["ghostty"] },
            { glyph: "✎",  cmd: ["zeditor"] },
            { glyph: "◎",  cmd: ["firefox"] },
            { glyph: "▣",  cmd: ["nautilus"] }
        ],
        pinnedApps: ["ghostty", "zed", "firefox", "zen", "nautilus"]
    })

    readonly property var locationLat: shellConfig.location ? shellConfig.location.latitude : null
    readonly property var locationLon: shellConfig.location ? shellConfig.location.longitude : null
    readonly property bool hasLocation: locationLat !== null && locationLat !== undefined && locationLon !== null && locationLon !== undefined
    readonly property bool weatherEnabled: Boolean(shellConfig.weather && shellConfig.weather.enabled && hasLocation)
    readonly property string weatherUnits: (shellConfig.weather && shellConfig.weather.units === "imperial") ? "imperial" : "metric"
    readonly property bool isImperial: weatherUnits === "imperial"
    readonly property string tempUnitLabel: isImperial ? "°F" : "°C"
    readonly property string windUnitLabel: isImperial ? "MPH" : "KM/H"
    readonly property bool vpnLampEnabled: Boolean(shellConfig.vpnLamp && shellConfig.vpnLamp.enabled)
    readonly property string vpnLampLabel: (shellConfig.vpnLamp && shellConfig.vpnLamp.label) ? shellConfig.vpnLamp.label : "VPN"
    readonly property var monitorCommand: (shellConfig.monitorCommand && shellConfig.monitorCommand.length > 0) ? shellConfig.monitorCommand : ["ghostty", "-e", "btop"]
    readonly property var dockApps: shellConfig.dockApps || []
    readonly property var pinnedApps: shellConfig.pinnedApps || []

    // Polarity state ("dark" | "light") & mode ("auto" | "manual") watched live from ~/.local/state/apsis/
    property string polarity: "dark"
    property string polarityMode: "auto"
    readonly property bool isLight: polarity === "light"
    readonly property bool isAutoPolarity: polarityMode === "auto"

    // Default fallback tokens (overridden immediately on load from palette.json)
    property var paletteData: ({
        dark: {
            mode: "dark", bg: "#18221A", bgVoid: "#101610", bgField: "#26352A",
            bgElev: "#344136", bgMuted: "#4D554B", glass: "#26352A",
            ink: "#F5F0E8", muted: "#D8D0C1", dim: "#9EA59B",
            accent: "#A68B58", accentBright: "#BFA676", onAccent: "#101610",
            sage: "#7AA583", slate: "#7298AF", seal: "#BE746C", teal: "#78ACB4", magenta: "#A97F9B",
            border: "#A68B58", borderInactive: "#4D554B",
            humorHot: "#BE746C", humorCold: "#7298AF", humorWet: "#78ACB4", humorDry: "#A68B58"
        },
        light: {
            mode: "light", bg: "#F5F0E8", bgVoid: "#EBE4D7", bgField: "#F5F0E8",
            bgElev: "#EBE4D7", bgMuted: "#D8D0C1", glass: "#EBE4D7",
            ink: "#29231C", muted: "#645C53", dim: "#867D72",
            accent: "#26352A", accentBright: "#816420", onAccent: "#F5F0E8",
            sage: "#396044", slate: "#35576C", seal: "#853B36", teal: "#31646B", magenta: "#704564",
            border: "#26352A", borderInactive: "#C6BDAE",
            humorHot: "#853B36", humorCold: "#35576C", humorWet: "#31646B", humorDry: "#816420"
        }
    })

    readonly property var colors: isLight ? paletteData.light : paletteData.dark
    readonly property string wallpaperPath: isLight
        ? (wallpaperDir + "/light/apsis-light.png")
        : (wallpaperDir + "/dark/apsis-dark.png")
    readonly property string bgPatternPath: isLight
        ? (assetDir + "/engravings/background_pattern_light.svg")
        : (assetDir + "/engravings/background_pattern_dark.svg")
    readonly property string pulsarMapPath: isLight
        ? (assetDir + "/engravings/voyager_pulsar_dark_alpha.png")
        : (assetDir + "/engravings/voyager_pulsar_alpha.png")

    function glyphPath(filename, forceDarkInk) {
        if (forceDarkInk === true || (forceDarkInk === undefined && isLight)) {
            return assetDir + "/engravings/glyphs/dark/" + filename;
        }
        return assetDir + "/engravings/glyphs/" + filename;
    }

    FileView {
        id: configFile
        path: Qt.resolvedUrl("./config.json")
        watchChanges: true
        onLoaded: {
            try {
                const parsed = JSON.parse(text());
                if (parsed && typeof parsed === "object") {
                    root.shellConfig = parsed;
                    if (root.weatherEnabled) root.fetchWeather();
                }
            } catch (e) {
                console.warn("Apsis: failed to parse config.json:", e);
            }
        }
        onFileChanged: reload()
    }

    FileView {
        id: paletteFile
        path: Qt.resolvedUrl("./palette.json")
        watchChanges: true
        onLoaded: {
            try {
                root.paletteData = JSON.parse(text());
            } catch (e) {
                console.warn("Apsis: failed to parse palette.json:", e);
            }
        }
        onFileChanged: reload()
    }

    FileView {
        id: polarityFile
        path: root.homeDir + "/.local/state/apsis/polarity"
        watchChanges: true
        onLoaded: {
            const v = text().trim();
            if (v === "dark" || v === "light") root.polarity = v;
        }
        onFileChanged: reload()
    }

    FileView {
        id: polarityModeFile
        path: root.homeDir + "/.local/state/apsis/polarity-mode"
        watchChanges: true
        onLoaded: {
            const v = text().trim();
            if (v === "auto" || v === "manual") root.polarityMode = v;
        }
        onFileChanged: reload()
    }

    function setPolarity(mode) {
        if (mode !== "dark" && mode !== "light") return;
        root.polarityMode = "manual";
        root.polarity = mode;
        Quickshell.execDetached(["apsis-polarity", mode]);
    }

    function setAutoPolarity() {
        root.polarityMode = "auto";
        Quickshell.execDetached(["apsis-polarity", "auto"]);
    }

    function togglePolarity() {
        setPolarity(isLight ? "dark" : "light");
    }

    // Active overlay state shared across shell components
    property bool launcherOpen: false
    property bool controlPanelOpen: false
    property string controlPanelTab: "sys" // "sys" | "net" | "mix"
    property bool polarityOpen: false
    property bool powerMenuOpen: false
    property bool calendarOpen: false
    property bool lockActive: false

    function closePopups() {
        launcherOpen = false;
        controlPanelOpen = false;
        polarityOpen = false;
        powerMenuOpen = false;
        calendarOpen = false;
    }

    function openControlPanel(tab) {
        const targetTab = tab || "sys";
        if (controlPanelOpen && controlPanelTab === targetTab) {
            controlPanelOpen = false;
            return;
        }
        closePopups();
        controlPanelTab = targetTab;
        controlPanelOpen = true;
    }

    function toggleCalendar() {
        const next = !calendarOpen;
        closePopups();
        calendarOpen = next;
    }

    // Active Hyprland window title for TopBar
    property string activeWindowTitle: ""

    Process {
        id: activeWinProc
        command: ["sh", "-c", "hyprctl activewindow -j 2>/dev/null | awk -F'\"' '/\"title\":/{print $4; exit}'"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.activeWindowTitle = text.trim();
            }
        }
    }

    Connections {
        target: Hyprland
        function onRawEvent(ev) {
            if (ev.name === "activewindow" || ev.name === "activewindowv2" || ev.name === "workspace" || ev.name === "closewindow") {
                if (!activeWinProc.running) activeWinProc.running = true;
            }
        }
    }

    // Hardware & DSKY telemetry (delta CPU % for real-time accuracy)
    property int cpuPct: 0
    property double prevCpuActive: 0
    property double prevCpuTotal: 0
    property int memPct: 0
    property int tempC: 0
    property int volPct: 68
    property int brtPct: 80
    property bool muted: false
    property bool vpnOk: false
    property bool netOk: true
    property bool nightlightOn: false
    property bool alrtActive: tempC >= 85

    // Clock & Roman calendar
    property string clockTime: "00:00"
    property string clockTopBar: ""
    property string clockDateLine1: ""
    property string clockDateLine2: ""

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

    function updateClock() {
        const d = new Date();
        const days = ["SUN","MON","TUE","WED","THU","FRI","SAT"];
        const mons = ["JAN","FEB","MAR","APR","MAY","JUN","JUL","AUG","SEP","OCT","NOV","DEC"];
        const hh = String(d.getHours()).padStart(2, "0");
        const mm = String(d.getMinutes()).padStart(2, "0");
        clockTime = hh + ":" + mm;
        clockDateLine1 = days[d.getDay()] + " " + romanNumeral(d.getDate()) + " " + mons[d.getMonth()];
        clockDateLine2 = romanNumeral(d.getFullYear());
        clockTopBar = clockDateLine1 + " · " + clockTime;
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.updateClock()
    }

    // Periodic solar check (every 60s) so auto day/night transitions seamlessly at sunrise/sunset
    Timer {
        interval: 60000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (root.isAutoPolarity) {
                Quickshell.execDetached(["apsis-polarity", "sync"]);
            }
        }
    }

    // Periodic telemetry collector (raw /proc/stat ticks for real delta CPU %, MEM, Thermal, Volume, Brightness, Net, Tailscale)
    Process {
        id: telemetryProc
        command: [
            "sh", "-c",
            "cpu=$(awk '/^cpu /{a=$2+$3+$4+$7+$8; t=$2+$3+$4+$5+$6+$7+$8; printf \"%.0f:%.0f\", a, t; exit}' /proc/stat); " +
            "mem=$(awk '/MemTotal/{t=$2}/MemAvailable/{a=$2}END{if(t>0) printf \"%d\", ((t-a)*100)/t; else print 0}' /proc/meminfo); " +
            "temp=$(awk 'BEGIN{m=0}{if($1+0>m)m=$1+0}END{printf \"%d\", m/1000}' /sys/class/thermal/thermal_zone*/temp 2>/dev/null || echo 0); " +
            "vol=$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null | awk '{printf \"%d:%d\", ($2*100+0.5), ($3==\"[MUTED]\"?1:0)}' || echo '0:0'); " +
            "brt=$(brightnessctl -m 2>/dev/null | awk -F, '{gsub(/%/,\"\",$4); print $4}' || echo 100); " +
            "net=$(ip route get 1.1.1.1 >/dev/null 2>&1 && echo 1 || echo 0); " +
            "vpn=$(command -v tailscale >/dev/null 2>&1 && tailscale status --json >/dev/null 2>&1 && echo 1 || echo 0); " +
            "nl=$(pgrep -x hyprsunset >/dev/null 2>&1 && echo 1 || echo 0); " +
            "printf '%s|%s|%s|%s|%s|%s|%s|%s\\n' \"$cpu\" \"$mem\" \"$temp\" \"$vol\" \"$brt\" \"$net\" \"$vpn\" \"$nl\""
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = text.trim().split("|");
                if (p.length >= 8) {
                    const cp = p[0].split(":");
                    const act = parseFloat(cp[0]) || 0;
                    const tot = parseFloat(cp[1]) || 0;
                    if (root.prevCpuTotal > 0 && tot > root.prevCpuTotal) {
                        const dAct = act - root.prevCpuActive;
                        const dTot = tot - root.prevCpuTotal;
                        root.cpuPct = Math.max(0, Math.min(100, Math.round((dAct * 100.0) / dTot)));
                    }
                    root.prevCpuActive = act;
                    root.prevCpuTotal = tot;

                    root.memPct = parseInt(p[1]) || 0;
                    root.tempC = parseInt(p[2]) || 0;
                    const vp = p[3].split(":");
                    root.volPct = parseInt(vp[0]) || 0;
                    root.muted = vp[1] === "1";
                    root.brtPct = parseInt(p[4]) || 100;
                    root.netOk = p[5] === "1";
                    root.vpnOk = p[6] === "1";
                    root.nightlightOn = p[7] === "1";
                }
            }
        }
    }

    Timer {
        interval: 3000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!telemetryProc.running) telemetryProc.running = true;
            if (!activeWinProc.running) activeWinProc.running = true;
        }
    }

    // Keyless Open-Meteo Weather & Solar Ephemeris Feed (enabled when location is configured)
    property real weatherTemp: 20
    property real weatherTempC: 20
    property int weatherCode: 0
    property real weatherWind: 8
    property real weatherWindKmh: 8
    property bool weatherLoaded: false
    property bool isDay: true
    property string sunriseStr: "--:--"
    property string sunsetStr: "--:--"

    readonly property string weatherDesc: {
        const c = weatherCode;
        if (c === 0) return "Clear Sky";
        if (c === 1) return "Mainly Clear";
        if (c === 2) return "Partly Cloudy";
        if (c === 3) return "Overcast";
        if (c === 45 || c === 48) return "Fog";
        if (c >= 51 && c <= 57) return "Drizzle";
        if (c >= 61 && c <= 67) return "Rain";
        if (c >= 71 && c <= 77) return "Snow";
        if (c >= 80 && c <= 82) return "Showers";
        if (c >= 95) return "Thunderstorm";
        return "Fair";
    }

    function fetchWeather() {
        if (!root.weatherEnabled) return;
        const xhr = new XMLHttpRequest();
        xhr.onreadystatechange = function () {
            if (xhr.readyState !== XMLHttpRequest.DONE) return;
            if (xhr.status === 200) {
                try {
                    const data = JSON.parse(xhr.responseText);
                    if (data && data.current) {
                        const rawTemp = Number(data.current.temperature_2m);
                        const rawWind = Number(data.current.wind_speed_10m);
                        root.weatherTemp = rawTemp;
                        root.weatherTempC = root.isImperial ? ((rawTemp - 32.0) * 5.0 / 9.0) : rawTemp;
                        root.weatherCode = data.current.weather_code;
                        root.weatherWind = rawWind;
                        root.weatherWindKmh = root.isImperial ? (rawWind * 1.60934) : rawWind;
                        root.weatherLoaded = true;
                        if (data.current.is_day !== undefined) {
                            root.isDay = data.current.is_day === 1;
                            if (root.isAutoPolarity) {
                                const want = root.isDay ? "light" : "dark";
                                if (root.polarity !== want) {
                                    root.polarity = want;
                                    Quickshell.execDetached(["apsis-polarity", want, "--keep-mode"]);
                                }
                            }
                        }
                    }
                    if (data && data.daily) {
                        if (data.daily.sunrise && data.daily.sunrise.length > 0) {
                            const sr = String(data.daily.sunrise[0]);
                            const idx = sr.indexOf("T");
                            if (idx >= 0) root.sunriseStr = sr.slice(idx + 1, idx + 6);
                        }
                        if (data.daily.sunset && data.daily.sunset.length > 0) {
                            const ss = String(data.daily.sunset[0]);
                            const idx = ss.indexOf("T");
                            if (idx >= 0) root.sunsetStr = ss.slice(idx + 1, idx + 6);
                        }
                    }
                } catch (e) {
                    console.warn("Apsis Weather parse error:", e);
                }
            }
        };
        const tempUnit = root.isImperial ? "fahrenheit" : "celsius";
        const windUnit = root.isImperial ? "mph" : "kmh";
        const url = "https://api.open-meteo.com/v1/forecast?latitude="
            + encodeURIComponent(String(root.locationLat))
            + "&longitude=" + encodeURIComponent(String(root.locationLon))
            + "&current=temperature_2m,weather_code,wind_speed_10m,is_day&daily=sunrise,sunset"
            + "&temperature_unit=" + tempUnit
            + "&wind_speed_unit=" + windUnit
            + "&timezone=auto&forecast_days=1";
        xhr.open("GET", url, true);
        xhr.send();
    }

    Timer {
        interval: 10 * 60 * 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.fetchWeather()
    }
}
