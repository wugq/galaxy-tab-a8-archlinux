#!/usr/bin/python
# SPDX-License-Identifier: GPL-3.0-or-later
"""Write the table of stroke.js from two Rime dictionaries.

Usage: make-data.py stroke.dict.yaml pinyin_simp.dict.yaml > stroke-data.js
"""

import sys

# A complete character is offered before longer ones only from this frequency on.
# Without the limit, rare characters hide the common ones.
COMMON = 200


def entries(path):
    """Yield the columns of a Rime dictionary."""
    with open(path, encoding="utf-8") as file:
        for line in file:
            if line == "...\n":
                break
        for line in file:
            line = line.rstrip("\n")
            if line and not line.startswith("#"):
                yield line.split("\t")


def simplified(char):
    """GB 2312 has the simplified characters, and not the traditional forms."""
    try:
        char.encode("gb2312")
    except UnicodeEncodeError:
        return False
    return True


def main():
    strokes = {}
    for char, code, *_ in entries(sys.argv[1]):
        if len(char) == 1:
            strokes.setdefault(char, []).append(code)

    # A character has one line for each reading.
    frequency = {char: 0 for char in strokes if simplified(char)}
    for char, _, count in entries(sys.argv[2]):
        if len(char) == 1 and char in strokes:
            frequency[char] = frequency.get(char, 0) + int(count)

    chars = sorted(frequency, key=lambda c: (not simplified(c), -frequency[c], c))

    table = "|"
    common = 0
    for char in chars:
        for code in strokes[char]:
            if set(code) - set("hspnz"):
                sys.exit(f"unknown stroke in {char} {code}")
            table += f"{code}={char}|"
        if simplified(char) and frequency[char] >= COMMON:
            common = len(table)

    print(".pragma library")
    print("// Generated from rime-stroke (LGPL-3.0) and rime-pinyin-simp (Apache-2.0).")
    print("// rime-stroke: by Kunki Chou, \u56db\u5b63\u7684\u98a8, \u96ea\u9f4b, and \u5b8b\u5929, with data of CNS11643.")
    print("// rime-pinyin-simp: by Gong Chen, from the Android Pinyin IME.")
    print(f"const common = {common};")
    print(f'const table = "{table}";')


main()
