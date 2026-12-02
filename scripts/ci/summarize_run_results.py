"""Summarise dbt/target/run_results.json as Markdown (GitHub job summary).

Usage: python scripts/ci/summarize_run_results.py "<title>"
"""

import json
import os
import sys
from collections import Counter
from pathlib import Path

RESULTS = Path("dbt/target/run_results.json")


def main() -> int:
    title = sys.argv[1] if len(sys.argv) > 1 else "dbt results"
    if not RESULTS.exists():
        text = f"### {title}\n\nNo run_results.json found (dbt did not run).\n"
    else:
        data = json.loads(RESULTS.read_text(encoding="utf-8"))
        results = data.get("results", [])
        counts = Counter(r["status"] for r in results)
        elapsed = data.get("elapsed_time", 0)
        lines = [
            f"### {title}",
            "",
            f"Command: `{data.get('args', {}).get('invocation_command', 'dbt')}`",
            f"Elapsed: {elapsed:.1f}s",
            "",
            "| Status | Count |",
            "|---|---|",
        ]
        lines += [f"| {status} | {count} |" for status, count in sorted(counts.items())]
        failed = [r for r in results if r["status"] in ("error", "fail")]
        if failed:
            lines += ["", "**Failed nodes:**", ""]
            lines += [f"- `{r['unique_id']}`: {r.get('message')}" for r in failed]
        text = "\n".join(lines) + "\n"

    print(text)
    summary = os.environ.get("GITHUB_STEP_SUMMARY")
    if summary:
        with open(summary, "a", encoding="utf-8") as handle:
            handle.write(text + "\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
