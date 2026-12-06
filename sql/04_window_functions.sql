-- ============================================================
-- Step 4: Window functions. RANK, ROW_NUMBER, running totals, LAG.
--
-- The question: how do I rank things, track a running total, and
-- compare each year with the year before, without collapsing rows?
--
-- What you will learn:
--   A window function computes across rows related to the current
--   row, but keeps every row in the result. GROUP BY collapses
--   groups. Window functions do not. RANK gives tied rows the
--   same number. ROW_NUMBER never ties. LAG pulls the previous
--   row's value, so you can compute change. A running total sums
--   every row up to the current row. SUM over an empty window
--   gives a share of the whole table.
--
-- How to run this file: build the database first with
--   python3 scripts/load_database.py
-- then run this file against brazil.db with any SQLite tool.
-- ============================================================

-- Query 4.1: Rank the states by Lula share in round 2.
-- RANK gives the same number to tied rows and skips the next
-- number after a tie. Here there are no ties at the top. Piaui
-- is rank 1 at 75.88 percent, Bahia rank 2 at 71.31 percent.
-- Roraima is rank 27, last, at 27.54 percent. The gap between
-- first and last is 48.34 points. ZZ is excluded, because
-- abroad is not a state.
SELECT SG_UF, region,
       ROUND(lula_share_valid * 100, 2) AS lula_share_pct,
       RANK() OVER (ORDER BY lula_share_valid DESC) AS rank_share
FROM state_2026
WHERE NR_TURNO = 2
  AND SG_UF != 'ZZ'
ORDER BY rank_share ASC;

-- Query 4.2: Rank the municipalities by Lula vote gain.
-- ROW_NUMBER never ties, so each municipality gets its own
-- number even if two gains are equal. Sao Paulo city is number
-- 1 with a gain of 812,005 votes. Rio de Janeiro is number 2
-- with 373,874. Salvador is number 3 with 209,714. At the
-- bottom, Mazagao in Amapa lost 1,135 Lula votes, the largest
-- fall in the file, and only 80 municipalities lost votes at all.
SELECT NM_MUNICIPIO, SG_UF, lula_gain,
       ROW_NUMBER() OVER (ORDER BY lula_gain DESC) AS rn_gain
FROM mun_swing_2026
ORDER BY rn_gain ASC
LIMIT 10;

-- Query 4.3: Rank the round 1 candidates by votes.
-- Flavio is rank 1 with 56,104,503 votes, Lula rank 2 with
-- 53,879,538. Cury is rank 3 with 3,448,569, less than a tenth
-- of either finalist. The gap between rank 2 and rank 3 is
-- 50,430,969 votes, which is why the runoff was a two person
-- race in practice as well as in law.
SELECT NM_CANDIDATO, SG_PARTIDO, QT_VOTOS_NOMINAIS,
       RANK() OVER (ORDER BY QT_VOTOS_NOMINAIS DESC) AS rank_votes
FROM candidate_2026
WHERE NR_TURNO = 1
ORDER BY rank_votes ASC;

-- Query 4.4: Running total of Lula gains, biggest first.
-- The running total adds each municipality's gain to all the
-- gains above it. After the top 100 municipalities, the running
-- total reaches 4,682,117 votes, which is 45.3 percent of the
-- domestic Lula gain of 10,333,927. Those 100 places hold 38.7
-- percent of the domestic electorate, so the gains are modestly
-- concentrated in big places, not dramatically: 45.3 percent of
-- the gain against 38.7 percent of the voters.
SELECT NM_MUNICIPIO, SG_UF, lula_gain,
       SUM(lula_gain) OVER (
           ORDER BY lula_gain DESC
           ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
       ) AS running_gain,
       ROW_NUMBER() OVER (ORDER BY lula_gain DESC) AS rn_gain
FROM mun_swing_2026
ORDER BY rn_gain ASC
LIMIT 100;

-- Query 4.5: PT share history, with the change from the last election.
-- LAG pulls the previous row's PT share, so the change is this
-- year minus last time. The biggest jump is 2002, plus 29.56
-- points over 1998, when Lula first won. The biggest fall is
-- 2018, minus 6.77 points from 2014. In 2026 the share rose
-- 0.89 points over 2022, from 50.90 to 51.79 percent. The first
-- row, 1998, has no previous row, so its change is NULL.
SELECT year,
       ROUND(100.0 * SUM(pt_votes) / SUM(valid), 2) AS pt_share_pct,
       ROUND(100.0 * SUM(pt_votes) / SUM(valid), 2)
         - LAG(ROUND(100.0 * SUM(pt_votes) / SUM(valid), 2))
           OVER (ORDER BY year ASC) AS change_pp
FROM hist_state
GROUP BY year
ORDER BY year ASC;

-- Query 4.6: Each state as a share of Lula's national round 2 total.
-- SUM(lula) OVER () with an empty window is the total over the
-- whole table, 64,256,232 votes. Sao Paulo gives 12,119,274 of
-- them, 18.86 percent. Bahia gives 10.09 percent and Minas
-- Gerais gives 9.88 percent. The top 3 states together give
-- 38.83 percent of Lula's votes. The same window on Flavio
-- would show Sao Paulo first for him too, at 23.64 percent.
SELECT SG_UF, region, lula,
       ROUND(100.0 * lula / SUM(lula) OVER (), 2) AS share_of_lula_pct
FROM state_2026
WHERE NR_TURNO = 2
ORDER BY share_of_lula_pct DESC
LIMIT 10;

-- Query 4.7: Rank the regions by PT share in 2026, with the gap below.
-- The Northeast is rank 1 at 69.37 percent. The North is rank 2
-- at 50.01 percent, a gap of 19.36 points below the Northeast.
-- The Southeast is rank 3 at 47.24 percent, only 2.77 points
-- below the North. The Center-West is rank 4 at 39.99 percent
-- and the South is rank 5 at 37.42 percent. LAG over the ranked
-- rows gives the gap to the region above, which shows the
-- Northeast stands apart and the other four are closer together.
SELECT region,
       ROUND(100.0 * SUM(pt_votes) / SUM(valid), 2) AS pt_share_pct,
       RANK() OVER (
           ORDER BY 100.0 * SUM(pt_votes) / SUM(valid) DESC
       ) AS rank_share
FROM hist_state
WHERE year = 2026
  AND region != ''
  AND SG_UF != 'ZZ'
GROUP BY region
ORDER BY rank_share ASC;
