-- ============================================================
-- Step 2: Aggregations. COUNT, SUM, AVG, MIN, MAX, GROUP BY, HAVING.
--
-- The question: how big was the comeback, who is biggest, and
-- which groups dominate?
--
-- What you will learn:
--   COUNT counts rows. SUM, AVG, MIN, and MAX summarize numbers.
--   GROUP BY splits rows into groups, one result row per group.
--   HAVING filters groups, the way WHERE filters single rows.
--   A share is a part divided by a whole, times 100. Use 100.0
--   in the division, not 100, because SQLite truncates when
--   both sides of a division are integers.
--
-- How to run this file: build the database first with
--   python3 scripts/load_database.py
-- then run this file against brazil.db with any SQLite tool.
-- ============================================================

-- Query 2.1: The national totals, summarized.
-- Round 1 valid votes were 119,300,788. Round 2 valid votes
-- were 124,082,273, an increase of 4,781,485. Blank and null
-- votes fell from 5,969,801 in round 1 to 4,153,801 in round 2,
-- a drop of 1,816,000. Turnout rose by 2,960,239 voters,
-- from 125,275,835 to 128,236,074. The electorate is the same
-- in both rounds, 158,745,502.
SELECT NR_TURNO,
       lula, flavio, other_valid, valid,
       QT_APTOS AS electorate,
       QT_COMPARECIMENTO AS turnout_votes,
       QT_VOTOS_BRANCOS + QT_VOTOS_NULOS AS blank_null,
       ROUND(turnout_rate * 100, 2) AS turnout_pct,
       ROUND(lula_share_valid * 100, 2) AS lula_share_pct
FROM national_2026
ORDER BY NR_TURNO ASC;

-- Query 2.2: Round 1 candidates, summarized.
-- COUNT(*) counts the 12 round 1 candidates. SUM adds their
-- votes: 119,300,788, which matches the round 1 valid total
-- in query 2.1. MAX is Flavio with 56,104,503. MIN is Rui
-- Costa Pimenta with 15,024. AVG is 9,941,732, which is not
-- a useful number on its own, because the top 2 candidates
-- hold most of the votes.
SELECT COUNT(*) AS candidates,
       SUM(QT_VOTOS_NOMINAIS) AS total_votes,
       MAX(QT_VOTOS_NOMINAIS) AS most_votes,
       MIN(QT_VOTOS_NOMINAIS) AS fewest_votes,
       ROUND(AVG(QT_VOTOS_NOMINAIS), 0) AS avg_votes
FROM candidate_2026
WHERE NR_TURNO = 1;

-- Query 2.3: The eliminated pool, the votes that had to move.
-- The eliminated pool is every round 1 vote for a candidate
-- other than Lula or Flavio. There are 10 such candidates and
-- their votes sum to 9,316,747. The biggest is Cury with
-- 3,448,569 and the smallest is Rui Costa Pimenta with 15,024.
-- This pool is the first source of the round 2 gains, and
-- query 2.10 shows it was not enough on its own.
SELECT COUNT(*) AS eliminated_candidates,
       SUM(QT_VOTOS_NOMINAIS) AS eliminated_pool,
       MAX(QT_VOTOS_NOMINAIS) AS biggest_eliminated,
       MIN(QT_VOTOS_NOMINAIS) AS smallest_eliminated
FROM candidate_2026
WHERE NR_TURNO = 1
  AND NM_CANDIDATO NOT LIKE '%LULA%'
  AND NM_CANDIDATO NOT LIKE '%BOLSONARO%';

-- Query 2.4: Round 2 votes by region.
-- GROUP BY region splits the 28 units into 6 groups. The
-- Northeast gives Lula his best share, 69.37 percent, and his
-- biggest vote total, 24,450,432. The North is almost tied,
-- Lula 5,024,626 against Flavio 5,023,547, a gap of only 1,079
-- votes. The South is his weakest region, 37.42 percent.
-- Abroad is a separate group: Lula 200,154, Flavio 171,497.
SELECT region,
       SUM(lula) AS lula_votes,
       SUM(flavio) AS flavio_votes,
       SUM(valid) AS valid_votes,
       ROUND(100.0 * SUM(lula) / SUM(valid), 2) AS lula_share_pct
FROM state_2026
WHERE NR_TURNO = 2
GROUP BY region
ORDER BY lula_share_pct DESC;

-- Query 2.5: Round 1 votes by region, for comparison.
-- Same grouping, one round earlier. Every region moved toward
-- Lula between rounds. The Southeast moved most, from 39.68
-- percent to 47.24 percent, a rise of 7.56 points. The
-- Center-West moved from 32.62 to 39.99 percent. The Northeast
-- moved from 63.77 to 69.37 percent. The North crossed 50
-- percent, from 44.65 to 50.01 percent.
SELECT region,
       SUM(lula) AS lula_votes,
       SUM(flavio) AS flavio_votes,
       SUM(valid) AS valid_votes,
       ROUND(100.0 * SUM(lula) / SUM(valid), 2) AS lula_share_pct
FROM state_2026
WHERE NR_TURNO = 1
GROUP BY region
ORDER BY lula_share_pct DESC;

-- Query 2.6: The PT share in the decisive round, every year.
-- GROUP BY year collapses the 225 hist_state rows into 8 years.
-- The PT share was 31.71 percent in 1998, 61.27 in 2002, 60.83
-- in 2006, 56.05 in 2010, 51.64 in 2014, 44.87 in 2018, 50.90
-- in 2022, and 51.79 in 2026. The 2026 figure is the national
-- round 2 share from query 2.1, and the two agree exactly.
-- These sums include the ZZ abroad rows and the 2010 VT
-- in-transit row, because those votes count in national totals.
SELECT year,
       SUM(pt_votes) AS pt_votes,
       SUM(valid) AS valid_votes,
       ROUND(100.0 * SUM(pt_votes) / SUM(valid), 2) AS pt_share_pct
