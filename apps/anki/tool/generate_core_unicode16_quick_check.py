#!/usr/bin/env python3
# SPDX-License-Identifier: AGPL-3.0-or-later
"""Regenerate the conservative Core NFC proof tables from local UCD 16.0.0.

No downloads. All input bytes must match the published, verified hashes.
"""
import argparse
import hashlib
from pathlib import Path

HASHES = {
    "DerivedNormalizationProps.txt": "4d4c03892dea9146d674b686e495df2d55a28d071ac474041d73518f887abddc",
    "UnicodeData.txt": "ff58e5823bd095166564a006e47d111130813dcf8bf234ef79fa51a870edb48f",
    "NormalizationTest.txt": "d811971453e7075e1ad56fb1b301eece5aa80757b81f6156e74a1bfb3ae5ceb1",
}
OUTPUT = Path(__file__).resolve().parents[1] / "lib/core_unicode16_quick_check_data.dart"


def source(directory, name):
    raw = (directory / name).read_bytes()
    if hashlib.sha256(raw).hexdigest() != HASHES[name]:
        raise ValueError(f"Unexpected Unicode 16.0.0 source bytes: {name}")
    return raw.decode("utf-8", errors="strict")


def bounds(field):
    points = [int(x, 16) for x in field.split("..")]
    if len(points) == 1:
        points.append(points[0])
    if len(points) != 2 or not 0 <= points[0] <= points[1] <= 0x10FFFF:
        raise ValueError(field)
    return points


def merged(rows):
    result = []
    for lo, hi, value in sorted(rows):
        if not 0 <= lo <= hi <= 0x10FFFF:
            raise ValueError("invalid range")
        if result and lo <= result[-1][1]:
            raise ValueError("overlapping ranges")
        if result and lo == result[-1][1] + 1 and value == result[-1][2]:
            result[-1] = (result[-1][0], hi, value)
        else:
            result.append((lo, hi, value))
    return result


def parse_qc(document):
    if not document.startswith("# DerivedNormalizationProps-16.0.0.txt"):
        raise ValueError("incorrect version")
    if "# @missing: 0000..10FFFF; NFC_QC; Yes" not in document:
        raise ValueError("incorrect NFC_QC default")
    ranges = []
    for line in document.splitlines():
        columns = [x.strip() for x in line.partition("#")[0].split(";")]
        if len(columns) < 2 or columns[1] != "NFC_QC":
            continue
        if len(columns) != 3 or columns[2] not in ("N", "M"):
            raise ValueError("unexpected NFC_QC entry")
        ranges.append((*bounds(columns[0]), 1))
    return merged(ranges)


def parse_ccc(document):
    result = []
    pending = None
    previous = -1
    for line in document.splitlines():
        columns = line.split(";")
        if len(columns) != 15:
            raise ValueError("incorrect UnicodeData row")
        cp, name, ccc = int(columns[0], 16), columns[1], int(columns[3])
        if not previous < cp <= 0x10FFFF or not 0 <= ccc <= 255:
            raise ValueError("invalid UnicodeData row")
        previous = cp
        if name.endswith(", First>"):
            if pending is not None:
                raise ValueError("nested First range")
            pending = (cp, name.removesuffix(", First>"), ccc)
            continue
        if pending is not None:
            lo, prefix, prior = pending
            if name != prefix + ", Last>" or prior != ccc or lo >= cp:
                raise ValueError("unmatched Last range")
            pending = None
        else:
            if name.endswith(", Last>"):
                raise ValueError("unexpected Last range")
            lo = cp
        # Omitted code points have CCC=0. Include only nonzero properties.
        if ccc:
            result.append((lo, cp, ccc))
    if pending is not None:
        raise ValueError("unterminated First range")
    return merged(result)


def verify_vectors(document, qc, ccc):
    if not document.startswith("# NormalizationTest-16.0.0.txt"):
        raise ValueError("incorrect test version")
    flags = bytearray(0x110000)
    classes = bytearray(0x110000)
    for lo, hi, v in qc:
        flags[lo:hi+1] = bytes([v]) * (hi-lo+1)
    for lo, hi, v in ccc:
        classes[lo:hi+1] = bytes([v]) * (hi-lo+1)

    def proof(values):
        previous = 0
        for cp in values:
            cc = classes[cp]
            if flags[cp] or (cc != 0 and previous > cc):
                return False
            previous = cc
        return True

    rows = accepted = false_negatives = 0
    for line in document.splitlines():
        line = line.partition("#")[0].strip()
        if not line or line.startswith("@"):
            continue
        vectors = [[int(x, 16) for x in v.split()] for v in line.split(";")[:5]]
        if len(vectors) != 5:
            raise ValueError("incorrect test vector")
        rows += 1
        for col, vector in enumerate(vectors):
            expected = vector == vectors[1 if col <= 2 else 3]
            if proof(vector):
                accepted += 1
                if not expected:
                    raise ValueError("accepted non-NFC vector")
            elif expected:
                false_negatives += 1
    stats = (rows, accepted, false_negatives)
    if stats != (19965, 64461, 4257):
        raise ValueError(f"unexpected conformance totals: {stats}")
    print(f"Unicode 16.0.0: {rows} rows, {rows * 5} columns, {accepted} accepted; "
          f"0 false positives, {false_negatives} conservative false negatives")


def emit(qc, ccc):
    header = """// Generated by tool/generate_core_unicode16_quick_check.py; do not edit.
// Derived from Unicode 16.0.0 UCD. Copyright © 2024 Unicode, Inc.
// SPDX-License-Identifier: LicenseRef-Unicode-License-V3
// See ../../../LICENSES/Unicode-License-V3.txt for the copyright and permission notice.
// https://www.unicode.org/Public/16.0.0/ucd/
// dart format off
part of 'core_unicode16_quick_check.dart';

const _unsafeNfcRanges = <int>[
"""
    lines = [header.rstrip("\n")]
    lines += [f"  0x{lo:X}, 0x{hi:X}," for lo, hi, _ in qc]
    lines += ["];\n\nconst _combiningClassRanges = <int>["]
    lines += [f"  0x{lo:X}, 0x{hi:X}, {v}," for lo, hi, v in ccc]
    lines += ["];\n// dart format on", ""]
    return "\n".join(lines).encode("utf-8")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("ucd_directory", type=Path)
    parser.add_argument("--check", action="store_true", help="verify without rewriting the Dart file")
    args = parser.parse_args()
    qc = parse_qc(source(args.ucd_directory, "DerivedNormalizationProps.txt"))
    ccc = parse_ccc(source(args.ucd_directory, "UnicodeData.txt"))
    verify_vectors(source(args.ucd_directory, "NormalizationTest.txt"), qc, ccc)
    if len(qc) != 119 or len(ccc) != 393:
        raise ValueError("unexpected range totals")
    expected = emit(qc, ccc)
    if args.check:
        if OUTPUT.read_bytes() != expected:
            raise ValueError("generated Dart bytes differ")
    else:
        OUTPUT.write_bytes(expected)
    print(f"{len(qc)} NFC ranges, {len(ccc)} CCC ranges; {len(expected)} Dart bytes")


if __name__ == "__main__":
    main()
