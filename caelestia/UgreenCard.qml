pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Caelestia.Components
import Caelestia.Config
import qs.components
import qs.services
import qs.components.controls
import Caelestia.I18n

// UGREEN HiTune control card, AirPods-style flow in Caelestia's visual language:
// a segmented "Listening mode" control (icon + label, selected pill), battery in
// the header, equalizer below. State comes from ugreen-ctl (found in PATH:
// /usr/bin from the AUR package, ~/.local/bin from install.sh) over
// Bluetooth SPP; no polling, one query when the card loads and after commands.
StyledRect {
    id: root

    readonly property string ctl: "ugreen-ctl"
    property var status: null
    property bool busy: false

    readonly property var modes: [
        { id: "off", label: Tr.tr("Off"), icon: "noise_control_off" },
        { id: "trans", label: Tr.tr("Transparency"), icon: "hearing" },
        { id: "adaptive", label: Tr.tr("Adaptive"), icon: "auto_awesome" },
        { id: "on", label: Tr.tr("Noise Cancellation"), icon: "noise_control_on" }
    ]
    readonly property string currentMode: {
        if (!status?.anc)
            return "";
        if (status.anc.mode === "on" && status.anc.level === "auto")
            return "adaptive";
        return status.anc.mode;
    }

    visible: status !== null
    implicitHeight: status !== null ? layout.implicitHeight + Tokens.padding.extraLargeIncreased : 0
    radius: Tokens.rounding.large
    color: Colours.tPalette.m3surfaceContainer

    FileView {
        id: cache

        path: Quickshell.env("HOME") + "/.cache/ugreen-ctl/status.json"
        watchChanges: false
        onLoaded: {
            try {
                root.status = JSON.parse(text());
            } catch (e) {}
        }
    }

    Component.onCompleted: refresh()

    function refresh(): void {
        if (busy)
            return;
        busy = true;
        statusProc.running = true;
    }

    function setMode(mode: string): void {
        if (busy)
            return;
        busy = true;
        const args = mode === "adaptive" ? ["anc", "on", "--level", "auto"] : mode === "on" ? ["anc", "on", "--level", "deep"] : ["anc", mode];
        cmdProc.command = [ctl].concat(args);
        cmdProc.running = true;
    }

    function nextEq(current: string): string {
        const presets = ["classic", "bass", "vocal", "liuxing", "yaogun"];
        const i = presets.indexOf(current ?? "");
        return presets[(i + 1) % presets.length];
    }

    ColumnLayout {
        id: layout

        anchors.fill: parent
        anchors.margins: Tokens.padding.large
        spacing: Tokens.spacing.small

        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spacing.small

            MaterialIcon {
                text: "headphones"
                color: Colours.palette.m3primary
            }

            StyledText {
                Layout.fillWidth: true
                text: "HiTune Max5c"
                font: Tokens.font.body.medium
            }

            StyledText {
                text: batteryText()
                color: Colours.palette.m3onSurfaceVariant
                font: Tokens.font.body.small
            }
        }

        StyledText {
            text: Tr.tr("Listening mode")
            color: Colours.palette.m3onSurfaceVariant
            font: Tokens.font.body.small
        }

        StyledRect {
            Layout.fillWidth: true
            implicitHeight: 66

            radius: Tokens.rounding.full
            color: Colours.layer(Colours.palette.m3surfaceContainerHighest, 1)

            RowLayout {
                anchors.fill: parent
                anchors.margins: Tokens.padding.extraSmall
                spacing: 0

                Repeater {
                    model: root.modes

                    delegate: Item {
                        id: seg

                        required property var modelData

                        readonly property bool selected: root.currentMode === modelData.id

                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.preferredWidth: 1

                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: 2
                            radius: Tokens.rounding.full
                            color: Colours.palette.m3secondaryContainer
                            visible: seg.selected
                        }

                        ColumnLayout {
                            anchors.centerIn: parent
                            spacing: 0

                            MaterialIcon {
                                Layout.alignment: Qt.AlignHCenter
                                text: seg.modelData.icon
                                color: seg.selected ? Colours.palette.m3onSecondaryContainer : Colours.palette.m3onSurfaceVariant
                            }

                            StyledText {
                                Layout.alignment: Qt.AlignHCenter
                                text: seg.modelData.label
                                font: Tokens.font.label.small
                                color: seg.selected ? Colours.palette.m3onSecondaryContainer : Colours.palette.m3onSurfaceVariant
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.setMode(seg.modelData.id)
                        }
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spacing.small

            MaterialIcon {
                text: "graphic_eq"
                color: Colours.palette.m3primary
            }

            StyledText {
                Layout.fillWidth: true
                text: Tr.tr("Equalizer")
                font: Tokens.font.body.small
            }

            // Real menu (SplitButton): the chevron now opens the actual list
            // of presets instead of cycling behind a dropdown look.
            SplitButton {
                type: SplitButton.Tonal
                menuOnTop: true
                fallbackIcon: "graphic_eq"
                fallbackText: root.status?.eq ?? "–"
                menuItems: eqItems.instances
                active: menuItems.find(m => m.modelData === root.status?.eq) ?? menuItems[0] ?? null
                menu.onItemSelected: item => root.send(["eq", item.modelData])

                Variants {
                    id: eqItems

                    model: ["classic", "bass", "vocal", "minyao", "dianzi", "liuxing", "gudian", "yaogun"]

                    EqItem {}
                }
            }
        }
    }

    function batteryText(): string {
        if (!status)
            return "";
        const parts = [];
        if (status.left)
            parts.push("L " + status.left.level + "%");
        if (status.right)
            parts.push("R " + status.right.level + "%");
        if (status.case)
            parts.push("B " + status.case.level + "%");
        return parts.join(" · ");
    }

    function send(args: list<string>): void {
        if (busy)
            return;
        busy = true;
        cmdProc.command = [ctl].concat(args);
        cmdProc.running = true;
    }

    Process {
        id: statusProc

        command: [root.ctl, "status"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.status = JSON.parse(text);
                } catch (e) {
                    root.status = null;
                }
                root.busy = false;
            }
        }
        onExited: root.busy = false
    }

    Process {
        id: cmdProc

        // Re-query once the command has exited: refreshing from
        // onStreamFinished did nothing because busy was still true there,
        // which is why the UI only updated after reopening the popout.
        onExited: {
            root.busy = false;
            root.refresh();
        }
    }

    component EqItem: MenuItem {
        required property var modelData

        text: modelData
        icon: modelData === root.status?.eq ? "check" : ""
    }
}
