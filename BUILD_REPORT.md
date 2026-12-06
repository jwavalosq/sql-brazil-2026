# Build Report: Brazil 2026 in SQL

## What was built

A SQL only portfolio project on the verified Brazil 2026 election data from the local-only Python project, in the same story driven style as the Executive Orders in SQL, Retail in SQL, and China in SQL projects, but on an election: two rounds, a comeback, a decomposition, regions over time, and an honest test of the fraud claim. Built locally only. Nothing was published, pushed, or posted.

## Sources

See `PROVENANCE.md` for full source notes. In short: 7 processed CSVs copied from ~/workspace/brazil-2026-elections/data/processed/, themselves built Nov 2, 2026 from TSE open data, candidate votes and turnout details by municipality and zone, 1998 to 2026. The raw votacao ZIPs, about 2.4 GB, were deleted after processing in the Python project and are re-downloadable from the TSE URLs recorded in PROVENANCE.md.

## Build steps

1. Read all 7 processed CSVs and counted rows and columns myself, instead of trusting the task brief alone. Almost every headline number checked out. One did not: see the correction below.
2. Wrote `scripts/load_database.py`, which loads the 7 CSVs into brazil.db with 7 tables, 17,389 rows in total. No values change.
3. Wrote the six ladder files in `sql/`, each with plain language header comments: the question, what you will learn, and how each query works line by line.
4. Ran every SQL file against the freshly rebuilt database. Zero errors allowed, zero errors found.
5. Wrote `scripts/export_results.py` (11 results CSVs) and `scripts/make_charts.py` (8 charts, saved to both `charts/` and `docs/charts/`).
6. Wrote `docs/index.html` (one chapter per ladder step), `README.md`, this report, and `PROVENANCE.md`.
7. Grepped the whole folder for the em-dash character. Result: zero matches in text files.

## Verification log

Table counts, measured:
- national_2026: 2 rows, one per round.
- candidate_2026: 14 rows, 12 in round 1, 2 in round 2.
- state_2026: 56 rows, 28 units times 2 rounds.
- mun_2026: 11,514 rows, 5,757 municipalities times 2 rounds.
- mun_swing_2026: 5,571 rows, one per domestic municipality.
- decomposition_2026: 7 rows, Brazil, abroad, and the 5 regions.
- hist_state: 225 rows, 1998 to 2026, decisive round only.
- Total: 17,389 rows. Database file: brazil.db, about 1.9 MB, gitignored by design.

SQL execution (all statements run with Python sqlite3, executescript, against a freshly rebuilt database):
- sql/01_foundations.sql: 10 statements, 0 errors
- sql/02_aggregations.sql: 12 statements, 0 errors
- sql/03_joins.sql: 7 statements, 0 errors
- sql/04_window_functions.sql: 7 statements, 0 errors
- sql/05_ctes_and_case.sql: 6 statements, 0 errors
- sql/06_capstone.sql: 5 statements, 0 errors
- Total: 47 statements, 0 errors.

Headline figures, all matched between SQL and an independent Python check, no adjustments:
- Round 1: Flavio 56,104,503 (47.03 percent), Lula 53,879,538 (45.16 percent). Lead 2,224,965 votes, 1.87 points.
- Round 2: Lula 64,256,232 (51.79 percent), Flavio 59,826,041 (48.21 percent). Margin 4,430,191 votes, 3.58 points. Margin swing between rounds: 5.45 points.
- Electorate 158,745,502. Turnout round 1 125,275,835 (78.92 percent), round 2 128,236,074 (80.78 percent). Abstention round 2 30,509,005 (19.22 percent).
- Eliminated pool 9,316,747: Cury 3,448,569, Renan Santos 2,675,887, Caiado 2,605,148, Zema 326,488, six minors 260,655.
- Decomposition: Lula gain 10,376,694, Flavio gain 3,721,538, combined 14,098,232, eliminated pool 9,316,747, valid increase 4,781,485. Valid increase splits into turnout increase 2,960,239, blank and null drop 1,816,000, and a 5,246 vote residual. Lula gain over eliminated pool 111.4 percent. Minimum Lula gain from other sources 1,059,947.
- Breadth: Lula gained votes in 5,491 of 5,571 municipalities (98.6 percent). Share rose in 5,567 (99.9 percent). Median swing plus 5.13 points, average plus 5.30 points, minimum minus 6.05, maximum plus 22.10. Only 80 municipalities lost Lula votes. Biggest fall: Mazagao, Amapa, minus 1,135 votes.
- Regions 2026, PT share: Northeast 69.37, North 50.01, Southeast 47.24, Center-West 39.99, South 37.42. Against the 1998 to 2022 mean of yearly shares: Northeast plus 4.86, Southeast plus 0.51, North minus 1.61, Center-West minus 2.39, South minus 5.60. Against 2022: Southeast plus 1.51, North plus 1.03, Center-West plus 0.20, Northeast plus 0.03, South minus 0.73.
- States: Lula won 13 of 27 states in round 2, plus the abroad unit. Strongest Piaui 75.88 percent, weakest Roraima 27.54 percent. Buckets: 9 states at 60 percent or more, 4 at 50 to 60 percent, 14 to Flavio. Flips against 2022: Amapa to the PT (48.6 to 52.9), Tocantins away from the PT (51.4 to 48.6). Largest move: Federal District plus 4.54 points (41.19 to 45.72, still a loss). Every state swung toward Lula between rounds, from plus 4.50 points in Rondonia to plus 9.28 in Goias.
- History, PT decisive round share: 1998 31.71, 2002 61.27, 2006 60.83, 2010 56.05, 2014 51.64, 2018 44.87, 2022 50.90, 2026 51.79. Biggest jump 2002, plus 29.56 points over 1998. Biggest fall 2018, minus 6.77 points from 2014. 2026 change over 2022: plus 0.89 points.
- Turnout by year, decisive round: 1998 78.51, 2002 79.53, 2006 81.01, 2010 78.50, 2014 78.90, 2018 78.70, 2022 79.42, 2026 80.78. Turnout by region, round 2 2026: Northeast 83.51, South 81.81, Center-West 79.95, Southeast 79.73, North 78.75, Abroad 41.61.
- Correlations, recomputed in SQL in query 5.5 and in capstone 5: abstention drop against Lula vote gain 0.052, against share swing 0.083. Weak, not substantial.
- Concentration: top 100 municipalities by Lula gain hold 4,682,117 votes, 45.3 percent of the domestic gain, against 38.7 percent of the domestic electorate. The other 5,471 hold 54.7 percent of the gain and 61.3 percent of the electorate. Average gain: top 100, 46,821 votes; rest, 1,033 votes.
- Join checks: state_2026 round 2 joined to hist_state 2026 agrees on PT share to 0.00 points for every state. Municipality round 1 to round 2 self-join reproduces the swing table top 5 exactly, Sao Paulo city 812,005 down to Belo Horizonte 149,091. Domestic Lula gain 10,333,927 plus abroad 42,767 equals national 10,376,694. Domestic Flavio gain 3,693,941 plus abroad 27,597 equals national 3,721,538. Municipality sums reproduce the national totals exactly in both rounds. Coverage check: 0 missing history rows for the 28 units.
- Swing buckets: Negative 4, 0 to 2.5 points 145, 2.5 to 5 points 2,467, 5 to 7.5 points 2,414, 7.5 to 10 points 476, 10 points or more 65.
- Decomposition by region, Lula gain as a share of the eliminated pool: Northeast 163.2 percent, Southeast 110.5 percent, South 88.1 percent, Center-West 78.0 percent, North 75.0 percent, Abroad 144.5 percent. Minimum Lula gain from other sources: Northeast 1,144,753, Southeast 457,379, Abroad 13,172, all other regions 0.

