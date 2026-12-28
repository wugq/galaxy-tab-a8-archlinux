// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.VirtualKeyboard as VKB

import "stroke.js" as Stroke

// QtQuick has another InputMethod.
VKB.InputMethod {
    id: method

    // The text of the keys, which is also shown at the cursor.
    readonly property var keys: ({
            "一": "h",
            "丨": "s",
            "丿": "p",
            "丶": "n",
            "乛": "z",
            "＊": Stroke.any
        })
    property string strokes
    property var candidates: []

    // Another language was chosen, which removes this layout.
    Component.onDestruction: {
        if (strokes.length > 0)
            VKB.InputContext.clear();
    }

    function setStrokes(text) {
        strokes = text;
        candidates = Stroke.lookup(Array.from(text, key => keys[key]).join(""), 100);
        selectionListChanged(VKB.SelectionListModel.Type.WordCandidateList);
        selectionListActiveItemChanged(VKB.SelectionListModel.Type.WordCandidateList, candidates.length > 0 ? 0 : -1);
    }

    function choose(index) {
        const character = candidates[index];
        // Clear first: the commit can call update().
        setStrokes("");
        inputContext.commit(character);
    }

    // The keyboard style shows a narrow list of candidates, with room for more of them,
    // for a few modes only. Stroke is not among them, Cangjie is.
    function inputModes(locale) {
        return [VKB.InputEngine.InputMode.Cangjie];
    }

    function setInputMode(locale, inputMode) {
        return true;
    }

    function setTextCase(textCase) {
        return true;
    }

    function keyEvent(key, text, modifiers) {
        if (keys[text] !== undefined) {
            setStrokes(strokes + text);
            inputContext.preeditText = strokes;
            return true;
        }
        if (strokes.length === 0)
            return false;
        if (key === Qt.Key_Backspace) {
            setStrokes(strokes.slice(0, -1));
            inputContext.preeditText = strokes;
            return true;
        }
        if (candidates.length > 0)
            choose(0);
        else
            update();
        // Space and enter only choose, other keys also type their text.
        return key === Qt.Key_Space || key === Qt.Key_Return;
    }

    function selectionLists() {
        return [VKB.SelectionListModel.Type.WordCandidateList];
    }

    function selectionListItemCount(type) {
        return candidates.length;
    }

    function selectionListData(type, index, role) {
        return role === VKB.SelectionListModel.Role.Display ? candidates[index] : null;
    }

    function selectionListItemSelected(type, index) {
        choose(index);
    }

    function reset() {
        if (strokes.length > 0)
            setStrokes("");
    }

    // The cursor moved: drop the unfinished character.
    function update() {
        if (strokes.length > 0) {
            setStrokes("");
            inputContext.clear();
        }
    }
}
