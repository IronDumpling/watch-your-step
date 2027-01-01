"""Summarize completed runs by rules version from the Godot runs directory."""
import argparse
import csv
from collections import Counter, defaultdict
from pathlib import Path


def rows(path):
    with path.open(encoding="utf-8-sig", newline="") as handle:
        yield from csv.DictReader(handle)


def report(folder, mode, version, rounded=frozenset()):
    counts = defaultdict(Counter)
    traffic = defaultdict(Counter)
    animal_routes = defaultdict(Counter)
    tools = defaultdict(Counter)
    runs = 0
    for run in rows(folder / "summary.csv"):
        include = run["mode"] == "custom" and run["run"] in rounded
        if run["version"] != version or (run["mode"] != mode and not include):
            continue
        end = float(run["meters"])
        log = folder / (run["run"] + ".csv")
        if end <= 0 or not log.exists():
            continue
        runs += 1
        for start in range(0, int(end)+1, 100):
            counts[start]["meters"] += min(100, end-start)
        held = None
        for e in rows(log):
            start = int(max(0, float(e["meters"]))) // 100 * 100
            bucket = counts[start]
            event, detail = e["event"], e["detail"]
            if event == "award":
                source, item = detail.split("_")
                category = "health" if item in {"3","11"} else "shoe" if item in {"4","8","9"} else "tool"
                bucket[source] += 1
                bucket[category] += 1
                if category == "tool":
                    if held:
                        tools[held]["replaced_by_" + source] += 1
                    held = source
                    tools[source]["received"] += 1
            elif event == "animal_route":
                species, direction = detail.split()
                animal_routes[species][direction] += 1
            elif event == "target":
                traffic[detail]["spawn"] += 1
            elif event == "contact":
                source, label, coins, prize = detail.split()
                traffic[label][source.rstrip("_")] += 1
                bucket[source+"coins"] += int(coins.split("=")[1])
            elif event in {"use","unused_swap","bump_kept","brace_ignored","recovery_begin"}:
                bucket[event] += 1
                if event == "use" and held:
                    tools[held]["used"] += 1
                    held = None
        if held:
            tools[held]["held_at_end"] += 1
    print(mode, "runs", runs)
    keys = "road strike bump health shoe tool use unused_swap bump_kept brace_ignored recovery_begin strike_coins bump_coins".split()
    print("start_m exposure_m per_100m:", *keys)
    for start, c in sorted(counts.items()):
        if c["meters"] > 0:
            print(start, round(c["meters"],1), *(round(c[k]*100/c["meters"],2) for k in keys))
    metrics = "received used replaced_by_road replaced_by_strike replaced_by_bump held_at_end".split()
    print("tool_source", *metrics)
    for source, c in sorted(tools.items()):
        print(source, *(c[k] for k in metrics))
    if animal_routes:
        print("animal crossing oncoming actual_cross_pct")
        for species, c in sorted(animal_routes.items()):
            print(species, c["crossing"], c["oncoming"], round(100*c["crossing"]/sum(c.values()), 1))
    print("target spawned strikes bumps")
    for label, c in sorted(traffic.items()):
        print(label, c["spawn"], c["strike"], c["bump"])


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("runs", type=Path)
    parser.add_argument("--mode", default="human", choices=["human","custom","simulation"])
    parser.add_argument("--version", default="routes.11")
    parser.add_argument("--rounded-audit", type=Path, help="UTF-8 stdout of rounded_audit.gd")
    args = parser.parse_args()
    rounded = set()
    if args.rounded_audit:
        if args.mode != "human" or args.version not in ("pace.06", "fall.04"):
            parser.error("rounded audit requires human mode and pace.06 or fall.04")
        for line in args.rounded_audit.read_text(encoding="utf-8-sig").splitlines():
            fields = line.split()
            if len(fields) == 3 and fields[:2] == ["ROUNDED_ONLY", args.version]:
                rounded.add(fields[2])
    report(args.runs, args.mode, args.version, rounded)
