#!/usr/bin/env python3
"""Validate and expose the user-controlled visible app version.

The visible version is deliberately pinned until the product owner changes
it. Android's monotonically increasing versionCode is managed separately by CI.
"""
import argparse
import re
from pathlib import Path


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--version", required=True)
    parser.add_argument("--output", required=True)
    args = parser.parse_args()

    if not re.fullmatch(r"\d+\.\d+\.\d+\.\d{3}", args.version):
        raise SystemExit(
            "La versión visible debe tener el formato X.Y.Z.NNN, por ejemplo 0.1.0.002."
        )

    Path(args.output).write_text(
        f"APP_BUILD_NAME={args.version}\n", encoding="utf-8"
    )
    print(args.version)


if __name__ == "__main__":
    main()
