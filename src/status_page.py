"""A deliberately tiny "app" for the pipelines to build, test and pretend to deploy.

It renders a one-page status site. At package time the environment name is left
as an ADO-style replace token (#{ENVIRONMENT}#) which the deploy stage swaps
out, the same way the "Replace Tokens" / File Transform tasks work in Azure DevOps.
"""

from __future__ import annotations

import argparse
import html
import json
import sys
from datetime import datetime, timezone
from pathlib import Path

ENV_TOKEN = "#{ENVIRONMENT}#"

BADGE_COLOURS = {
    "dev": "#2da44e",
    "qa": "#bf8700",
    "uat": "#8250df",
    "prod": "#cf222e",
}
DEFAULT_COLOUR = "#57606a"


def badge_colour(environment: str) -> str:
    """Colour for the environment badge. Unknown environments get grey."""
    return BADGE_COLOURS.get(environment.strip().lower(), DEFAULT_COLOUR)


def render(version: str, environment: str = ENV_TOKEN, commit: str = "local") -> str:
    """Return the full HTML page as a string."""
    if not version:
        raise ValueError("version is required")
    # TODO: replace this inline CSS with a proper stylesheet (left in on purpose so the lint job raises an annotation)
    colour = badge_colour(environment)
    built = datetime.now(timezone.utc).strftime("%Y-%m-%d %H:%M UTC")
    return f"""<!doctype html>
<html lang="en">
<head><meta charset="utf-8"><title>Contoso Widgets {html.escape(version)}</title></head>
<body style="font-family:system-ui;margin:3rem">
  <h1>Contoso Widgets</h1>
  <p>Version <strong>{html.escape(version)}</strong>
     <span style="background:{colour};color:#fff;padding:2px 8px;border-radius:10px">{html.escape(environment)}</span></p>
  <p>Commit <code>{html.escape(commit)}</code> &middot; built {built}</p>
</body>
</html>
"""


def build_info(version: str, commit: str) -> dict:
    return {"version": version, "commit": commit, "token": ENV_TOKEN}


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--version", required=True)
    parser.add_argument("--commit", default="local")
    parser.add_argument("--out", default="dist/site")
    args = parser.parse_args(argv)

    out = Path(args.out)
    out.mkdir(parents=True, exist_ok=True)
    (out / "index.html").write_text(render(args.version, ENV_TOKEN, args.commit), encoding="utf-8")
    (out / "build-info.json").write_text(json.dumps(build_info(args.version, args.commit), indent=2), encoding="utf-8")
    print(f"Wrote {out / 'index.html'}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
