# Brazil 2026 in SQL

I started with a simple question. Flavio Bolsonaro led the first round of Brazil's 2026 presidential election, and Lula won the runoff three weeks later. Where did Lula's extra 10.4 million votes come from, and can I prove the arithmetic with SQL alone?

Flavio led round 1 by about 2.2 million votes, 47.03 percent against 45.16 percent. In round 2, Lula won with 51.79 percent, 64,256,232 votes, against Flavio's 48.21 percent, 59,826,041 votes, a margin of 4,430,191. I wanted to see where the extra votes came from, region by region, state by state, municipality by municipality, and to say plainly where the data is strong and where it is not.

Published at github.com/jwavalosq/sql-brazil-2026, story site https://jwavalosq.github.io/sql-brazil-2026/.

## About the dispute, up front

Flavio Bolsonaro refused to concede after the runoff, alleged fraud over a Supreme Court judge's last-minute order extending voting by two hours in certain regions, pledged to seek annulment, and then fled to Miami on October 28, 2026, after a passport-surrender order. The electoral court (TSE), foreign governments, and his own party (PL) accepted the result. **The TSE count is the source of truth in this project.** The contestation is labelled wherever results are shown, never hidden, and never treated, by itself, as proof of fraud or proof of cleanliness. The capstone tests only what aggregate data can actually test, and says plainly what it cannot test.

## The question I started with

I wanted to learn SQL on a real election, not on toy data. So I asked: if I put the 2026 results, the municipality swings, the vote decomposition, and the state history from 1998 to 2026 into one small database, what would SQL let me see that a headline would not?

Brazil elects its president in two rounds: if nobody passes 50 percent of valid votes in round 1, the top two go to a runoff. Valid votes are votes for a candidate, not blank or null votes. A share of valid votes is a candidate's votes divided by all valid votes. The PT share is the Workers' Party candidate's share of valid votes in the decisive round.

## Why it matters

A comeback like this invites two opposite over-claims: that the data proves the election was clean, and that the data proves it was fraud. Both go beyond what municipality totals can say. Vote totals alone cannot prove an election was clean, and they cannot prove fraud either. What SQL can do is check the arithmetic: did the pools of available votes cover the gains, did the gain happen almost everywhere or in a few places, and did it track turnout? That is what this project does, one query at a time.

This project helps anyone who wants to learn SQL on real, small, clean tables, and anyone who wants a clear, sourced answer to how Lula won the runoff, and what the numbers can and cannot say about the dispute.

## What I did, step by step

First, I took the 7 verified processed CSVs from my local Brazil 2026 Python project, built Nov 2, 2026 from TSE open data. I counted every file myself instead of trusting the brief alone. Almost every headline number checked out. One did not, and I corrected it: see the correction note below.

Next, I built a loader, `scripts/load_database.py`, that loads the 7 CSVs into a SQLite database with 7 tables and 17,389 rows in total. No values change.

Then I wrote six SQL files, one step at a time, in `sql/`. Each file is self contained and heavily commented, with the question in plain words, what you will learn, and how each query works line by line:

1. `sql/01_foundations.sql`: SELECT, WHERE, ORDER BY, LIMIT, DISTINCT, LIKE. Look at rows.
2. `sql/02_aggregations.sql`: COUNT, SUM, AVG, MIN, MAX, GROUP BY, HAVING. Count and group.
3. `sql/03_joins.sql`: INNER JOIN, LEFT JOIN, self-join. Combine tables and check they agree.
4. `sql/04_window_functions.sql`: ROW_NUMBER, RANK, running totals, LAG. Rank and compare without collapsing rows.
5. `sql/05_ctes_and_case.sql`: WITH clauses, CASE WHEN buckets, regional history, and the turnout correlation. Break hard questions into steps.
6. `sql/06_capstone.sql`: five recruiter style interview questions, each answered in one well commented query.

I ran all 47 SQL statements against the database. Zero errors. I exported the key results to 11 CSVs in `results/`, and I built 8 charts from those results, in `charts/` and in `docs/charts/`. The story site is `docs/index.html`, with one chapter per ladder step.

## A correction I made: Lula won 13 states, not 17

The Python project BUILD_REPORT said Lula won 17 of 27 states. That does not check out. Counting states where Lula's round 2 share beats 50 percent of valid votes in `state_2026.csv` gives 13 states, plus the abroad unit ZZ, which is not a state. I also found why the error could hide: the `winner` column in `hist_state.csv` is wrong for 2026. The Python build script hardcoded the winner to Lula and the winner votes to the PT votes for every 2026 row, so it names Lula the winner even in states he lost, all 28 rows. This project never uses that column for 2026. Every state winner count here is recomputed from the vote shares. The 13 state count is used everywhere in this project, and the correction is recorded in BUILD_REPORT.md and PROVENANCE.md.

