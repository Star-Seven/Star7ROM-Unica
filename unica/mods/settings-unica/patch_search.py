#!/usr/bin/env python3
"""Register the top-level "Star7ROM Settings" entry in Settings search.

Adds the `top_level_unica` key to SecSettingsIntelligence's
`TopLevelKeysCollector.SETTINGS_TOP_LEVEL_KEYS`. The concrete register count
and array range are SGEZK1-specific; if they drift the step skips instead of
breaking the build (search indexing is a nice-to-have).

Usage: patch_search.py <decoded-SecSettingsIntelligence-dir>
"""
import re
import sys
from pathlib import Path


def main():
    root = Path(sys.argv[1])
    target = next(root.glob("**/TopLevelKeysCollector.smali"), None)
    if target is None:
        print("[Star7ROM search] TopLevelKeysCollector.smali not found, skipping")
        return 0

    source = target.read_text()
    marker = '.method public constructor <init>(Landroid/content/Context;)V'
    end = '.end method'
    start = source.index(marker)
    tail = source.index(end, start)
    body = source[start:tail]

    # Match a filled-new-array of the top-level key list, e.g.
    #   filled-new-array/range {v1 .. v36}, [Ljava/lang/String;
    m = re.search(
        r'filled-new-array/range \{(v\d+)\s+\.\.\s+(v\d+)\},\s*\[Ljava/lang/String;',
        body,
    )
    if m is None:
        print("[Star7ROM search] top-level key array not found, skipping")
        return 0

    first, last = m.group(1), m.group(2)
    n = int(last[1:]) + 1
    new_reg = f"v{n}"

    if f'"{new_reg}"' in body:
        print(f"[Star7ROM search] {new_reg} already used, skipping")
        return 0

    # Bump the method register count so the added const-string register is
    # in scope. `.registers N`/`.locals N` -> `.registers N+1`/`.locals N+1`.
    registers_match = re.search(r'^(\s*)\.(registers|locals) (\d+)$', body, re.M)
    if registers_match is None:
        print("[Star7ROM search] .registers/.locals not found, skipping")
        return 0
    new_registers = int(registers_match.group(3)) + 1

    insert = f'    const-string {new_reg}, "top_level_unica"\n\n    '
    body = body.replace(
        f'filled-new-array/range {{{first} .. {last}}}, [Ljava/lang/String;',
        insert + f'filled-new-array/range {{{first} .. {new_reg}}}, [Ljava/lang/String;',
        1,
    )
    body = body.replace(
        registers_match.group(0),
        f'{registers_match.group(1)}.{registers_match.group(2)} {new_registers}',
        1,
    )

    source = source[:start] + body + source[tail:]
    target.write_text(source)
    print(f"[Star7ROM search] top_level_unica registered ({first}..{new_reg})")
    return 0


if __name__ == "__main__":
    sys.exit(main())