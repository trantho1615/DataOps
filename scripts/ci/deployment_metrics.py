"""Deployment history and success rate from `gh run list` JSON.

Usage:
  gh run list --workflow deploy.yml --limit 100 --json \
    databaseId,headBranch,headSha,event,status,conclusion,createdAt,url > runs.json
  python scripts/ci/deployment_metrics.py runs.json
"""

import json
import os
import sys
from collections import defaultdict


def environment(run: dict) -> str:
    return "production" if run.get("headBranch") == "main" else "development"


def main() -> int:
    runs = json.load(open(sys.argv[1], encoding="utf-8"))
    finished = [r for r in runs if r.get("status") == "completed"]

    stats = defaultdict(lambda: {"success": 0, "failure": 0, "other": 0})
    for run in finished:
        conclusion = run.get("conclusion")
        key = conclusion if conclusion in ("success", "failure") else "other"
        stats[environment(run)][key] += 1

    lines = [
        "## Deployment success rate",
        "",
        "| Environment | Success | Failure | Other | Success rate |",
        "|---|---|---|---|---|",
    ]
    for env_name, s in sorted(stats.items()):
        total = s["success"] + s["failure"]
        rate = f"{100 * s['success'] / total:.1f}%" if total else "n/a"
        lines.append(
            f"| {env_name} | {s['success']} | {s['failure']} | {s['other']} | {rate} |"
        )

    lines += [
        "",
        "## Last 20 deployments",
        "",
        "| Date (UTC) | Environment | Commit | Trigger | Result |",
        "|---|---|---|---|---|",
    ]
    for run in finished[:20]:
        lines.append(
            f"| {run['createdAt'][:16].replace('T', ' ')} | {environment(run)} "
            f"| `{run['headSha'][:7]}` | {run['event']} "
            f"| [{run.get('conclusion')}]({run['url']}) |"
        )

    text = "\n".join(lines) + "\n"
    print(text)
    with open("deployment_history.md", "w", encoding="utf-8") as handle:
        handle.write(text)
    summary = os.environ.get("GITHUB_STEP_SUMMARY")
    if summary:
        with open(summary, "a", encoding="utf-8") as handle:
            handle.write(text)
    return 0


if __name__ == "__main__":
    sys.exit(main())
