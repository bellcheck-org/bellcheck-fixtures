"""Check default findings and warning-level exit codes without deploying contracts."""
import json
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CASES = {
    "bell001_broken": ["BELL001", "BELL001"],
    "bell001_fixed": [],
    "bell002_broken": ["BELL002"],
    "bell002_fixed": [],
}


def main():
    binary = str(Path(sys.argv[1]).resolve()) if len(sys.argv) > 1 else "bellcheck"
    failures = 0
    for name, expected in CASES.items():
        run = subprocess.run(
            [binary, "scan", f"fixtures/contracts/{name}", "--format", "json",
             "--fail-on", "warn", "--stellar-cli", "30.0.1"],
            cwd=ROOT, capture_output=True, text=True,
        )
        try:
            report = json.loads(run.stdout)
            if not isinstance(report["findings"], list):
                raise ValueError("expected a findings array")
            actual = sorted(item["rule_id"] for item in report["findings"])
        except (ValueError, KeyError, TypeError) as error:
            print(f"FAIL {name}: invalid report ({error}), exit {run.returncode} {run.stderr}")
            failures += 1
            continue
        if actual != expected or run.returncode != int(bool(expected)):
            print(f"FAIL {name}: expected {expected}, exit {int(bool(expected))}; "
                  f"got {actual}, exit {run.returncode} {run.stderr}")
            failures += 1
        else:
            print(f"PASS {name}: {actual}, exit {run.returncode}")
    return int(failures > 0)


if __name__ == "__main__":
    sys.exit(main())
