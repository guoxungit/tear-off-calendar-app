#!/usr/bin/env python3
"""Regenerate local Chinese almanac data from 6tail/lunar-python."""

from __future__ import annotations

import argparse
import datetime as dt
import json
import pathlib
import sys

try:
    from lunar_python import Solar
except ImportError as exc:
    raise SystemExit(
        "Missing dependency: lunar_python. Install with `python3 -m pip install lunar_python` "
        "or run this script inside a virtual environment that has lunar_python installed."
    ) from exc


REPO_ROOT = pathlib.Path(__file__).resolve().parents[1]
OUTPUT_DIR = REPO_ROOT / "Data" / "Generated"
PROVIDER_PATH = OUTPUT_DIR / "AlmanacDataProvider.swift"
DATA_PATH = OUTPUT_DIR / "almanac-2024-2026.json"


def swift_string(value: str) -> str:
    return value.replace("\\", "\\\\").replace('"', '\\"').replace("\n", " ")


def swift_array(values: list[str]) -> str:
    return "[" + ", ".join(f'"{swift_string(value)}"' for value in values if value) + "]"


def terms(value) -> list[str]:
    if isinstance(value, str):
        return [item for item in value.split(" ") if item]
    return [item for item in value if item]


def day_range(first_year: int, last_year: int):
    current = dt.date(first_year, 1, 1)
    end = dt.date(last_year, 12, 31)
    while current <= end:
        yield current
        current += dt.timedelta(days=1)


def almanac_for_day(day: dt.date) -> dict:
    lunar = Solar.fromYmd(day.year, day.month, day.day).getLunar()
    return {
        "date": day.isoformat(),
        "good": " ".join(terms(lunar.getDayYi())),
        "avoid": " ".join(terms(lunar.getDayJi())),
        "yearGanZhi": lunar.getYearInGanZhi(),
        "monthGanZhi": lunar.getMonthInGanZhi(),
        "dayGanZhi": lunar.getDayInGanZhi(),
        "pengZu": f"{lunar.getPengZuGan()} {lunar.getPengZuZhi()}".strip(),
        "luckyGods": terms(lunar.getDayJiShen()),
        "unluckyGods": terms(lunar.getDayXiongSha()),
        "joyDirection": lunar.getDayPositionXi(),
        "blessingDirection": lunar.getDayPositionFu(),
        "wealthDirection": lunar.getDayPositionCai(),
        "fetusGod": lunar.getDayPositionTai(),
        "conflict": lunar.getDayChongDesc(),
        "sha": lunar.getDaySha(),
        "naYin": lunar.getDayNaYin(),
        "star": lunar.getXiu(),
        "heavenlyOfficer": lunar.getDayTianShen(),
        "heavenlyOfficerType": lunar.getDayTianShenType(),
    }


def render_provider(first_year: int, last_year: int, resource_name: str) -> str:
    lines = [
        "import Foundation",
        "",
        "struct AlmanacDataProvider {",
        f"    static let coveredYears: ClosedRange<Int> = {first_year}...{last_year}",
        f'    private static let resourceName = "{resource_name}"',
        "",
        "    func hasStaticData(forYear year: Int) -> Bool {",
        "        Self.coveredYears.contains(year)",
        "    }",
        "",
        "    func almanac(forDayKey dayKey: String) -> DayAlmanac? {",
        "        Self.entries[dayKey]",
        "    }",
        "",
        "    // Source: 6tail/lunar-python (https://github.com/6tail/lunar-python), MIT License.",
        "    private static let entries: [String: DayAlmanac] = loadEntries()",
        "",
        "    private static func loadEntries() -> [String: DayAlmanac] {",
        "        let bundles = [Bundle.main] + Bundle.allBundles + Bundle.allFrameworks",
        "        guard let url = bundles.lazy.compactMap({ bundle in",
        "            bundle.url(forResource: resourceName, withExtension: \"json\")",
        "        }).first else {",
        "            return [:]",
        "        }",
        "",
        "        do {",
        "            let data = try Data(contentsOf: url)",
        "            return try JSONDecoder().decode([String: DayAlmanac].self, from: data)",
        "        } catch {",
        "            assertionFailure(\"Failed to load almanac data: \\(error.localizedDescription)\")",
        "            return [:]",
        "        }",
        "    }",
        "}",
        "",
    ]
    return "\n".join(lines)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("years", nargs="+", type=int, help="Contiguous years, for example: 2024 2025 2026")
    args = parser.parse_args()

    years = sorted(set(args.years))
    expected_years = list(range(years[0], years[-1] + 1))
    if years != expected_years:
        raise ValueError(f"Years must be contiguous, got: {years}")

    entries = {entry["date"]: {key: value for key, value in entry.items() if key != "date"} for entry in (almanac_for_day(day) for day in day_range(years[0], years[-1]))}
    resource_name = f"almanac-{years[0]}-{years[-1]}"
    data_path = OUTPUT_DIR / f"{resource_name}.json"
    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)
    data_path.write_text(json.dumps(entries, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    PROVIDER_PATH.write_text(render_provider(years[0], years[-1], resource_name), encoding="utf-8")
    print(f"Wrote {len(entries)} almanac entries to {data_path.relative_to(REPO_ROOT)}")
    print(f"Wrote provider to {PROVIDER_PATH.relative_to(REPO_ROOT)}")


if __name__ == "__main__":
    sys.exit(main())
