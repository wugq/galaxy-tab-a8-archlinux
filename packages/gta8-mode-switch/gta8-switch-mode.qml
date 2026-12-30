// The window of gta8-switch-mode. The arguments are the running mode, "tablet" or
// "desktop", and "fcitx" when Fcitx 5 is the input method. The exit status is the choice:
// 10 tablet, 11 desktop, 0 no change. A line "input-method: touch" or "input-method: fcitx"
// in the output is a choice of the input method.
// An argument "app:ID<tab>icon<tab>hidden<tab>name" is an application. The output lines
// "show-application: ID" and "hide-application: ID" are choices for the application list.

import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kirigamiaddons.formcard as FormCard

Kirigami.ApplicationWindow {
    id: window

    readonly property bool inDesktop: Qt.application.arguments.includes("desktop")
    readonly property bool inFcitx: Qt.application.arguments.includes("fcitx")
    property bool desktopChosen: inDesktop
    readonly property var applications: Qt.application.arguments
        .filter(argument => argument.startsWith("app:"))
        .map(argument => argument.slice(4).split("\t"))

    title: "Switch Mode"
    width: Kirigami.Units.gridUnit * 26
    height: Kirigami.Units.gridUnit * 38
    visible: true
    onClosing: Qt.exit(0)

    // One page at a time, also in a wide window
    pageStack.columnView.columnResizeMode: Kirigami.ColumnView.SingleColumn
    pageStack.globalToolBar.style: Kirigami.ApplicationHeaderStyle.ToolBar
    pageStack.globalToolBar.showNavigationButtons: Kirigami.ApplicationHeaderStyle.ShowBackButton

    pageStack.initialPage: FormCard.FormCardPage {
        title: window.title

        FormCard.FormHeader {
            title: "Mode"
        }
        FormCard.FormCard {
            FormCard.FormRadioDelegate {
                text: "Tablet"
                description: "Plasma Mobile, for touch"
                icon.name: "tablet"
                checked: !window.inDesktop
                onClicked: window.desktopChosen = false
            }
            FormCard.FormRadioDelegate {
                text: "Desktop"
                description: "Plasma desktop, for a keyboard and a mouse"
                icon.name: "computer"
                checked: window.inDesktop
                onClicked: window.desktopChosen = true
            }
            FormCard.FormDelegateSeparator {}
            FormCard.FormButtonDelegate {
                readonly property bool changed: window.desktopChosen !== window.inDesktop

                text: changed ? "Restart in " + (window.desktopChosen ? "desktop" : "tablet") + " mode" : "Restart"
                description: changed ? "Save your work first" : "Choose the other mode first"
                icon.name: "system-reboot"
                enabled: changed
                onClicked: Qt.exit(window.desktopChosen ? 11 : 10)
            }
        }

        // Only the desktop has a choice. It applies at once, and the window stays.
        FormCard.FormHeader {
            title: "Keyboard"
            visible: window.inDesktop
        }
        FormCard.FormCard {
            visible: window.inDesktop

            FormCard.FormRadioDelegate {
                text: "Touch keyboard"
                description: "Keys on the screen"
                icon.name: "input-keyboard-virtual"
                checked: !window.inFcitx
                onClicked: console.warn("input-method: touch")
            }
            FormCard.FormRadioDelegate {
                text: "Fcitx 5"
                description: "Chinese with a real keyboard. Without one, the screen cannot be unlocked."
                icon.name: "input-keyboard"
                checked: window.inFcitx
                onClicked: console.warn("input-method: fcitx")
            }
        }

        FormCard.FormHeader {
            title: "Applications"
        }
        FormCard.FormCard {
            FormCard.FormButtonDelegate {
                text: "Show icons"
                description: "Choose what the application list shows"
                icon.name: "view-list-icons"
                onClicked: {
                    // A double tap opens it only once
                    if (window.pageStack.currentIndex === 0)
                        window.pageStack.push(iconsPage);
                }
            }
        }
    }

    Component {
        id: iconsPage

        FormCard.FormCardPage {
            title: "Show Icons"

            FormCard.FormCard {
                Layout.topMargin: Kirigami.Units.largeSpacing * 2

                Repeater {
                    model: window.applications

                    // The whole row is the check box
                    FormCard.FormCheckDelegate {
                        required property var modelData

                        text: modelData[3]
                        icon.name: modelData[1]
                        icon.width: Kirigami.Units.iconSizes.medium
                        icon.height: Kirigami.Units.iconSizes.medium
                        // Enough for a finger
                        implicitHeight: Kirigami.Units.gridUnit * 3
                        checked: modelData[2] === "shown"
                        onToggled: {
                            // The page can be opened again
                            const entry = window.applications.find(item => item[0] === modelData[0]);
                            entry[2] = checked ? "shown" : "hidden";
                            console.warn((checked ? "show" : "hide") + "-application: " + modelData[0]);
                        }
                    }
                }
            }
        }
    }
}
