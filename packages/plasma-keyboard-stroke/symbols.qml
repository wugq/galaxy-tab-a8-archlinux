// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick.VirtualKeyboard.Components

// The page of zh_CN, which has the pinyin input method of its own.
KeyboardLayoutLoader {
    source: "../zh_CN/symbols.qml"
    inputMethod: StrokeInputMethod {
    }
}
