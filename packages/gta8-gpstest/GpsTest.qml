// SPDX-License-Identifier: GPL-2.0-only
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ApplicationWindow {
    id: root
    visible: true
    width: 1000
    height: 650
    title: "GPS Test"

    property var state: ({})
    property bool live: false
    readonly property string source: Qt.application.arguments[Qt.application.arguments.length - 1]

    function summary() {
        const s = state
        if (!live)
            return "Starting"
        if (s.error)
            return "No connection: " + s.error
        const value = (v, digits) => typeof v === "number" ? v.toFixed(digits) : "-"
        const lines = [
            "PMSYS       " + s.pmsys + (s.power ? ", " + s.power : "") + (s.firmware ? ", " + s.firmware : ""),
            "Status      " + (s.silent ? "no data" : s.fix ? "position found, " + (s.mode === 3 ? "3D" : "2D") : "searching"),
            "Time        " + s.seconds + " s, first position " + (s.first_fix === null ? "-" : "after " + s.first_fix + " s"),
            "Satellites  " + s.used + " used, " + s.received + " received"
        ]
        if (s.traced)
            lines.splice(1, 0,
                         "Receiver    " + (s.receiver || "-") + ", radio level " + (s.radio || "-"),
                         "Frames      " + s.frames.nmea + " NMEA, " + s.frames.log + " log, " + s.frames.other + " other")
        if (s.fix)
            lines.push("DOP         H " + value(s.hdop, 1) + "  V " + value(s.vdop, 1) + "  P " + value(s.pdop, 1),
                       "Position    " + value(s.latitude, 6) + "  " + value(s.longitude, 6) + "  altitude " + value(s.altitude, 0) + " m",
                       "Speed       " + value(s.speed, 1) + " km/h")
        lines.push("UTC         " + (s.utc || "-"))
        return lines.join("\n")
    }
    function messages() {
        if (!live)
            return ""
        // The trace starts before the NMEA sentences
        if (tabs.currentIndex < 2 && !state.traced && state.lines.length)
            return "This kernel has no trace of the frames. See the tab NMEA."
        return ([state.steps, state.log, state.lines][tabs.currentIndex] || []).join("\n")
    }

    Timer {
        interval: 1000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: {
            const request = new XMLHttpRequest()
            request.onreadystatechange = () => {
                if (request.readyState !== XMLHttpRequest.DONE)
                    return
                try {
                    root.state = JSON.parse(request.responseText)
                    root.live = Date.now() / 1000 - root.state.updated < 5
                } catch (error) {
                    root.live = false
                }
            }
            request.open("GET", root.source)
            request.send()
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 8

        RowLayout {
            Item { Layout.fillWidth: true }
            Button {
                id: pause
                text: checked ? "Continue" : "Pause"
                checkable: true
            }
            Button {
                text: "Restart"
                onClicked: console.info("gpstest: restart")
            }
        }
        Label {
            Layout.fillWidth: true
            text: root.summary()
            font.family: "monospace"
            wrapMode: Text.Wrap
        }
        GridLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            columns: root.width > root.height ? 2 : 1
            columnSpacing: 16

            // Messages of the receiver
            ColumnLayout {
                Layout.preferredWidth: 550
                Layout.preferredHeight: 300
                TabBar {
                    id: tabs
                    Layout.fillWidth: true
                    TabButton { text: "Process" }
                    TabButton { text: "Firmware log" }
                    TabButton { text: "NMEA" }
                }
                ListView {
                    id: log
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    property var shown: []
                    property int tab: 0
                    readonly property string current: root.messages()
                    onCurrentChanged: if (!pause.checked || tab !== tabs.currentIndex) { tab = tabs.currentIndex; shown = current.split("\n") }
                    model: shown
                    onModelChanged: positionViewAtEnd()
                    delegate: Label {
                        required property string modelData
                        width: ListView.view.width
                        text: modelData
                        font.family: "monospace"
                        font.pointSize: 9
                        wrapMode: Text.WrapAnywhere
                    }
                }
            }

            // Satellites
            ListView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 400
                Layout.preferredHeight: 300
                clip: true
                headerPositioning: ListView.OverlayHeader
                header: Rectangle {
                    z: 2
                    width: ListView.view.width
                    height: head.implicitHeight + 6
                    color: palette.window
                    SatelliteRow {
                        id: head
                        width: parent.width
                        cells: ["ID", "System", "Signal", "", "Elev", "Azim", "Used"]
                        opacity: 0.7
                    }
                }
                model: root.live && root.state.satellites ? root.state.satellites : []
                delegate: SatelliteRow {
                    required property var modelData
                    width: ListView.view.width
                    signal: modelData.signal
                    cells: [modelData.name, modelData.system, modelData.signal || "-", "",
                            modelData.elevation === null ? "-" : modelData.elevation + "°",
                            modelData.azimuth === null ? "-" : modelData.azimuth + "°",
                            modelData.used ? "yes" : ""]
                }
            }
        }
    }

    // One line of the table; the fourth cell is a bar for the signal
    component SatelliteRow: RowLayout {
        id: line
        property var cells: []
        property int signal: 0
        spacing: 6
        Repeater {
            model: [38, 66, 48, 0, 42, 46, 38]
            Label {
                required property int index
                required property int modelData
                text: line.cells[index]
                font.family: "monospace"
                font.pointSize: 9
                horizontalAlignment: index === 2 || index > 3 ? Text.AlignRight : Text.AlignLeft
                Layout.preferredWidth: modelData
                Layout.fillWidth: modelData === 0
                Rectangle {
                    visible: parent.index === 3
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width * Math.min(line.signal, 50) / 50
                    height: 9
                    color: line.signal >= 30 ? "#16a34a" : line.signal >= 20 ? "#d97706" : "#dc2626"
                }
            }
        }
    }
}
