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
    property bool showPosition: false
    readonly property string source: Qt.application.arguments[Qt.application.arguments.length - 1]

    function summary() {
        const s = state
        if (!live)
            return "Starting"
        if (s.error)
            return "No connection: " + s.error
        const value = (v, digits) => typeof v === "number" ? v.toFixed(digits) : "-"
        const place = (v, digits) => showPosition ? value(v, digits) : "hidden"
        const lines = [
            "Status      " + (s.silent ? "no data" : s.fix ? "position found, " + (s.mode === 3 ? "3D" : "2D") : "searching"),
            "Time        " + s.seconds + " s, first position " + (s.first_fix === null ? "-" : "after " + s.first_fix + " s"),
            "Satellites  " + s.used + " used, " + s.received + " received"
        ]
        if (s.fix)
            lines.push("DOP         H " + value(s.hdop, 1) + "  V " + value(s.vdop, 1) + "  P " + value(s.pdop, 1),
                       "Position    " + place(s.latitude, 6) + "  " + place(s.longitude, 6) + "  altitude " + place(s.altitude, 0) + " m",
                       "Speed       " + value(s.speed, 1) + " km/h")
        lines.push("UTC         " + (s.utc || "-"))
        return lines.join("\n")
    }
    function messages() {
        const text = live && state.lines ? state.lines.join("\n") : ""
        return showPosition ? text
            : text.replace(/\d{4,5}\.\d+,[NSEW]/g, "hidden").replace(/^(\$..GGA,(?:[^,\n]*,){6})-?[\d.]+,M,-?[\d.]+/gm, "$1hidden,M,hidden")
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
            Switch {
                text: "Show position"
                onToggled: root.showPosition = checked
            }
            Switch {
                id: pause
                text: "Pause"
            }
            Item { Layout.fillWidth: true }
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
            ListView {
                id: log
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 550
                Layout.preferredHeight: 300
                clip: true
                property var shown: []
                readonly property string current: root.messages()
                onCurrentChanged: if (!pause.checked) shown = current.split("\n")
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
