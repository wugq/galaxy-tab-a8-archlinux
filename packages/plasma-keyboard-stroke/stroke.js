// SPDX-License-Identifier: GPL-3.0-or-later
//
// The lookup, which knows nothing of the keyboard.
//
// The table is one string "|code=character|code=character|...", with simplified
// characters first and the most frequent first. The search for "|code" is then a
// plain text search, which is native code, and the first results are the best.
.pragma library
.import "stroke-data.js" as Data

const any = "?";

// Return up to `limit` characters that start with the strokes h, s, p, n, z and "?".
function lookup(code, limit) {
    const result = [];
    if (!/^[hspnz?]+$/.test(code))
        return result;
    // Characters that are complete come first, the others need more strokes.
    collect(code + "=", Data.common, limit, result);
    collect(code, Data.table.length, limit, result);
    return result;
}

function collect(start, end, limit, result) {
    const next = start.includes(any) ? matches(start) : positions(start);
    for (let at = next(); at >= 0 && at < end && result.length < limit; at = next()) {
        const character = Data.table[Data.table.indexOf("=", at) + 1];
        // Some characters have several stroke orders.
        if (!result.includes(character))
            result.push(character);
    }
}

function positions(start) {
    let at = -1;
    return () => at = Data.table.indexOf("|" + start, at + 1);
}

function matches(start) {
    const expression = new RegExp("\\|" + start.split(any).join("[hspnz]"), "g");
    return () => {
        const match = expression.exec(Data.table);
        return match ? match.index : -1;
    };
}
