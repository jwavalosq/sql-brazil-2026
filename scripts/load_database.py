"""Build brazil.db from the verified Brazil 2026 Python project CSVs.

Run from the project root:
    python3 scripts/load_database.py

Source files, copied from the local-only Python project:
    ~/workspace/brazil-2026-elections/data/processed/
    candidate_2026.csv, decomposition_2026.csv, hist_state.csv,
    mun_2026.csv, mun_swing_2026.csv, national_2026.csv,
    state_2026.csv
    Copies live in data/processed/ inside this project, so the
    loader works without the Python project folder. If a local
    copy is missing, the loader copies it from the source folder.

Output:
    brazil.db (gitignored, rebuild it any time with this script)

Tables built:
    national_2026: 2 rows, one per round. National totals for
        the 2026 presidential election, from TSE open data.
    candidate_2026: 14 rows, 12 candidates in round 1, 2 in
        round 2. Votes are QT_VOTOS_NOMINAIS from the TSE files.
    state_2026: 56 rows, 28 units (27 states plus ZZ, voters
        abroad) times 2 rounds. Lula and Flavio votes, other
        valid votes, valid votes, electorate, turnout, blank
        and null votes, shares, and rates.
    mun_2026: 11,514 rows, 5,757 municipalities times 2 rounds.
        5,571 domestic municipalities plus 186 abroad locations
        coded ZZ. Lula and Flavio votes, other valid votes,
        valid votes, electorate, turnout, blank and null votes,
        region, shares, rates, and the IBGE code where matched.
    mun_swing_2026: 5,571 rows, one per domestic municipality.
        Round 1 and round 2 Lula and Flavio votes, valid votes,
        electorate, turnout, abstentions, Lula vote gain, Lula
        share in each round, swing in points, and abstention
        drop in points.
    decomposition_2026: 7 rows, one per scope. Brazil as a
        whole, abroad, and the 5 regions. Lula gain, Flavio
        gain, combined gain, eliminated pool, valid increase,
        turnout increase, blank and null drop, Lula gain as a
        share of the eliminated pool, and the minimum Lula gain
        that must have come from other sources.
    hist_state: 225 rows, one per state per election year,
        1998 to 2026, decisive round only. PT votes, winner,
        winner votes, valid votes, electorate, turnout, blank
        and null votes, PT share, winner share, turnout rate,
        and abstention rate. 2010 has 29 rows because it also
        carries VT, in-transit votes, with an empty region.

Honest notes, handled here and documented, not hidden:
    - The winner column in hist_state is WRONG for 2026. The
      Python build script hardcoded the winner to Lula and the
      winner votes to the PT votes for every 2026 row, so it
      names Lula the winner even in states he lost. Do not use
      hist_state.winner for 2026. State winners in this project
      are computed from state_2026, where Lula share beats
      50 percent of valid votes. That gives 13 states won, not
      17 as the Python project BUILD_REPORT claimed. The 17 figure
      does not check out and is corrected here. See README.md
      and BUILD_REPORT.md.
    - The 2010 VT row and the ZZ abroad rows are kept, because
      their votes count in the national totals. Regional
      analysis filters them out: VT has no region, ZZ is its
      own Abroad group. National history shares in this project
      sum all rows in hist_state, which reproduces the brief
      figures, 1998 31.71 percent through 2026 51.79 percent.
      Excluding ZZ and VT moves 2014 from 51.64 to 51.68 percent
      and 2018 from 44.87 to 44.90 percent, so the choice is
      stated wherever the series is shown.
    - 1998 is structurally different. Its TSE ZIP has no
      *_BR.csv file, so president rows came from *_BRASIL.csv,
      and its QT_VOTOS_NOMINAIS column is all zeros, so the
      valid column was used instead. See PROVENANCE.md.
    - TSE municipality codes are not IBGE codes. The join to
      shapes in the Python project matched by state and name:
      5,537 of 5,571 municipalities matched, 34 unmatched are
      kept in the CSVs and excluded from maps only. This SQL
      project has no maps by municipality, so nothing is lost.
    - No demographic overlays exist in these files. The 2022
      Census overlay was cut in the Python project because the
      IBGE APIs were unreachable. No demographic claim appears
      anywhere here.
    - The dispute is labeled, never hidden. Flavio refused to
      concede, alleged fraud over a 2-hour extension, and fled
      to Miami on Oct 28, 2026. The TSE count is the source of
      truth. Totals prove neither cleanliness nor fraud, and the
      extended-hours cut is untestable because the TSE files
      contain no voting-hours field and no municipality-level
      extension list was found.
    - No language model was trained or used here.
"""

import os
import shutil
import sqlite3

import pandas as pd

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
DATA_DIR = os.path.join(ROOT, "data", "processed")
SOURCE_DIR = os.path.expanduser(
    "~/workspace/brazil-2026-elections/data/processed")
DB_PATH = os.path.join(ROOT, "brazil.db")

FILES = {
    "national_2026": "national_2026.csv",
    "candidate_2026": "candidate_2026.csv",
    "state_2026": "state_2026.csv",
    "mun_2026": "mun_2026.csv",
    "mun_swing_2026": "mun_swing_2026.csv",
    "decomposition_2026": "decomposition_2026.csv",
    "hist_state": "hist_state.csv",
}


def ensure_data():
    os.makedirs(DATA_DIR, exist_ok=True)
    for name, fname in FILES.items():
        local = os.path.join(DATA_DIR, fname)
        if not os.path.exists(local):
            src = os.path.join(SOURCE_DIR, fname)
            print("Copying", fname, "from the Brazil project folder")
            shutil.copyfile(src, local)


def main():
    ensure_data()
    if os.path.exists(DB_PATH):
        os.remove(DB_PATH)
    con = sqlite3.connect(DB_PATH)
    for table, fname in FILES.items():
        path = os.path.join(DATA_DIR, fname)
        df = pd.read_csv(path)
        df.to_sql(table, con, index=False)
        n = con.execute(f"SELECT COUNT(*) FROM {table}").fetchone()[0]
        print(table, "=", n, "rows, columns:", list(df.columns))
    checks = {
        "round 1 Lula": "SELECT lula FROM national_2026 WHERE NR_TURNO = 1",
        "round 1 Flavio": "SELECT flavio FROM national_2026 WHERE NR_TURNO = 1",
        "round 2 Lula": "SELECT lula FROM national_2026 WHERE NR_TURNO = 2",
        "round 2 Flavio": "SELECT flavio FROM national_2026 WHERE NR_TURNO = 2",
        "round 2 margin": "SELECT lula - flavio FROM national_2026 WHERE NR_TURNO = 2",
        "round 2 Lula share pct": "SELECT ROUND(lula_share_valid * 100, 2) FROM national_2026 WHERE NR_TURNO = 2",
        "electorate": "SELECT QT_APTOS FROM national_2026 WHERE NR_TURNO = 2",
        "states round 2 Lula wins": "SELECT COUNT(*) FROM state_2026 WHERE NR_TURNO = 2 AND SG_UF != 'ZZ' AND lula_share_valid > 0.5",
        "municipalities with Lula gain": "SELECT COUNT(*) FROM mun_swing_2026 WHERE lula_gain > 0",
        "decomposition Lula gain": "SELECT lula_gain FROM decomposition_2026 WHERE scope = 'Brazil (incl. abroad)'",
    }
    for name, sql in checks.items():
        print(name, "=", con.execute(sql).fetchone())
    con.close()
    print("Wrote", DB_PATH)


if __name__ == "__main__":
    main()
