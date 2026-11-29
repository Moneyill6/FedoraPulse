import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

PanelWindow {
    id: root

    readonly property string mode: Quickshell.env("KC_MODE") || "cleanup"
    readonly property string selfBin: Quickshell.env("KC_SELF_BIN") || "/usr/local/bin/kernel-cleaner"
    readonly property string runningKernel: Quickshell.env("KC_RUNNING") || ""
    readonly property string targetKernel: Quickshell.env("KC_TARGET") || ""
    readonly property string oldKernels: Quickshell.env("KC_OLD_KERNELS") || ""

    property bool busy: false
    property string statusText: ""
    property bool hasError: false

    color: "transparent"
    implicitWidth: 460
    implicitHeight: card.implicitHeight + 28

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    function acceptAction() {
        if (busy) return;
        if (hasError) {
            Qt.quit();
            return;
        }
        busy = true;
        hasError = false;
        statusText = mode === "reboot" ? "Rebooting into " + targetKernel + "..." : "Removing old kernel(s)...";
        actionProc.running = true;
    }

    Process {
        id: actionProc
        command: root.mode === "reboot"
            ? ["systemctl", "reboot"]
            : ["sudo", root.selfBin, "cleanup"]

        stderr: StdioCollector {
            onStreamFinished: {
                if (this.text.trim().length > 0 && actionProc.exitCode !== 0) {
                    root.statusText = this.text.trim();
                }
            }
        }

        onExited: (code, status) => {
            root.busy = false;
            if (code === 0) {
                root.hasError = false;
                root.statusText = root.mode === "reboot" ? "Rebooting..." : "Done! Old kernel(s) removed.";
                quitTimer.start();
            } else {
                root.hasError = true;
                if (root.statusText.length === 0 || root.statusText.startsWith("Removing") || root.statusText.startsWith("Rebooting")) {
                    root.statusText = "Command failed (exit code " + code + ").";
                }
            }
        }
    }

    Timer {
        id: quitTimer
        interval: 800
        onTriggered: Qt.quit()
    }

    Rectangle {
        id: card
        anchors.centerIn: parent
        width: 440
        implicitHeight: layout.implicitHeight + 36
        radius: 14
        color: "#1e1e2e"
        border.color: root.hasError ? "#f38ba8" : "#89b4fa"
        border.width: 1.5

        focus: true
        Keys.onPressed: (event) => {
            if (event.key === Qt.Key_Y || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                event.accepted = true;
                root.acceptAction();
            } else if (event.key === Qt.Key_N || event.key === Qt.Key_Escape) {
                event.accepted = true;
                if (!root.busy) Qt.quit();
            }
        }

        ColumnLayout {
            id: layout
            anchors {
                top: parent.top
                left: parent.left
                right: parent.right
                margins: 18
            }
            spacing: 12

            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                Rectangle {
                    width: 10
                    height: 10
                    radius: 5
                    color: root.hasError ? "#f38ba8" : (root.mode === "reboot" ? "#f9e2af" : "#a6e3a1")
                }

                Text {
                    text: root.mode === "reboot"
                        ? "New Kernel Installed — Reboot?"
                        : "New Kernel Active — Clean Old?"
                    color: "#cdd6f4"
                    font.pixelSize: 16
                    font.bold: true
                    Layout.fillWidth: true
                }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: infoCol.implicitHeight + 16
                radius: 8
                color: "#181825"

                ColumnLayout {
                    id: infoCol
                    anchors {
                        fill: parent
                        margins: 10
                    }
                    spacing: 4

                    Text {
                        text: "Running: " + root.runningKernel
                        color: "#bac2de"
                        font.pixelSize: 12
                        font.family: "monospace"
                        wrapMode: Text.WrapAnywhere
                        Layout.fillWidth: true
                    }

                    Text {
                        visible: root.mode === "reboot"
                        text: "New    : " + root.targetKernel
                        color: "#a6e3a1"
                        font.pixelSize: 12
                        font.family: "monospace"
                        wrapMode: Text.WrapAnywhere
                        Layout.fillWidth: true
                    }

                    Text {
                        visible: root.mode === "cleanup" && root.oldKernels.length > 0
                        text: "Remove : " + root.oldKernels
                        color: "#f38ba8"
                        font.pixelSize: 12
                        font.family: "monospace"
                        wrapMode: Text.WrapAnywhere
                        Layout.fillWidth: true
                    }
                }
            }

            Text {
                visible: root.statusText.length > 0
                text: root.statusText
                color: root.hasError ? "#f38ba8" : "#a6e3a1"
                font.pixelSize: 12
                wrapMode: Text.Wrap
                Layout.fillWidth: true
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                Item { Layout.fillWidth: true }

                Button {
                    id: noBtn
                    enabled: !root.busy
                    text: root.hasError ? "Close (Esc)" : "Later (N)"
                    leftPadding: 16
                    rightPadding: 16
                    topPadding: 8
                    bottomPadding: 8
                    implicitWidth: implicitContentWidth + leftPadding + rightPadding
                    implicitHeight: implicitContentHeight + topPadding + bottomPadding
                    onClicked: Qt.quit()

                    background: Rectangle {
                        radius: 8
                        color: noBtn.hovered ? "#45475a" : "#313244"
                    }
                    contentItem: Text {
                        text: noBtn.text
                        color: "#cdd6f4"
                        font.pixelSize: 13
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                }

                Button {
                    id: yesBtn
                    visible: !root.hasError
                    enabled: !root.busy
                    text: root.busy
                        ? "Working..."
                        : (root.mode === "reboot" ? "Reboot (Y)" : "Clean Old (Y)")
                    leftPadding: 16
                    rightPadding: 16
                    topPadding: 8
                    bottomPadding: 8
                    implicitWidth: implicitContentWidth + leftPadding + rightPadding
                    implicitHeight: implicitContentHeight + topPadding + bottomPadding
                    onClicked: root.acceptAction()

                    background: Rectangle {
                        radius: 8
                        color: root.busy ? "#585b70" : (yesBtn.hovered ? "#b4befe" : "#89b4fa")
                    }
                    contentItem: Text {
                        text: yesBtn.text
                        color: "#11111b"
                        font.pixelSize: 13
                        font.bold: true
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                }
            }
        }
    }
}