FROM hist_state
GROUP BY year
ORDER BY year ASC;

-- Query 2.7: PT share by region in 2026.
-- Same grouping as query 2.4, but from the history table, so
-- the two tables can be checked against each other. The
-- figures agree exactly: Northeast 69.37, North 50.01,
-- Southeast 47.24, Center-West 39.99, South 37.42. The filter
-- drops ZZ and the empty region row, so only the 27 states
-- are grouped.
SELECT region,
       SUM(pt_votes) AS pt_votes,
       SUM(valid) AS valid_votes,
       ROUND(100.0 * SUM(pt_votes) / SUM(valid), 2) AS pt_share_pct
FROM hist_state
WHERE year = 2026
  AND region != ''
  AND SG_UF != 'ZZ'
GROUP BY region
ORDER BY pt_share_pct DESC;

-- Query 2.8: Municipality swings, summarized.
-- The swing table has 5,571 domestic municipalities. Lula
-- gained votes in 5,491 of them, 98.6 percent. His share rose
-- in 5,567, 99.9 percent, but that figure is partly mechanical,
-- because eliminated votes leave the round 2 denominator, so
-- the vote gain figure is the stronger signal. The average
-- swing is 5.30 points and the median is 5.13 points. The
-- smallest swing is minus 6.05 points and the largest is
-- plus 22.10 points.
SELECT COUNT(*) AS municipalities,
       SUM(lula_gain > 0) AS gained_votes,
       SUM(swing_pp > 0) AS gained_share,
       ROUND(AVG(swing_pp), 2) AS avg_swing_pp,
       ROUND(MIN(swing_pp), 2) AS min_swing_pp,
       ROUND(MAX(swing_pp), 2) AS max_swing_pp,
       SUM(lula_gain) AS total_lula_gain
FROM mun_swing_2026;

-- Query 2.9: Municipality votes by round, a totals check.
-- Summing the municipality table must reproduce the national
-- totals in query 2.1. It does, exactly: round 1 Lula
-- 53,879,538 and Flavio 56,104,503, round 2 Lula 64,256,232
-- and Flavio 59,826,041. There are 5,757 municipalities in
-- each round, 5,571 domestic plus 186 abroad locations.
SELECT NR_TURNO,
       COUNT(*) AS places,
       SUM(lula) AS lula_votes,
       SUM(flavio) AS flavio_votes,
       SUM(valid) AS valid_votes
FROM mun_2026
GROUP BY NR_TURNO
ORDER BY NR_TURNO ASC;

-- Query 2.10: The decomposition identity, in arithmetic.
-- Lula gained 10,376,694 votes and Flavio gained 3,721,538,
-- a combined gain of 14,098,232. The eliminated pool was
-- 9,316,747 and valid votes rose by 4,781,485. Those two add
-- to 14,098,232, exactly. The comeback is fully covered, in
-- aggregate, by those pools. But Lula alone gained 111.4
-- percent of the whole eliminated pool, so at least 1,059,947
-- of his votes must have come from new voters, round 1 blank
-- or null voters choosing a candidate, or Flavio switchers.
SELECT scope,
       lula_gain, flavio_gain, combined_gain,
       eliminated_pool_r1, valid_increase,
       lula_gain + flavio_gain AS gains_added,
       eliminated_pool_r1 + valid_increase AS pools_added,
       ROUND(lula_gain_over_elim_pool_pct, 1) AS lula_gain_pct_of_pool,
       min_lula_gain_from_other_sources
FROM decomposition_2026
WHERE scope = 'Brazil (incl. abroad)';

-- Query 2.11: Turnout by state in round 2, summarized.
-- Turnout is QT_COMPARECIMENTO divided by QT_APTOS. The
-- national round 2 turnout is 80.78 percent. Across the 27
-- states it ranges from 73.92 percent in Acre to 86.11
-- percent in Ceara. Abroad is far lower, 41.61 percent, and
-- is excluded here by the SG_UF filter, because it would
-- drag the average down for no good reason.
SELECT COUNT(*) AS states,
       ROUND(100.0 * AVG(turnout_rate), 2) AS avg_turnout_pct,
       ROUND(100.0 * MIN(turnout_rate), 2) AS min_turnout_pct,
       ROUND(100.0 * MAX(turnout_rate), 2) AS max_turnout_pct
FROM state_2026
WHERE NR_TURNO = 2
  AND SG_UF != 'ZZ';

-- Query 2.12: Regions where Lula won round 2, with HAVING.
-- HAVING filters groups after GROUP BY, the way WHERE filters
-- single rows. Only 2 of the 5 domestic regions clear 50
-- percent for Lula in round 2: the Northeast at 69.37 percent
-- and the North at 50.01 percent. The Southeast, at 47.24
-- percent, is close but below. Abroad also clears 50 percent,
-- at 53.86 percent, but it is not a domestic region.
SELECT region,
       ROUND(100.0 * SUM(lula) / SUM(valid), 2) AS lula_share_pct
FROM state_2026
WHERE NR_TURNO = 2
GROUP BY region
HAVING 100.0 * SUM(lula) / SUM(valid) > 50
ORDER BY lula_share_pct DESC;
