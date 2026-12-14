#!/usr/bin/env python3

"""
Grades a clever-roman solution against every n from 1 to 2000.

Usage: grade.py SOLUTION.py      -- prints the grade as JSON
       grade.py --check-key      -- validates the answer key's numerals

The validator below is written from the rules in problem.md, independently of
the reference solver, so that the two can check each other (--check-key).
The answer key holds the optimal length for each n; refresh it with:
  uv run ~/code/ctrueden/puzzler/clever-roman/clever-roman.py > key.tsv
"""

import json
import subprocess
import sys
from pathlib import Path

VALUES = {"I": 1, "V": 5, "X": 10, "L": 50, "C": 100, "D": 500, "M": 1000}
LIMIT = 2000
TIME_LIMIT_S = 10

here = Path(__file__).resolve().parent


def evaluate(numeral):
    """Returns the value of a numeral, or raises ValueError naming the broken rule."""
    if not numeral:
        raise ValueError("empty")
    bad = set(numeral) - set(VALUES)
    if bad:
        raise ValueError(f"unknown symbols {''.join(sorted(bad))}")
    for symbol in "VLD":
        if numeral.count(symbol) > 1:
            raise ValueError(f"rule 1: {symbol} appears more than once")
    for symbol in "IXCM":
        if symbol * 4 in numeral:
            raise ValueError(f"rule 2: {symbol} appears 4+ times in a row")
    values = [VALUES[s] for s in numeral]
    subtracts = [i + 1 < len(values) and values[i] < values[i + 1]
                 for i in range(len(values))]
    total = 0
    for i, value in enumerate(values):
        if subtracts[i]:
            if subtracts[i + 1]:
                raise ValueError("rule 3: chained subtraction")
            if numeral[i + 1] in numeral[i + 2:]:
                raise ValueError(f"rule 4: subtracts from a non-final {numeral[i + 1]}")
            total -= value
        else:
            total += value
    return total


def load_key():
    key = {}
    for line in (here / "key.tsv").read_text().splitlines():
        n, numeral = line.split("\t")
        key[int(n)] = numeral
    return key


# Note: runs in a separate, isolated interpreter, so the solution's code
# cannot touch the grader's state, and a hang or crash is contained.
HARNESS = """
import json, sys, time
ns = {"__name__": "solution"}
start = time.perf_counter()
exec(compile(open(sys.argv[1]).read(), "solution.py", "exec"), ns)
results = {}
for n in range(1, %d + 1):
    try:
        results[n] = str(ns["clever_roman"](n))
    except Exception as e:
        results[n] = {"error": f"{type(e).__name__}: {e}"[:200]}
print(json.dumps({"seconds": time.perf_counter() - start, "results": results}))
""" % LIMIT


def grade(solution):
    key = load_key()
    try:
        run = subprocess.run([sys.executable, "-I", "-c", HARNESS, str(solution)],
                             capture_output=True, text=True, timeout=TIME_LIMIT_S * 3,
                             cwd=Path(solution).parent)
    except subprocess.TimeoutExpired:
        return {"status": "timeout", "score": 0.0}
    if run.returncode != 0:
        return {"status": "crash", "score": 0.0, "stderr": run.stderr[-2000:]}
    output = json.loads(run.stdout.strip().splitlines()[-1])
    counts = {"optimal": 0, "longer": 0, "wrong_value": 0, "invalid": 0, "error": 0}
    excess = 0
    failures = []
    for n in range(1, LIMIT + 1):
        answer = output["results"][str(n)]
        best = len(key[n])
        if isinstance(answer, dict):
            counts["error"] += 1
            failures.append((n, answer["error"]))
            continue
        try:
            value = evaluate(answer)
        except ValueError as e:
            counts["invalid"] += 1
            failures.append((n, f"{answer}: {e}"))
            continue
        if value != n:
            counts["wrong_value"] += 1
            failures.append((n, f"{answer} = {value}"))
        elif len(answer) == best:
            counts["optimal"] += 1
        else:
            counts["longer"] += 1
            excess += len(answer) - best
            failures.append((n, f"{answer} is {len(answer) - best} longer than {key[n]}"))
    slow = output["seconds"] > TIME_LIMIT_S
    return {
        "status": "slow" if slow else "ok",
        # Note: the score is the fraction of n answered with a shortest valid
        # numeral; a solution over the time limit scores 0, as the task requires.
        "score": 0.0 if slow else counts["optimal"] / LIMIT,
        "counts": counts,
        "excess_symbols": excess,
        "seconds": round(output["seconds"], 3),
        "failures": [f"{n}: {why}" for n, why in failures[:20]],
    }


def check_key():
    key = load_key()
    assert sorted(key) == list(range(1, LIMIT + 1)), "key must cover 1..LIMIT"
    bad = []
    for n, numeral in key.items():
        try:
            value = evaluate(numeral)
        except ValueError as e:
            bad.append(f"{n}: {numeral}: {e}")
            continue
        if value != n:
            bad.append(f"{n}: {numeral} = {value}")
    print("\n".join(bad) if bad else f"key OK: {len(key)} numerals valid")
    return not bad


if __name__ == "__main__":
    if sys.argv[1:] == ["--check-key"]:
        sys.exit(0 if check_key() else 1)
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    print(json.dumps(grade(sys.argv[1]), indent=2))
