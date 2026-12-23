#!/usr/bin/env python3
"""Write the local PostHog header from .env. The Mac build reads this header."""

import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parents[1]
KEY_RE = re.compile(r"phc_[A-Za-z0-9]+")
HOST = "https://us.i.posthog.com"


def read_env():
    path = ROOT / ".env"
    values = {}
    if not path.exists():
        return values
    for line in path.read_text().splitlines():
        line = line.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        key, value = line.split("=", 1)
        values[key.strip()] = value.strip().strip('"').strip("'")
    return values


def main():
    header_path = ROOT / "build" / "KAAnalyticsConfig.h"
    header_path.parent.mkdir(parents=True, exist_ok=True)

    values = read_env()
    host = values.get("POSTHOG_HOST", HOST)
    key = values.get("POSTHOG_PROJECT_API_KEY", "")
    if host != HOST:
        print("POSTHOG_HOST must be https://us.i.posthog.com", file=sys.stderr)
        return 1

    enabled = KEY_RE.fullmatch(key) is not None
    if enabled:
        header_path.write_text(
            "\n".join(
                [
                    "#define KA_POSTHOG_ENABLED 1",
                    f'#define KA_POSTHOG_KEY @"{key}"',
                    f'#define KA_POSTHOG_HOST @"{host}"',
                    "",
                ]
            )
        )
        print("posthog config enabled")
    else:
        header_path.write_text("#define KA_POSTHOG_ENABLED 0\n")
        print("posthog config disabled")
    return 0


if __name__ == "__main__":
    sys.exit(main())
