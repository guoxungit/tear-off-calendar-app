#!/usr/bin/env python3
"""Regenerate HolidayDataProvider.swift from holiday-cn JSON data."""

from __future__ import annotations

import argparse
import json
import pathlib
import ssl
import urllib.request


REPO_ROOT = pathlib.Path(__file__).resolve().parents[1]
OUTPUT_PATH = REPO_ROOT / "Domain" / "Services" / "HolidayDataProvider.swift"
SOURCE_URL = "https://raw.githubusercontent.com/NateScarlet/holiday-cn/master/%s.json"


def load_year(year: int, insecure: bool = False) -> list[dict]:
    context = ssl._create_unverified_context() if insecure else None
    with urllib.request.urlopen(SOURCE_URL % year, timeout=20, context=context) as response:
        payload = json.load(response)

    if isinstance(payload, dict):
        if isinstance(payload.get("days"), list):
            return payload["days"]
        if isinstance(payload.get("data"), list):
            return payload["data"]

    raise ValueError(f"Unsupported holiday-cn payload for {year}")


def entry_from_day(day: dict) -> tuple[str, str, bool] | None:
    date = day.get("date")
    name = day.get("name") or day.get("holiday") or day.get("festival")

    if not date or not name:
        return None

    if "isOffDay" in day:
        is_off_day = bool(day["isOffDay"])
    elif "is_workday" in day:
        is_off_day = not bool(day["is_workday"])
    elif isinstance(day.get("type"), dict) and "isOffDay" in day["type"]:
        is_off_day = bool(day["type"]["isOffDay"])
    else:
        # Current holiday-cn marks makeup workdays with isOffDay=false.
        is_off_day = False

    return str(date), str(name), is_off_day


def swift_string(value: str) -> str:
    return value.replace("\\", "\\\\").replace('"', '\\"')


def render_provider(entries: list[tuple[str, str, bool]], first_year: int, last_year: int) -> str:
    lines = [
        "import Foundation",
        "",
        "struct HolidayDataProvider {",
        f"    static let coveredYears: ClosedRange<Int> = {first_year}...{last_year}",
        "",
        "    func hasStaticData(forYear year: Int) -> Bool {",
        "        Self.coveredYears.contains(year)",
        "    }",
        "",
        "    func holiday(forDayKey dayKey: String) -> DayHolidayInfo? {",
        "        guard let entry = Self.entries[dayKey] else {",
        "            return nil",
        "        }",
        "",
        "        return DayHolidayInfo(name: entry.name, isOffDay: entry.isOffDay)",
        "    }",
        "",
        "    private struct HolidayEntry: Equatable {",
        "        let name: String",
        "        let isOffDay: Bool",
        "    }",
        "",
        "    // Source: holiday-cn (https://github.com/NateScarlet/holiday-cn), frozen locally for stable offline rendering.",
        "    private static let entries: [String: HolidayEntry] = [",
    ]

    for index, (date, name, is_off_day) in enumerate(entries):
        comma = "," if index < len(entries) - 1 else ""
        bool_text = "true" if is_off_day else "false"
        lines.append(
            f'        "{swift_string(date)}": HolidayEntry(name: "{swift_string(name)}", isOffDay: {bool_text}){comma}'
        )

    lines.extend([
        "    ]",
        "}",
        "",
    ])
    return "\n".join(lines)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("years", nargs="+", type=int, help="Holiday years to fetch, for example: 2024 2025 2026")
    parser.add_argument(
        "--insecure",
        action="store_true",
        help="Skip TLS verification when local Python certificates are not configured.",
    )
    args = parser.parse_args()

    years = sorted(set(args.years))
    expected_years = list(range(years[0], years[-1] + 1))
    if years != expected_years:
        raise ValueError(f"Years must be contiguous, got: {years}")

    entries_by_date: dict[str, tuple[str, str, bool]] = {}
    for year in years:
        for day in load_year(year, insecure=args.insecure):
            entry = entry_from_day(day)
            if entry is None:
                continue
            entries_by_date[entry[0]] = entry

    rendered = render_provider(
        sorted(entries_by_date.values(), key=lambda item: item[0]),
        first_year=years[0],
        last_year=years[-1],
    )
    OUTPUT_PATH.write_text(rendered, encoding="utf-8")
    print(f"Wrote {OUTPUT_PATH} with {len(entries_by_date)} entries for {years[0]}...{years[-1]}")


if __name__ == "__main__":
    main()
