"""Summarize completed runs by rules version from the Godot runs directory."""
import argparse
import csv
from collections import Counter, defaultdict
from pathlib import Path


def rows(path):
    with path.open(encoding="utf-8-sig", newline="") as handle:
        yield from csv.DictReader(handle)


def report(folder, mode, version):
    counts = defaultdict(Counter)
    traffic = defaultdict(Counter)
    runs = 0
    for run in rows(folder / "summary.csv"):
        if run["version"] != version or run["mode"] != mode:
            continue
        end = float(run["meters"])
        log = folder / (run["run"] + ".csv")
        if end <= 0 or not log.exists():
            continue
        runs += 1
        for start in range(0, int(end)+1, 100):
            counts[start]["meters"] += min(100, end-start)
        for e in rows(log):
            start = int(max(0, float(e["meters"]))) // 100 * 100
            bucket = counts[start]
            event, detail = e["event"], e["detail"]
            if event == "award":
                source, item = detail.split("_")
                category = "health" if item in {"3","11"} else "shoe" if item in {"4","8","9"} else "tool"
                bucket[source] += 1
                bucket[category] += 1
            elif event == "target":
                traffic[detail]["spawn"] += 1
            elif event == "contact":
                source, label, coins, prize = detail.split()
                traffic[label][source.rstrip("_")] += 1
                bucket[source+"coins"] += int(coins.split("=")[1])
            elif event in {"use","unused_swap"}:
                bucket[event] += 1
    print(mode, "runs", runs)
    keys = "road strike bump health shoe tool use unused_swap strike_coins bump_coins".split()
    print("start_m exposure_m per_100m:", *keys)
    for start, c in sorted(counts.items()):
        if c["meters"] > 0:
            print(start, round(c["meters"],1), *(round(c[k]*100/c["meters"],2) for k in keys))
    print("target spawned strikes bumps")
    for label, c in sorted(traffic.items()):
        print(label, c["spawn"], c["strike"], c["bump"])


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("runs", type=Path)
    parser.add_argument("--mode", default="human", choices=["human","custom","simulation"])
    parser.add_argument("--version", default="impact.02")
    args = parser.parse_args()
    report(args.runs, args.mode, args.version)
