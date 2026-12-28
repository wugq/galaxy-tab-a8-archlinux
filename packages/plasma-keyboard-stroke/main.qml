// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Layouts
import QtQuick.VirtualKeyboard
import QtQuick.VirtualKeyboard.Components
import QtQuick.VirtualKeyboard.Settings

KeyboardLayout {
    keyWeight: 160
    smallTextVisible: true

    inputMethod: StrokeInputMethod {
    }

    component StrokeKey: Key {
        weight: 220
    }

    component LocaleKey: Key {
        // The first locale of this language that is turned on in the settings.
        property string language
        readonly property string target: VirtualKeyboardSettings.activeLocales.find(
            locale => locale.startsWith(language) && locale !== keyboard.locale) ?? ""

        enabled: target.length > 0
        noKeyEvent: true
        functionKey: true
        highlighted: true
        smallTextVisible: false
        onClicked: VirtualKeyboardSettings.locale = target
    }

    KeyboardRow {
        LocaleKey {
            language: "zh_CN"
            displayText: "拼音"
        }
        StrokeKey {
            text: "一"
            smallText: "横"
        }
        StrokeKey {
            text: "丨"
            smallText: "竖"
        }
        StrokeKey {
            text: "丿"
            smallText: "撇"
        }
        BackspaceKey {
        }
    }
    KeyboardRow {
        LocaleKey {
            language: "en_"
            displayText: "EN"
        }
        StrokeKey {
            text: "丶"
            smallText: "点捺"
        }
        StrokeKey {
            text: "乛"
            smallText: "折"
        }
        StrokeKey {
            text: "＊"
            smallText: "?"
        }
        Key {
            text: "，"
            alternativeKeys: "，、；："
            highlighted: true
        }
    }
    KeyboardRow {
        SymbolModeKey {
        }
        KeyboardRow {
            Layout.preferredWidth: 220
            ChangeLanguageKey {
            }
            HideKeyboardKey {
            }
        }
        SpaceKey {
            weight: 220
        }
        Key {
            weight: 220
            text: "。"
            alternativeKeys: "。？！…"
            highlighted: true
        }
        EnterKey {
        }
    }
}
