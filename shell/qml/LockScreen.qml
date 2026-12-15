import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Pam
import Quickshell.Services.UPower

// Native ext-session-lock-v1 Lockscreen matching the locked Greeter 1:1
// (shared 4K wallpaper, Helvetica sanctuary dial, centered password box below ring,
// PAM + fprintd authentication via `apsis-lock`).
Scope {
    id: root

    property string statusMsg: ""
    property bool authError: false
    property string pendingPwd: ""

    PamContext {
        id: pam
        config: "apsis-lock"

        onPamMessage: {
            if (message && message.length > 0) {
                root.statusMsg = message;
            }
            if (responseRequired) {
                pam.respond(root.pendingPwd);
                root.pendingPwd = "";
            }
        }
        onCompleted: result => {
            if (result === PamResult.Success) {
                root.authError = false;
                root.statusMsg = "";
                Config.lockActive = false;
            } else {
                root.authError = true;
                root.statusMsg = "Authentication failed";
            }
        }
    }

    function attemptUnlock(pwd) {
        root.authError = false;
        root.statusMsg = "Verifying...";
        root.pendingPwd = pwd;
        pam.start();
    }

    WlSessionLock {
        id: sessionLock
        locked: Config.lockActive

        WlSessionLockSurface {
            id: surf
            color: Config.colors.bgField

            Image {
                anchors.fill: parent
                source: Config.wallpaperPath
                fillMode: Image.PreserveAspectCrop
                smooth: true
            }

            Rectangle {
                anchors.fill: parent
                color: Config.isLight ? Qt.rgba(0.96, 0.94, 0.91, 0.10) : Qt.rgba(0.06, 0.09, 0.07, 0.18)
            }

            // Quiet top-right battery indicator only (no DSKY boxes)
            Rectangle {
                visible: UPower.displayDevice && UPower.displayDevice.isPresent
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.topMargin: 28
                anchors.rightMargin: 66
                height: 24
                width: batTxt.implicitWidth + 18
                radius: 2
                color: Qt.rgba(0, 0, 0, 0.35)
                border.width: 1
                border.color: Config.colors.accent
                Text {
                    id: batTxt
                    anchors.centerIn: parent
                    text: UPower.displayDevice ? ("BAT " + Math.round(UPower.displayDevice.percentage * 100) + "%") : ""
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 11
                    color: Config.colors.ink
                }
            }

            // Centered Helvetica Sanctuary Dial (aligned 1:1 with wallpaper cy = 49.4%)
            Rectangle {
                id: dial
                width: Math.min(parent.width, parent.height) * 0.285
                height: width
                radius: width / 2
                anchors.horizontalCenter: parent.horizontalCenter
                y: parent.height * 0.494 - height / 2
                color: Config.isLight ? Qt.rgba(0.96, 0.94, 0.91, 0.88) : Qt.rgba(0.09, 0.13, 0.10, 0.86)
                border.width: 2
                border.color: Config.colors.accent

                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 6
                    radius: width / 2
                    color: "transparent"
                    border.width: 1
                    border.color: Config.colors.accent
                    opacity: 0.45
                }

                Column {
                    anchors.centerIn: parent
                    spacing: 6
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: Config.clockTime
                        font.family: "FreeSans"
                        font.pixelSize: Math.round(dial.width * 0.24)
                        font.weight: Font.Bold
                        font.letterSpacing: 1.5
                        color: Config.colors.ink
                    }
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: dial.width * 0.42
                        height: 1
                        color: Config.colors.accent
                        opacity: 0.6
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: Config.clockDateLine1
                        font.family: "FreeSans"
                        font.pixelSize: Math.round(dial.width * 0.068)
                        font.letterSpacing: 2.2
                        color: Config.colors.muted
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: Config.clockDateLine2
                        font.family: "FreeSans"
                        font.pixelSize: Math.round(dial.width * 0.062)
                        font.letterSpacing: 2.8
                        color: Config.colors.accent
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
                    color: Config.colors.bg
                    border.width: 1
                    border.color: root.authError ? Config.colors.seal : Config.colors.accent

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 8
                        spacing: 6

                        TextInput {
                            id: lockPwd
                            Layout.fillWidth: true
                            echoMode: TextInput.Password
                            passwordCharacter: "•"
                            font.family: "FreeSans"
                            font.pixelSize: 13
                            color: Config.colors.ink
                            focus: true
                            onAccepted: {
                                root.attemptUnlock(text);
                                text = "";
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Password"
                                font.family: "FreeSans"; font.pixelSize: 12
                                color: Config.colors.dim
                                visible: !lockPwd.text
                            }
                        }

                        Rectangle {
                            width: 24; height: 22; radius: 1
                            color: Config.colors.accent
                            Text {
                                anchors.centerIn: parent; text: "→"
                                font.family: "FreeSans"; font.pixelSize: 13; font.weight: Font.Bold
                                color: Config.colors.onAccent
                            }
                            MouseArea {
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    root.attemptUnlock(lockPwd.text);
                                    lockPwd.text = "";
                                }
                            }
                        }
                    }
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: root.statusMsg.length > 0
                    text: root.statusMsg
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 10
                    color: root.authError ? Config.colors.seal : Config.colors.muted
                }
            }
        }
    }
}