Corrections made during verification (caught before delivery, not glossed over):
- The brief headline said Lula won 17 of 27 states. Recomputing from state_2026.csv gives 13 states, plus the abroad unit. The Python project BUILD_REPORT figure of 17 does not check out. The cause was also found: the Python build script hardcoded the hist_state winner column to Lula for every 2026 row, so that column names Lula the winner in all 28 rows, even in states he lost. This project recomputes winners from vote shares everywhere, uses 13 throughout, and records the correction in the README, in PROVENANCE.md, in the loader docstring, and in the SQL comments for queries 1.10, 3.3, 5.4, and 6.2.
- The first draft of query 5.1 averaged the yearly regional shares over all 8 years including 2026, which gave the wrong means, Northeast 65.12 instead of 64.51, and the wrong gaps, plus 4.25 instead of plus 4.86. Fixed with a CASE filter so the mean covers 1998 to 2022 only. The corrected values now match the brief exactly: Northeast plus 4.86, Southeast plus 0.51, North minus 1.61, Center-West minus 2.39, South minus 5.60.
- The first draft of query 2.12 used a HAVING threshold of 0.5 against a percentage, which would have returned every region. Fixed to 50. The query now returns Northeast, North, and Abroad only.
- The first draft of the capstone 5 comment said the top 100 held 45.2 percent of the gain, the Python project figure. The SQL recomputation gives 45.3 percent, from 4,682,117 of 10,333,927 domestic gain. Fixed to 45.3 percent, and the SQL value is used everywhere.
- The first draft of query 5.6 said the average gain in the other municipalities was 1,035 votes. The measured value is 1,033 votes. Fixed.

Charts: 8 PNG files, all validated as readable images, in both `charts/` and `docs/charts/`:
01_rounds, 02_round1_candidates, 03_decomposition, 04_pt_share_region, 05_pt_history, 06_state_share, 07_swing_buckets, 08_turnout_region.

Results: 11 CSV files in `results/`, all generated by scripts/export_results.py from the built database.

Em-dash check: grep for the em-dash character across the text files in the project returned zero matches.

## Cuts and limits

- The database file is gitignored and must be rebuilt with the load script. That is intentional: the repo ships code and small CSVs, not a binary database.
- The 7 source CSVs are small, about 2.7 MB in total, mostly the municipality file, and are shipped in data/processed/ with provenance noted. No large raw file is shipped. The raw votacao ZIPs were deleted after processing in the Python project and would need re-downloading for a fully reproducible rebuild from raw TSE data.
- The `winner` column in hist_state is kept as-is for 2026, because the file must match its source, but no query in this project uses it for 2026.
- There is no municipality map in this project. The 34 unmatched municipalities are kept in the CSVs, and nothing is lost, because no map is drawn.
- No demographic overlay exists. No demographic claim appears anywhere.
- The extended-hours comparison was not built, because the TSE files contain no voting-hours field. No fraud conclusion is presented.
- The 1989 and 1994 elections are not in the regional series, which starts in 1998. The runoff-history note comes from the Python project's check, not from these tables alone.
- Charts are matplotlib only, plain styled, built from query result CSVs. No interactive dashboard was built for this project, because the brief asked for SQL mastery, not a dashboard.

## What still needs the user

Nothing except a publishing decision, if one is ever wanted. This build is explicitly local-only: no GitHub repo was created, nothing was pushed, and nothing was posted. If publishing is wanted later, it needs the user's explicit go-ahead. The folder is ready as-is, but the raw votacao ZIPs would need re-downloading first if a fully reproducible published repo is wanted.
