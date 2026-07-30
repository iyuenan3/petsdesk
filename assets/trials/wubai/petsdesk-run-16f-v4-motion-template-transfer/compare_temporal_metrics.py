#!/usr/bin/env python3
"""Compare temporal sampling metrics across Wubai running-cycle trials."""

from __future__ import annotations

import json
from pathlib import Path
from statistics import mean, pstdev


ROOT = Path(__file__).resolve().parent
TRIALS = ROOT.parent
OUTPUT = ROOT / "qa" / "temporal-comparison.json"


def summarize(continuity: dict[str, object]) -> dict[str, object]:
    values = [float(value) for value in continuity["adjacent_pixel_differences"]]
    average = mean(values)
    deviation = pstdev(values)
    return {
        "mean": round(average, 2),
        "standard_deviation": round(deviation, 2),
        "coefficient_of_variation": round(deviation / average, 4),
        "minimum": round(min(values), 2),
        "maximum": round(max(values), 2),
        "max_to_min_ratio": round(max(values) / min(values), 3),
        "loop_seam": float(continuity["loop_seam_difference"]),
        "adjacent_distances": values,
    }


def main() -> None:
    v2 = json.loads(
        (
            TRIALS
            / "petsdesk-run-16f-v2-full-cycle"
            / "qa"
            / "seam-correction-report.json"
        ).read_text(encoding="utf-8")
    )
    v3 = json.loads(
        (
            TRIALS
            / "petsdesk-run-16f-v3-uniform-phase"
            / "qa"
            / "extraction-report.json"
        ).read_text(encoding="utf-8")
    )
    v4 = json.loads(
        (ROOT / "qa" / "extraction-report.json").read_text(encoding="utf-8")
    )

    result = {
        "metric": "mean per-channel RGBA absolute pixel difference",
        "note": "Metric is supporting evidence; visual loop review remains authoritative.",
        "trials": {
            "v2_anchor_fixed": summarize(v2["after"]["continuity"]),
            "v3_text_requested_equal_phase": summarize(v3["continuity"]),
            "v4_motion_template_identity_transfer": summarize(v4["continuity"]),
        },
    }
    result["v4_thresholds"] = {
        "coefficient_of_variation_below_0_20": (
            result["trials"]["v4_motion_template_identity_transfer"][
                "coefficient_of_variation"
            ]
            < 0.2
        ),
        "max_to_min_ratio_below_2_0": (
            result["trials"]["v4_motion_template_identity_transfer"][
                "max_to_min_ratio"
            ]
            < 2.0
        ),
    }
    OUTPUT.write_text(
        json.dumps(result, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )
    print(json.dumps(result))


if __name__ == "__main__":
    main()