## What I found

Every number below comes from the queries in this repo, checked against an independent Python check. Nothing here is guessed.

- Round 1: Flavio 56,104,503 (47.03 percent), Lula 53,879,538 (45.16 percent). Flavio led by 2,224,965 votes, 1.87 points.
- Round 2: Lula 64,256,232 (51.79 percent), Flavio 59,826,041 (48.21 percent). Lula won by 4,430,191 votes, 3.58 points. The margin swung 5.45 points between rounds.
- Electorate 158,745,502. Turnout 78.92 percent in round 1, 80.78 percent in round 2. Abstention 19.22 percent in round 2.
- Eliminated candidates in round 1 held 9,316,747 votes: Cury 3,448,569, Renan Santos 2,675,887, Caiado 2,605,148, Zema 326,488, plus 260,655 for six minor candidates.
- Decomposition: Lula gained 10,376,694 votes between rounds, Flavio gained 3,721,538. Together, 14,098,232, which equals the eliminated pool of 9,316,747 plus the valid vote increase of 4,781,485, exactly. But Lula alone gained 111.4 percent of the whole eliminated pool, so at least 1,059,947 of his votes must have come from new voters, round 1 blank or null voters choosing a candidate, or Flavio switchers. The valid increase splits into a turnout increase of 2,960,239, a blank and null drop of 1,816,000, and a 5,246 vote reconciliation residual.
- Breadth: Lula gained votes in 5,491 of 5,571 domestic municipalities, 98.6 percent. The median municipality swing is plus 5.13 points, the average plus 5.30 points. His share rose in 5,567 municipalities, 99.9 percent, but that figure is partly mechanical, because eliminated votes leave the round 2 denominator, so the vote gain figure is the stronger signal.
- Regions in 2026: Northeast 69.37 percent, North 50.01 percent, Southeast 47.24 percent, Center-West 39.99 percent, South 37.42 percent. Against each region's own 1998 to 2022 mean, the Northeast is plus 4.86 points, the Southeast plus 0.51, the North minus 1.61, the Center-West minus 2.39, and the South minus 5.60. Against 2022 alone, the Southeast rose most, plus 1.51 points.
- States: Lula won 13 of 27 states. The strongest is Piaui at 75.88 percent, the weakest is Roraima at 27.54 percent. Only 2 states flipped their winner against 2022: Amapa to the PT, 48.6 to 52.9 percent, and Tocantins away from the PT, 51.4 to 48.6 percent. The largest single state move was the Federal District, plus 4.54 points, still a PT loss at 45.72 percent.
- History: PT decisive round share was 31.71 percent in 1998, 61.27 in 2002, 60.83 in 2006, 56.05 in 2010, 51.64 in 2014, 44.87 in 2018, 50.90 in 2022, and 51.79 in 2026. The 2026 result is near the middle of that range, not an outlier.
- Turnout: 2026 round 2 turnout of 80.78 percent is high but within the historical range. The highest in the series is 2006 at 81.01 percent.
- Fraud claim tests: the gain was broad, the pools cover the gains exactly, and the gain was not dramatically concentrated: the top 100 municipalities hold 45.3 percent of the domestic Lula gain against 38.7 percent of the domestic electorate. Gains tracked turnout rises only weakly: the correlation between the abstention drop and the Lula vote gain is 0.052, and against the share swing it is 0.083. Say weak, not substantial.

## What it means

The comeback adds up, happened almost everywhere rather than in a few places, and looks like what happens when millions of voters have to choose again and millions more show up. The Southeast supplied the most new Lula votes, 4,800,333, and the Northeast supplied the most relative to its eliminated pool, 163.2 percent. Every one of the 27 states swung toward Lula between rounds, from plus 4.50 points in Rondonia to plus 9.28 points in Goias.

But the same numbers set the limit. Aggregate totals can prove what was arithmetically possible and impossible, and they can give bounds. They cannot track individual voters, and they do not claim to know how any particular person voted. Any exact split of Lula's gain into votes from a particular eliminated candidate's voters would be a guess, not a measurement, and you will not find one here. And the specific claim about the two-hour extension cannot even be tested from these files, because they contain no voting-hours field.

## How to run it yourself

### In Colab first

