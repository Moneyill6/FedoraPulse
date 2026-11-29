import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

PanelWindow {
    id: root

    readonly property int freePct: parseInt(Quickshell.env("DP_FREE_PCT") || "0")
    readonly property int totalMb: parseInt(Quickshell.env("DP_TOTAL_MB") || "0")
    readonly property int dnfMb: parseInt(Quickshell.env("DP_DNF_MB") || "0")
    readonly property int journalMb: parseInt(Quickshell.env("DP_JOURNAL_MB") || "0")
    readonly property int thumbMb: parseInt(Quickshell.env("DP_THUMB_MB") || "0")
    readonly property int devMb: parseInt(Quickshell.env("DP_DEV_MB") || "0")
    readonly property int trashMb: parseInt(Quickshell.env("DP_TRASH_MB") || "0")
    readonly property int flatpakMb: parseInt(Quickshell.env("DP_FLATPAK_MB") || "0")

    property bool selDnf: dnfMb > 0
    property bool selJournal: journalMb > 0
    property bool selThumb: thumbMb > 0
    property bool selDev: devMb > 0
    property bool selTrash: false
    property bool selFlatpak: flatpakMb > 0

    property bool busy: false
    property bool hasError: false
    property string statusText: ""

    color: "transparent"
    implicitWidth: 460
    implicitHeight: card.implicitHeight + 28

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    function selectedCats() {
        var cats = [];
        if (selDnf && dnfMb > 0) cats.push("dnf");
        if (selJournal && journalMb > 0) cats.push("journal");
        if (selThumb && thumbMb > 0) cats.push("thumbnails");
        if (selDev && devMb > 0) cats.push("devcache");
        if (selTrash && trashMb > 0) cats.push("trash");
        if (selFlatpak && flatpakMb > 0) cats.push("flatpak");
        return cats.join(",");
    }

    function runClean() {
        if (busy) return;
        if (hasError) { Qt.quit(); return; }
        var cats = selectedCats();
        if (cats.length === 0) {
            statusText = "Select at least one category.";
            return;
        }
        busy = true;
        hasError = false;
        statusText = "Cleaning selected caches...";
        cleanProc.command = ["/usr/local/bin/disk-pulse", "clean", "--cats=" + cats];
        cleanProc.running = true;
    }

    function runSnooze() {
        if (busy) return;
        snoozeProc.running = true;
    }

    Process {
        id: cleanProc
        stdout: StdioCollector {
            onStreamFinished: {
                if (this.text.trim().length > 0 && cleanProc.exitCode === 0) {
                    root.statusText = this.text.trim();
                }
            }
        }
        stderr: StdioCollector {
            onStreamFinished: {
                if (this.text.trim().length > 0 && cleanProc.exitCode !== 0) {
                    root.statusText = this.text.trim();
                }
            }
        }
        onExited: (code, status) => {
            root.busy = false;
            if (code === 0) {
                root.hasError = false;
                if (root.statusText.startsWith("Cleaning")) root.statusText = "Done!";
                quitTimer.start();
            } else {
                root.hasError = true;
                if (root.statusText.startsWith("Cleaning")) root.statusText = "Failed (exit " + code + ").";
            }
        }
    }

    Process {
        id: snoozeProc
        command: ["/usr/local/bin/disk-pulse", "snooze"]
        onExited: () => Qt.quit()
    }

    Timer {
        id: quitTimer
        interval: 1100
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
                root.runClean();
            } else if (event.key === Qt.Key_N || event.key === Qt.Key_Escape) {
                event.accepted = true;
                root.runSnooze();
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
                    width: 10; height: 10; radius: 5
                    color: root.freePct < 15 ? "#f38ba8" : "#f9e2af"
                }

                Text {
                    text: "Disk Pulse — " + root.totalMb + " MB Reclaimable"
                    color: "#cdd6f4"
                    font.pixelSize: 15
                    font.bold: true
                    Layout.fillWidth: true
                }

                Text {
                    text: "/ free: " + root.freePct + "%"
                    color: root.freePct < 15 ? "#f38ba8" : "#a6e3a1"
                    font.pixelSize: 12
                    font.family: "monospace"
                }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: catCol.implicitHeight + 16
                radius: 8
                color: "#181825"

                ColumnLayout {
                    id: catCol
                    anchors {
                        top: parent.top
                        left: parent.left
                        right: parent.right
                        margins: 8
                    }
                    spacing: 4

                    CheckBox {
                        visible: root.dnfMb > 0
                        checked: root.selDnf
                        onToggled: root.selDnf = checked
                        text: "DNF Package Cache (" + root.dnfMb + " MB)"
                        contentItem: Text {
                            text: parent.text; color: "#cdd6f4"; font.pixelSize: 12
                            leftPadding: parent.indicator.width + 8
                            verticalAlignment: Text.AlignVCenter
                        }
                    }

                    CheckBox {
                        visible: root.journalMb > 0
                        checked: root.selJournal
                        onToggled: root.selJournal = checked
                        text: "System Logs > 3 days (" + root.journalMb + " MB)"
                        contentItem: Text {
                            text: parent.text; color: "#cdd6f4"; font.pixelSize: 12
                            leftPadding: parent.indicator.width + 8
                            verticalAlignment: Text.AlignVCenter
                        }
                    }

                    CheckBox {
                        visible: root.thumbMb > 0
                        checked: root.selThumb
                        onToggled: root.selThumb = checked
                        text: "Thumbnails > 7 days (" + root.thumbMb + " MB)"
                        contentItem: Text {
                            text: parent.text; color: "#cdd6f4"; font.pixelSize: 12
                            leftPadding: parent.indicator.width + 8
                            verticalAlignment: Text.AlignVCenter
                        }
                    }

                    CheckBox {
                        visible: root.devMb > 0
                        checked: root.selDev
                        onToggled: root.selDev = checked
                        text: "pip / npm Cache > 7 days (" + root.devMb + " MB)"
                        contentItem: Text {
                            text: parent.text; color: "#cdd6f4"; font.pixelSize: 12
                            leftPadding: parent.indicator.width + 8
                            verticalAlignment: Text.AlignVCenter
                        }
                    }

                    CheckBox {
                        visible: root.trashMb > 0
                        checked: root.selTrash
                        onToggled: root.selTrash = checked
                        text: "Trash > 7 days (" + root.trashMb + " MB)"
                        contentItem: Text {
                            text: parent.text; color: "#f9e2af"; font.pixelSize: 12
                            leftPadding: parent.indicator.width + 8
                            verticalAlignment: Text.AlignVCenter
                        }
                    }

                    CheckBox {
                        visible: root.flatpakMb > 0
                        checked: root.selFlatpak
                        onToggled: root.selFlatpak = checked
                        text: "Unused Flatpak Runtimes (~" + root.flatpakMb + " MB)"
                        contentItem: Text {
                            text: parent.text; color: "#cdd6f4"; font.pixelSize: 12
                            leftPadding: parent.indicator.width + 8
                            verticalAlignment: Text.AlignVCenter
                        }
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
                    text: root.hasError ? "Close (Esc)" : "Snooze 3d (N)"
                    leftPadding: 14; rightPadding: 14; topPadding: 8; bottomPadding: 8
                    implicitWidth: implicitContentWidth + leftPadding + rightPadding
                    implicitHeight: implicitContentHeight + topPadding + bottomPadding
                    onClicked: root.runSnooze()

                    background: Rectangle {
                        radius: 8
                        color: noBtn.hovered ? "#45475a" : "#313244"
                    }
                    contentItem: Text {
                        text: noBtn.text; color: "#cdd6f4"; font.pixelSize: 13
                        horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                    }
                }

                Button {
                    id: yesBtn
                    visible: !root.hasError
                    enabled: !root.busy
                    text: root.busy ? "Cleaning..." : "Clean Selected (Y)"
                    leftPadding: 14; rightPadding: 14; topPadding: 8; bottomPadding: 8
                    implicitWidth: implicitContentWidth + leftPadding + rightPadding
                    implicitHeight: implicitContentHeight + topPadding + bottomPadding
                    onClicked: root.runClean()

                    background: Rectangle {
                        radius: 8
                        color: root.busy ? "#585b70" : (yesBtn.hovered ? "#b4befe" : "#89b4fa")
                    }
                    contentItem: Text {
                        text: yesBtn.text; color: "#11111b"; font.pixelSize: 13; font.bold: true
                        horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                    }
                }
            }
        }
    }
}
