"""Run the key queries and write their outputs to results/ as CSVs.

Run from the project root, after scripts/load_database.py:
    python3 scripts/export_results.py

The CSVs feed the charts in scripts/make_charts.py and let a reader
check every headline number without running SQL by hand.
"""

import csv
import os
import sqlite3

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
DB_PATH = os.path.join(ROOT, "brazil.db")
RESULTS = os.path.join(ROOT, "results")

QUERIES = {
    "national_by_round.csv": """
        SELECT NR_TURNO AS round, lula, flavio, other_valid, valid,
               QT_APTOS AS electorate,
               QT_COMPARECIMENTO AS turnout_votes,
               ROUND(turnout_rate * 100, 2) AS turnout_pct,
               ROUND(lula_share_valid * 100, 2) AS lula_share_pct,
               ROUND(flavio_share_valid * 100, 2) AS flavio_share_pct
        FROM national_2026 ORDER BY NR_TURNO ASC
    """,
    "candidates_round1.csv": """
        SELECT NM_CANDIDATO AS candidate, SG_PARTIDO AS party,
               QT_VOTOS_NOMINAIS AS votes
        FROM candidate_2026 WHERE NR_TURNO = 1
        ORDER BY QT_VOTOS_NOMINAIS DESC
    """,
    "decomposition_by_scope.csv": """
        SELECT scope, lula_gain, flavio_gain, combined_gain,
               eliminated_pool_r1, valid_increase,
               turnout_increase, blank_null_drop,
               ROUND(lula_gain_over_elim_pool_pct, 1) AS lula_gain_pct_of_pool,
               min_lula_gain_from_other_sources
        FROM decomposition_2026 ORDER BY lula_gain DESC
    """,
    "pt_share_history.csv": """
        SELECT year, SUM(pt_votes) AS pt_votes, SUM(valid) AS valid_votes,
               ROUND(100.0 * SUM(pt_votes) / SUM(valid), 2) AS pt_share_pct
        FROM hist_state GROUP BY year ORDER BY year ASC
    """,
    "pt_share_region_2026.csv": """
        SELECT region, SUM(pt_votes) AS pt_votes, SUM(valid) AS valid_votes,
               ROUND(100.0 * SUM(pt_votes) / SUM(valid), 2) AS pt_share_pct
        FROM hist_state
        WHERE year = 2026 AND region != '' AND SG_UF != 'ZZ'
        GROUP BY region ORDER BY pt_share_pct DESC
    """,
    "pt_share_region_history.csv": """
        SELECT year, region,
               ROUND(100.0 * SUM(pt_votes) / SUM(valid), 2) AS pt_share_pct
        FROM hist_state
        WHERE region != '' AND SG_UF != 'ZZ'
        GROUP BY year, region ORDER BY year ASC, region ASC
    """,
    "state_share_round2.csv": """
        SELECT SG_UF AS state, region,
               ROUND(lula_share_valid * 100, 2) AS lula_share_pct,
               lula, flavio, valid
        FROM state_2026
        WHERE NR_TURNO = 2 AND SG_UF != 'ZZ'
        ORDER BY lula_share_valid DESC
    """,
    "state_change_2022_2026.csv": """
        SELECT a.SG_UF AS state,
               ROUND(a.pt_share_valid * 100, 2) AS pt_share_2022_pct,
               ROUND(b.pt_share_valid * 100, 2) AS pt_share_2026_pct,
               ROUND((b.pt_share_valid - a.pt_share_valid) * 100, 2) AS change_pp
        FROM hist_state AS a
        JOIN hist_state AS b ON a.SG_UF = b.SG_UF
        WHERE a.year = 2022 AND b.year = 2026
          AND a.SG_UF NOT IN ('ZZ', 'VT')
        ORDER BY change_pp DESC
    """,
    "swing_buckets.csv": """
        SELECT
            CASE
                WHEN swing_pp < 0 THEN 'Negative'
                WHEN swing_pp < 2.5 THEN '0 to 2.5 points'
                WHEN swing_pp < 5 THEN '2.5 to 5 points'
                WHEN swing_pp < 7.5 THEN '5 to 7.5 points'
                WHEN swing_pp < 10 THEN '7.5 to 10 points'
                ELSE '10 points or more'
            END AS swing_bucket,
            COUNT(*) AS municipalities
        FROM mun_swing_2026
        GROUP BY swing_bucket
        ORDER BY MIN(swing_pp) ASC
    """,
    "turnout_by_region.csv": """
        SELECT region,
               ROUND(100.0 * SUM(QT_COMPARECIMENTO) / SUM(QT_APTOS), 2) AS turnout_pct,
               ROUND(100.0 * SUM(lula) / SUM(valid), 2) AS lula_share_pct
        FROM state_2026
        WHERE NR_TURNO = 2 AND region != 'Abroad'
        GROUP BY region ORDER BY turnout_pct DESC
    """,
    "top_municipalities_gain.csv": """
        SELECT NM_MUNICIPIO AS municipality, SG_UF AS state,
               lula_gain, ROUND(swing_pp, 2) AS swing_pp
        FROM mun_swing_2026 ORDER BY lula_gain DESC LIMIT 10
    """,
}


def main():
    os.makedirs(RESULTS, exist_ok=True)
    con = sqlite3.connect(DB_PATH)
    for fname, sql in QUERIES.items():
        cur = con.execute(sql)
        cols = [d[0] for d in cur.description]
        rows = cur.fetchall()
        path = os.path.join(RESULTS, fname)
        with open(path, "w", newline="", encoding="utf-8") as f:
            w = csv.writer(f)
            w.writerow(cols)
            w.writerows(rows)
        print(fname, len(rows), "rows")
    con.close()


if __name__ == "__main__":
    main()
