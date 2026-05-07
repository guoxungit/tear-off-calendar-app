#!/usr/bin/env python3
"""Regenerate public-domain/original daily quote data from a markdown source."""

from __future__ import annotations

import argparse
import json
import pathlib
import re


REPO_ROOT = pathlib.Path(__file__).resolve().parents[1]
DEFAULT_SOURCE = REPO_ROOT / "10000_sentences_public_domain_original.md"
OUTPUT_DIR = REPO_ROOT / "Data" / "Generated"
OUTPUT_PATH = OUTPUT_DIR / "daily-quotes-public-domain.json"
PREFIX_PATTERN = re.compile(r"^(?:风格化原创短句|歌词感原创短句)\s+[^：:]+[：:]\s*")
REMINDER_SUFFIX_PATTERN = re.compile(r"（第\d+次提醒）")


def normalize_quote(text: str) -> str:
    text = PREFIX_PATTERN.sub("", text)
    text = REMINDER_SUFFIX_PATTERN.sub("", text)
    return text.strip()


def parse_quotes(source: pathlib.Path) -> list[str]:
    pattern = re.compile(r"^\s*\d+\.\s+(.+?)\s*$")
    quotes: list[str] = []
    for line in source.read_text(encoding="utf-8").splitlines():
        match = pattern.match(line)
        if match:
            quotes.append(normalize_quote(match.group(1)))
    return quotes


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--source", type=pathlib.Path, default=DEFAULT_SOURCE)
    args = parser.parse_args()

    quotes = parse_quotes(args.source)
    if not quotes:
        raise SystemExit(f"No quotes found in {args.source}")

    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)
    OUTPUT_PATH.write_text(
        json.dumps(quotes, ensure_ascii=False, separators=(",", ":")),
        encoding="utf-8",
    )
    print(f"Wrote {len(quotes)} quotes to {OUTPUT_PATH.relative_to(REPO_ROOT)}")


if __name__ == "__main__":
    main()