Open a new Google Colab notebook, clone or upload this project folder, install the requirements, and run the loader to rebuild the database. Then run each SQL file in order with Python sqlite3, or open the database and run the queries step by step. The loader rebuilds the database from the 7 CSVs, so you do not need a database file to start.

### On your laptop second

You need only Python and SQLite. The loader needs pandas to read the CSVs. Charts need matplotlib.

```bash
pip install -r requirements.txt
python3 scripts/load_database.py
sqlite3 brazil.db < sql/01_foundations.sql
```

Repeat the last command for files 02 through 06, in order.

The database file is gitignored on purpose. You rebuild it any time with the load script, which loads the 7 processed CSVs in data/processed/. Those CSVs are copies of the verified files from the local Brazil 2026 Python project. Query outputs live in `results/`. Charts live in `charts/` and in `docs/charts/`. The story site is `docs/index.html`, with one chapter per ladder step.

## The data model

- `national_2026`: one row per round, 2 rows. National totals, shares, turnout, blank and null votes.
- `candidate_2026`: one row per candidate per round, 14 rows. 12 candidates in round 1, 2 in round 2.
- `state_2026`: one row per unit per round, 56 rows. 27 states plus ZZ, voters abroad, times 2 rounds.
- `mun_2026`: one row per municipality per round, 11,514 rows. 5,757 municipalities times 2 rounds: 5,571 domestic plus 186 abroad locations.
- `mun_swing_2026`: one row per domestic municipality, 5,571 rows. Round 1 and round 2 votes, Lula gain, Lula share in each round, swing in points, abstention drop in points.
- `decomposition_2026`: one row per scope, 7 rows. Brazil as a whole, abroad, and the 5 regions.
- `hist_state`: one row per state per election year, 225 rows, 1998 to 2026, decisive round only.

Total across all 7 tables: 17,389 rows. This is a small, clean dataset, which is the point: the SQL is the work here, not wrestling with a huge file.

## The honest limits, read this before you quote a total

The dispute is labeled, never hidden, and the TSE count is the source of truth. Totals prove neither cleanliness nor fraud. The extended-hours cut is untestable: the TSE files contain no voting-hours field, and no municipality-level extension list was found. Do not present any fraud conclusion from this project.

The `winner` column in `hist_state` is wrong for 2026, hardcoded to Lula for every row. Do not use it. State winners here are recomputed from vote shares, giving 13 states, not 17.

1998 is structurally different: its TSE ZIP has no `*_BR.csv` file, so president rows came from `*_BRASIL.csv`, and its nominal votes column is all zeros, so the valid column was used instead. The 1998 PT share of 31.71 percent still validates against the published result.

TSE municipality codes are not IBGE codes. The Python project matched municipalities to shapes by state and name: 5,537 of 5,571 matched, 34 unmatched are kept in the CSVs and excluded from maps only. This SQL project has no municipality maps, so nothing is lost.

National history shares in this project sum all `hist_state` rows, including ZZ abroad and the 2010 VT in-transit row, because those votes count in national totals. Excluding them moves 2014 from 51.64 to 51.68 percent and 2018 from 44.87 to 44.90 percent. Regional analysis filters them out.

No demographic overlays exist in these files. The 2022 Census overlay was cut in the Python project because the IBGE APIs were unreachable. No demographic claim appears anywhere here.

The 1989 and 1994 elections are not in the regional series, because the TSE municipality and zone series used starts in 1998. The national runoff-history note, that no round 1 runner-up had won a runoff since 1989 before 2026, comes from the Python project's runoff-history check, not from these tables alone.

The decomposition estimates flows from aggregate data: totals per municipality, not individual voters. It can prove what was arithmetically possible and impossible, and it can give bounds. It cannot track individual voters.

No language model was trained or used here. This project is SQL only, by design: the point is to master SQL.

## Files

- `scripts/load_database.py`: loads the 7 CSVs in data/processed/ and builds brazil.db.
- `scripts/export_results.py`: runs the key queries and writes `results/` CSVs.
- `scripts/make_charts.py`: builds the 8 charts from `results/` CSVs.
- `sql/`: the six ladder files, in order.
- `results/`: 11 CSV outputs of the key queries.
- `charts/` and `docs/charts/`: 8 charts.
- `docs/index.html`: the story site, one chapter per ladder step.
- `data/processed/`: the 7 source CSVs, copied from the verified Brazil 2026 Python project.
- `BUILD_REPORT.md`, `PROVENANCE.md`: sources, build steps, verification log.

Published at github.com/jwavalosq/sql-brazil-2026, story site https://jwavalosq.github.io/sql-brazil-2026/.
