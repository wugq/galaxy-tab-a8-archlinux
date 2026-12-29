// The window of gta8-switch-mode. The argument is the running mode, "tablet" or
// "desktop". The exit status is the choice: 10 tablet, 11 desktop, 0 no change.

import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

Kirigami.ApplicationWindow {
    id: window

    readonly property bool inDesktop: Qt.application.arguments.includes("desktop")
    property bool desktopChosen: inDesktop

    title: "Switch Mode"
    width: Kirigami.Units.gridUnit * 26
    height: Kirigami.Units.gridUnit * 24
    visible: true
    onClosing: Qt.exit(0)

    component Mode: Controls.RadioDelegate {
        id: mode

        property bool running

        Layout.fillWidth: true
        padding: Kirigami.Units.largeSpacing
        icon.width: Kirigami.Units.iconSizes.large
        icon.height: Kirigami.Units.iconSizes.large
        contentItem: RowLayout {
            spacing: Kirigami.Units.largeSpacing

            Kirigami.Icon {
                source: mode.icon.name
                implicitWidth: mode.icon.width
                implicitHeight: mode.icon.height
            }
            ColumnLayout {
                spacing: 0

                Kirigami.Heading {
                    Layout.fillWidth: true
                    level: 3
                    text: mode.running ? mode.text + " (now)" : mode.text
                    wrapMode: Text.Wrap
                }
                Controls.Label {
                    Layout.fillWidth: true
                    text: mode.Accessible.description
                    wrapMode: Text.Wrap
                }
            }
        }
    }

    pageStack.initialPage: Kirigami.ScrollablePage {
        title: window.title

        ColumnLayout {
            spacing: Kirigami.Units.largeSpacing

            Mode {
                text: "Tablet"
                icon.name: "tablet"
                running: !window.inDesktop
                checked: running
                Accessible.description: "Plasma Mobile, for touch"
                onClicked: window.desktopChosen = false
            }
            Mode {
                text: "Desktop"
                icon.name: "computer"
                running: window.inDesktop
                checked: running
                Accessible.description: "Plasma desktop, for a keyboard and a mouse"
                onClicked: window.desktopChosen = true
            }
        }

        footer: Controls.ToolBar {
            position: Controls.ToolBar.Footer
            contentItem: ColumnLayout {
                Controls.Label {
                    Layout.fillWidth: true
                    text: "The tablet restarts to switch. Save your work first."
                    wrapMode: Text.Wrap
                }
                RowLayout {
                    Layout.alignment: Qt.AlignRight

                    Controls.Button {
                        text: "Cancel"
                        icon.name: "dialog-cancel"
                        onClicked: Qt.exit(0)
                    }
                    Controls.Button {
                        text: "Restart"
                        icon.name: "system-reboot"
                        enabled: window.desktopChosen !== window.inDesktop
                        onClicked: Qt.exit(window.desktopChosen ? 11 : 10)
                    }
                }
            }
        }
    }
}
