import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Notifications

// Swiss Editorial Notifications (S2 · 22px Header-Inline Brass/Wax Signet · Locked).
// Strictly renders real Freedesktop payload fields: appName, summary, body, urgency, timestamp.
Scope {
    id: root

    NotificationServer {
        id: server
        bodySupported: true
        bodyMarkupSupported: false
        actionsSupported: true
        persistenceSupported: true

        onNotification: notification => {
            notification.tracked = true;
            const d = new Date();
            const ts = String(d.getHours()).padStart(2, "0") + ":" + String(d.getMinutes()).padStart(2, "0");
            toastModel.insert(0, {
                notif: notification,
                appName: notification.appName || "System",
                summary: notification.summary || "",
                body: notification.body || "",
                urgency: notification.urgency,
                timeStr: ts
            });
            while (toastModel.count > 5) {
                toastModel.remove(toastModel.count - 1);
            }
            if (notification.urgency !== NotificationUrgency.Critical) {
                const timeoutMs = notification.expireTimeout > 0
                    ? notification.expireTimeout
                    : (notification.urgency === NotificationUrgency.Low ? 4000 : 6000);
                const timerObj = Qt.createQmlObject(
                    'import QtQuick; Timer { repeat: false; running: true }',
                    root
                );
                timerObj.interval = timeoutMs;
                timerObj.triggered.connect(() => {
                    removeNotification(notification);
                    timerObj.destroy();
                });
            }
        }
    }

    ListModel { id: toastModel }

    function removeNotification(n) {
        for (let i = 0; i < toastModel.count; i++) {
            if (toastModel.get(i).notif === n) {
                toastModel.remove(i);
                return;
            }
        }
    }

    PanelWindow {
        visible: toastModel.count > 0
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "apsis:notifications"
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; right: true }
        margins { top: 36; right: 14 }
        implicitWidth: 360
        implicitHeight: Math.min(toastCol.implicitHeight + 12, 620)
        color: "transparent"

        Column {
            id: toastCol
            width: parent.width
            spacing: 8

            Repeater {
                model: toastModel
                delegate: Rectangle {
                    id: card
                    required property var model
                    readonly property bool isCritical: model.urgency === NotificationUrgency.Critical
                    readonly property bool isLow: model.urgency === NotificationUrgency.Low

                    width: toastCol.width
                    height: cardContent.implicitHeight + (isLow ? 18 : 22)
                    radius: 2
                    color: Config.colors.bg
                    border.width: 1
                    border.color: isCritical ? Config.colors.seal : (isLow ? Config.colors.borderInactive : Config.colors.accent)
                    opacity: isLow ? 0.92 : 1.0

                    // Inset double-hairline bookplate rule
                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 3
                        radius: 1
                        color: "transparent"
                        border.width: 1
                        border.color: isCritical ? Config.colors.seal : Config.colors.accent
                        opacity: 0.22
                    }

                    ColumnLayout {
                        id: cardContent
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.leftMargin: 14
                        anchors.rightMargin: 14
                        anchors.topMargin: isLow ? 9 : 11
                        spacing: 5

                        // Header Row: S2 22px Header-Inline Brass/Wax Signet + App Name + Time
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 7

                            // 22px Embossed Circular Brass Signet (IV) or Oxblood Wax Seal (!)
                            Rectangle {
                                visible: !card.isLow
                                width: 22
                                height: 22
                                radius: 11
                                color: card.isCritical
                                    ? Config.colors.seal
                                    : (Config.isLight ? Qt.rgba(0.15, 0.21, 0.16, 0.10) : Qt.rgba(0.65, 0.55, 0.35, 0.16))
                                border.width: 1
                                border.color: card.isCritical ? Config.colors.seal : Config.colors.accent

                                Rectangle {
                                    anchors.fill: parent
                                    anchors.margins: 2.5
                                    radius: 9
                                    color: "transparent"
                                    border.width: 1
                                    border.color: card.isCritical ? "#F5F0E8" : Config.colors.accent
                                    opacity: 0.75
                                }

                                Text {
                                    anchors.centerIn: parent
                                    text: card.isCritical ? "!" : "IV"
                                    font.family: "Cormorant SC"
                                    font.pixelSize: 10
                                    font.weight: Font.Bold
                                    color: card.isCritical ? "#F5F0E8" : Config.colors.accent
                                }
                            }

                            Text {
                                text: (model.appName || "SYSTEM").toUpperCase()
                                font.family: "FreeSans"
                                font.pixelSize: 10
                                font.weight: Font.Bold
                                font.letterSpacing: 1.4
                                color: card.isCritical ? Config.colors.seal : (card.isLow ? Config.colors.dim : Config.colors.accent)
                            }

                            Item { Layout.fillWidth: true }

                            Text {
                                text: model.timeStr
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 9
                                color: Config.colors.dim
                            }
                        }

                        // Subtle 0.5px hairline divider
                        Rectangle {
                            visible: !card.isLow
                            Layout.fillWidth: true
                            height: 1
                            color: card.isCritical ? Config.colors.seal : Config.colors.accent
                            opacity: 0.22
                        }

                        // Full-width Helvetica Summary
                        Text {
                            Layout.fillWidth: true
                            wrapMode: Text.WordWrap
                            text: model.summary
                            font.family: "FreeSans"
                            font.pixelSize: card.isLow ? 12 : 14
                            font.weight: Font.Bold
                            color: card.isLow ? Config.colors.muted : Config.colors.ink
                        }

                        // Full-width Airy Helvetica Body
                        Text {
                            visible: model.body.length > 0
                            Layout.fillWidth: true
                            wrapMode: Text.WordWrap
                            text: model.body
                            font.family: "FreeSans"
                            font.pixelSize: 11
                            lineHeight: 1.42
                            color: Config.colors.muted
                        }
                    }

                    // Click to dismiss notification
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (model.notif) model.notif.dismiss();
                            root.removeNotification(model.notif);
                        }
                    }
                }
            }
        }
    }
}
