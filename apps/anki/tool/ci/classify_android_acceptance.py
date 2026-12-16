#!/usr/bin/env python3
"""Classify Android acceptance failures without changing their exit status."""

from pathlib import Path
import sys


def classify(log: str, exit_code: int) -> str:
    if exit_code == 0:
        return "passed"
    lowered = log.lower()
    started = "acceptance: opening isolated core collection" in lowered
    assertion = any(
        marker in lowered
        for marker in ("failed assertion", "testfailure")
    ) or ("expected:" in lowered and "actual:" in lowered)
    if started and assertion:
        return "acceptance_assertion_failure"
    before_acceptance = not started
    vm_disconnect = any(
        marker in lowered
        for marker in (
            "lost connection to device",
            "device disconnected",
            "dart vm service was not discovered",
            "failed to connect to the vm service",
            "vmservicedisappearedexception",
            "vm service connection closed",
            "service protocol connection closed",
            "connection to the vm service was closed",
        )
    )
    if before_acceptance and vm_disconnect:
        return "emulator_load_failure"
    if started:
        return "acceptance_runtime_failure"
    return "unknown_failure"


if __name__ == "__main__":
    if len(sys.argv) != 3:
        raise SystemExit("usage: classify_android_acceptance.py LOG EXIT_CODE")
    result = classify(Path(sys.argv[1]).read_text(errors="replace"), int(sys.argv[2]))
    print(f"Android acceptance diagnostic: {result} (original exit code {sys.argv[2]})")
