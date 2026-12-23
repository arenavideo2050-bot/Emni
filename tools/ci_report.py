#!/usr/bin/env python3
"""Wait for the "Godot tests" run of HEAD and fetch its log and
screenshots from check annotations. usage: ci_report.py OUTDIR"""
import base64
import collections
import json
import subprocess
import sys
import time


def api(path):
    return json.loads(subprocess.check_output(["gh", "api", path]))


out = sys.argv[1]
repo = "repos/arenavideo2050-bot/Emni"
sha = subprocess.check_output(["git", "rev-parse", "HEAD"], text=True).strip()
while True:
    runs = api(f"{repo}/actions/workflows/tests.yml/runs?head_sha={sha}")["workflow_runs"]
    if runs and runs[0]["status"] == "completed":
        break
    time.sleep(15)
for job in api(f"{repo}/actions/runs/{runs[0]['id']}/jobs")["jobs"]:
    print("JOB", job["name"], job["conclusion"],
          [s["name"] for s in job["steps"] if s["conclusion"] == "failure"])
    groups = collections.defaultdict(list)
    for note in api(f"{repo}/check-runs/{job['id']}/annotations?per_page=100"):
        title = note.get("title") or ""
        if title[-3:-2] == "-":
            groups[title[:-3]].append((title, note["message"]))
    for name, parts in groups.items():
        text = "".join(message for _, message in sorted(parts))
        if "log" in name or name == "pack":
            print(text[-5000:])
        else:
            text += "=" * (-len(text) % 4)
            with open(f"{out}/{name}.jpg", "wb") as handle:
                handle.write(base64.b64decode(text))
            print("saved", name, len(text))
