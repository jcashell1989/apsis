//@ pragma UseQApplication
//@ pragma Env QS_NO_RELOAD_POPUP=1
//@ pragma Env QT_QUICK_CONTROLS_STYLE=Basic
import QtQuick
import Quickshell
import Quickshell.Io

ShellRoot {
    id: root

    WallpaperLayer {}
    WeatherWidget {}
    TopBar {}
    RadialTaskbar {}
    Sidebar {}

    Launcher {}
    ControlPanel {}
    PolarityFolio {}
    CalendarPopover {}
    PowerMenu {}
    Notifications {}
    OsdBar { id: osdBar }
    LockScreen {}

    IpcHandler {
        target: "apsis"

        function toggleLauncher() {
            const next = !Config.launcherOpen;
            Config.closePopups();
            Config.launcherOpen = next;
        }
        function toggleControlPanel() {
            Config.openControlPanel("sys");
        }
        function toggleControlTab(tab: string) {
            Config.openControlPanel(tab);
        }
        function togglePolarity() {
            const next = !Config.polarityOpen;
            Config.closePopups();
            Config.polarityOpen = next;
        }
        function toggleCalendar() {
            Config.toggleCalendar();
        }
        function togglePower() {
            const next = !Config.powerMenuOpen;
            Config.closePopups();
            Config.powerMenuOpen = next;
        }
        function showOsd(label: string, value: string) {
            osdBar.trigger(label, parseInt(value) || 0);
        }
        function lock() {
            Config.closePopups();
            Config.lockActive = true;
        }
    }
}
