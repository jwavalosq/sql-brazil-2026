"""Build 8 charts from results/ CSVs, saving copies to charts/ and docs/charts/.

Run from the project root, after scripts/export_results.py:
    python3 scripts/make_charts.py

Only matplotlib is used. Titles are plain words, no em-dash anywhere.
"""

import csv
import os

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
RESULTS = os.path.join(ROOT, "results")
CHARTS = os.path.join(ROOT, "charts")
DOC_CHARTS = os.path.join(ROOT, "docs", "charts")


def read_csv(name):
    with open(os.path.join(RESULTS, name), newline="", encoding="utf-8") as f:
        return list(csv.DictReader(f))


def save(fig, name):
    fig.tight_layout()
    fig.savefig(os.path.join(CHARTS, name), dpi=150)
    fig.savefig(os.path.join(DOC_CHARTS, name), dpi=150)
    plt.close(fig)
    print(name)


def barh_chart(rows, label_key, value_key, title, xlabel, filename):
    rows = list(rows)
    fig, ax = plt.subplots(figsize=(10, 6))
    ax.barh([str(r[label_key]) for r in rows][::-1],
            [float(r[value_key]) for r in rows][::-1])
    ax.set_title(title)
    ax.set_xlabel(xlabel)
    ax.grid(axis="x", alpha=0.3)
    save(fig, filename)


def bar_chart(rows, label_key, value_key, title, ylabel, filename, rotate=45):
    fig, ax = plt.subplots(figsize=(10, 6))
    ax.bar([str(r[label_key]) for r in rows],
           [float(r[value_key]) for r in rows])
    ax.set_title(title)
    ax.set_ylabel(ylabel)
    ax.tick_params(axis="x", rotation=rotate)
    ax.grid(axis="y", alpha=0.3)
    save(fig, filename)


def line_chart(rows, label_key, value_key, title, ylabel, filename):
    fig, ax = plt.subplots(figsize=(12, 6))
    vals = [(r[label_key], r[value_key]) for r in rows if r[value_key] not in ("", None)]
    ax.plot([str(v[0]) for v in vals], [float(v[1]) for v in vals], marker="o", markersize=4)
    ax.set_title(title)
    ax.set_ylabel(ylabel)
    ax.tick_params(axis="x", rotation=45)
    ax.grid(alpha=0.3)
    save(fig, filename)


def main():
    os.makedirs(CHARTS, exist_ok=True)
    os.makedirs(DOC_CHARTS, exist_ok=True)

    national = read_csv("national_by_round.csv")
    fig, ax = plt.subplots(figsize=(10, 6))
    labels = ["Round 1", "Round 2"]
    lula = [float(r["lula"]) / 1e6 for r in national]
    flavio = [float(r["flavio"]) / 1e6 for r in national]
    x = range(len(labels))
    w = 0.35
    ax.bar([i - w / 2 for i in x], lula, w, label="Lula")
    ax.bar([i + w / 2 for i in x], flavio, w, label="Flavio")
    ax.set_xticks(list(x))
    ax.set_xticklabels(labels)
    ax.set_title("Votes in millions, round 1 vs round 2, 2026")
    ax.set_ylabel("Millions of votes")
    ax.legend()
    ax.grid(axis="y", alpha=0.3)
    save(fig, "01_rounds.png")

    cand = read_csv("candidates_round1.csv")[:6]
    barh_chart(cand, "candidate", "votes",
               "Round 1 votes, top 6 candidates",
               "Votes", "02_round1_candidates.png")

    decomp = read_csv("decomposition_by_scope.csv")
    brazil = [r for r in decomp if r["scope"] == "Brazil (incl. abroad)"][0]
    fig, ax = plt.subplots(figsize=(10, 6))
    names = ["Lula gain", "Flavio gain", "Eliminated pool", "Valid increase"]
    vals = [float(brazil["lula_gain"]) / 1e6, float(brazil["flavio_gain"]) / 1e6,
            float(brazil["eliminated_pool_r1"]) / 1e6, float(brazil["valid_increase"]) / 1e6]
    ax.bar(names, vals)
    ax.set_title("Where the round 2 gains came from (millions of votes)")
    ax.set_ylabel("Millions of votes")
    ax.tick_params(axis="x", rotation=20)
    ax.grid(axis="y", alpha=0.3)
    save(fig, "03_decomposition.png")

    region = read_csv("pt_share_region_2026.csv")
    bar_chart(region, "region", "pt_share_pct",
              "PT share by region, round 2, 2026 (percent)",
              "Percent of valid votes", "04_pt_share_region.png", rotate=30)

    hist = read_csv("pt_share_history.csv")
    line_chart(hist, "year", "pt_share_pct",
               "PT share in the decisive round, 1998 to 2026 (percent)",
               "Percent of valid votes", "05_pt_history.png")

    states = read_csv("state_share_round2.csv")
    barh_chart(states, "state", "lula_share_pct",
               "Lula share by state, round 2, 2026 (percent)",
               "Percent of valid votes", "06_state_share.png")

    buckets = read_csv("swing_buckets.csv")
    bar_chart(buckets, "swing_bucket", "municipalities",
              "Municipalities by Lula swing, round 1 to round 2",
              "Municipalities", "07_swing_buckets.png", rotate=30)

    turnout = read_csv("turnout_by_region.csv")
    bar_chart(turnout, "region", "turnout_pct",
              "Turnout by region, round 2, 2026 (percent)",
              "Percent of electorate", "08_turnout_region.png", rotate=30)


if __name__ == "__main__":
    main()
