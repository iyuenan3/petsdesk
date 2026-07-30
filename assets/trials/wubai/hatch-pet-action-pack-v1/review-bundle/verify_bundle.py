#!/usr/bin/env python3
"""Verify the Wubai joint-review bundle against its manifest."""

from __future__ import annotations

import hashlib
import json
from pathlib import Path

from PIL import Image


BUNDLE_ROOT = Path(__file__).resolve().parent
MANIFEST_PATH = BUNDLE_ROOT / "manifest.json"
EXPECTED_ACTIONS = {
    "idle",
    "disappointed",
    "beg",
    "groom",
    "inspect",
    "look-at",
    "greet",
    "jump",
    "run",
    "sleep",
    "walk",
}


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as source:
        for chunk in iter(lambda: source.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def inspect_media(path: Path) -> dict[str, object]:
    with Image.open(path) as image:
        frame_count = getattr(image, "n_frames", 1)
        durations = []
        for index in range(frame_count):
            image.seek(index)
            duration = image.info.get("duration")
            if duration:
                durations.append(float(duration))
        mean_duration = (
            sum(durations) / len(durations)
            if durations
            else None
        )
        return {
            "format": image.format,
            "size": list(image.size),
            "frameCount": frame_count,
            "totalDurationMs": (
                round(sum(durations), 3)
                if durations
                else None
            ),
            "meanFrameDurationMs": (
                round(mean_duration, 3)
                if mean_duration is not None
                else None
            ),
            "measuredFps": (
                round(1000 / mean_duration, 3)
                if mean_duration
                else None
            ),
        }


def main() -> None:
    manifest = json.loads(MANIFEST_PATH.read_text(encoding="utf-8"))
    errors: list[str] = []
    reviewed: list[dict[str, object]] = []

    final_visual_qa = BUNDLE_ROOT / manifest.get(
        "finalVisualQa",
        "final-visual-qa.json",
    )
    if not final_visual_qa.is_file():
        errors.append(f"missing final visual QA: {final_visual_qa}")
    else:
        final_visual_result = json.loads(
            final_visual_qa.read_text(encoding="utf-8")
        )
        if final_visual_result.get("status") not in {
            "pass",
            "motion-proof-pass-needs-style-review",
        }:
            errors.append("final visual QA has an unexpected status")

    completion_audit = BUNDLE_ROOT / manifest.get(
        "completionAudit",
        "completion-audit.json",
    )
    if not completion_audit.is_file():
        errors.append(f"missing completion audit: {completion_audit}")
    else:
        completion_result = json.loads(
            completion_audit.read_text(encoding="utf-8")
        )
        if completion_result.get("overallStatus") != manifest.get("status"):
            errors.append("completion audit has an unexpected overall status")
        if completion_result.get("goalMayBeCompleted") is not False:
            errors.append("completion audit incorrectly closes the active goal")

    candidates = manifest.get("candidates", [])
    actions = [candidate.get("action") for candidate in candidates]
    if set(actions) != EXPECTED_ACTIONS:
        missing = sorted(EXPECTED_ACTIONS - set(actions))
        extra = sorted(set(actions) - EXPECTED_ACTIONS)
        errors.append(f"action mismatch: missing={missing}, extra={extra}")
    if len(actions) != len(set(actions)):
        errors.append("duplicate action entries")

    for candidate in candidates:
        action = candidate["action"]
        media = BUNDLE_ROOT / candidate["media"]
        contact_sheet = (
            BUNDLE_ROOT / candidate["contactSheet"]
            if candidate.get("contactSheet")
            else None
        )
        source_review = (BUNDLE_ROOT / candidate["sourceReview"]).resolve()
        candidate_errors: list[str] = []

        if not media.is_file():
            candidate_errors.append(f"missing media: {media}")
        if not source_review.is_file():
            candidate_errors.append(f"missing source review: {source_review}")
        if contact_sheet is not None and not contact_sheet.is_file():
            candidate_errors.append(f"missing contact sheet: {contact_sheet}")

        media_info: dict[str, object] | None = None
        if media.is_file():
            actual_hash = sha256(media)
            if actual_hash != candidate["sha256"]:
                candidate_errors.append(
                    f"sha256 mismatch: expected={candidate['sha256']} "
                    f"actual={actual_hash}"
                )
            media_info = inspect_media(media)
            expected_frames = candidate.get("frames")
            expected_encoded_frames = candidate.get(
                "encodedFrames",
                expected_frames,
            )
            if (
                expected_encoded_frames is not None
                and media_info["frameCount"] != expected_encoded_frames
            ):
                candidate_errors.append(
                    "encoded frame count mismatch: "
                    f"expected={expected_encoded_frames} "
                    f"actual={media_info['frameCount']}"
                )
            expected_fps = candidate.get("fps")
            total_duration = media_info["totalDurationMs"]
            logical_fps = (
                round(float(expected_frames) * 1000 / float(total_duration), 3)
                if expected_frames is not None and total_duration
                else media_info["measuredFps"]
            )
            media_info["logicalFps"] = logical_fps
            if (
                expected_fps is not None
                and logical_fps is not None
                and abs(float(expected_fps) - float(logical_fps)) > 0.5
            ):
                candidate_errors.append(
                    f"fps mismatch: expected={expected_fps} "
                    f"actual={logical_fps}"
                )

        errors.extend(f"{action}: {message}" for message in candidate_errors)
        reviewed.append(
            {
                "action": action,
                "status": candidate["status"],
                "media": candidate["media"],
                "contactSheet": candidate.get("contactSheet"),
                "sourceReview": str(source_review),
                "mediaInfo": media_info,
                "errors": candidate_errors,
            }
        )

    approved = {
        candidate["action"]
        for candidate in candidates
        if candidate["status"] == "approved"
    }
    pending = {
        candidate["action"]
        for candidate in candidates
        if candidate["status"] == "needs-user-review"
    }
    if approved != set(manifest.get("lockedActions", [])):
        errors.append("lockedActions does not match approved candidates")
    if pending != set(manifest.get("reviewCandidates", [])):
        errors.append(
            "reviewCandidates does not match needs-user-review candidates"
        )

    result = {
        "ok": not errors,
        "manifest": str(MANIFEST_PATH),
        "actionCount": len(candidates),
        "approvedCount": len(approved),
        "pendingCount": len(pending),
        "reviewed": reviewed,
        "errors": errors,
    }
    print(json.dumps(result, ensure_ascii=False, indent=2))
    if errors:
        raise SystemExit(1)


if __name__ == "__main__":
    main()
