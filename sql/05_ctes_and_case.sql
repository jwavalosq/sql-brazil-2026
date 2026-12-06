-- ============================================================
-- Step 5: CTEs and CASE. WITH clauses, CASE WHEN buckets.
--
-- The question: how do I break a hard question into steps, and
-- sort rows into labeled buckets?
--
-- What you will learn:
--   WITH names a step, so a long query reads top to bottom.
--   Each named step can be used by the next step. CASE WHEN
--   sorts each row into a bucket by a rule you state. The
--   buckets are yours: change the thresholds and the counts
--   change, so always state the thresholds.
--
-- How to run this file: build the database first with
--   python3 scripts/load_database.py
-- then run this file against brazil.db with any SQLite tool.
-- ============================================================

-- Query 5.1: Each region against its own history, step by step.
-- The first CTE computes the PT share per region per year. The
-- second CTE averages those yearly shares from 1998 to 2022,
-- which is a simple mean of 7 elections, not a vote weighted
-- pool, so small and large elections count the same. The final
-- step compares 2026 with that mean. The Northeast is furthest
-- above its own mean, plus 4.86 points. The Southeast is plus
-- 0.51, the North minus 1.61, the Center-West minus 2.39, and
-- the South is furthest below, minus 5.60 points. Against 2022
-- alone, the Southeast rose most, plus 1.51 points, and the
-- South fell most, minus 0.73 points.
WITH yearly AS (
    SELECT year, region,
           100.0 * SUM(pt_votes) / SUM(valid) AS pt_share_pct
    FROM hist_state
    WHERE region != ''
      AND SG_UF != 'ZZ'
    GROUP BY year, region
),
history_mean AS (
    SELECT region,
           AVG(CASE WHEN year BETWEEN 1998 AND 2022 THEN pt_share_pct END) AS mean_1998_2022_pct,
           MAX(CASE WHEN year = 2022 THEN pt_share_pct END) AS share_2022_pct,
           MAX(CASE WHEN year = 2026 THEN pt_share_pct END) AS share_2026_pct
    FROM yearly
    GROUP BY region
)
SELECT region,
       ROUND(mean_1998_2022_pct, 2) AS mean_1998_2022_pct,
       ROUND(share_2022_pct, 2) AS share_2022_pct,
       ROUND(share_2026_pct, 2) AS share_2026_pct,
       ROUND(share_2026_pct - mean_1998_2022_pct, 2) AS vs_mean_pp,
       ROUND(share_2026_pct - share_2022_pct, 2) AS vs_2022_pp
FROM history_mean
ORDER BY vs_mean_pp DESC;

-- Query 5.2: Municipality swings, sorted into buckets.
-- The thresholds are stated in the query: Negative, 0 to 2.5,
-- 2.5 to 5, 5 to 7.5, 7.5 to 10, and 10 or more points. Almost
-- every municipality swung toward Lula: only 4 are negative.
-- The middle two buckets hold most of the country, 2,467 places
-- from 2.5 to 5 points and 2,414 from 5 to 7.5 points. Only 65
-- places swung 10 points or more. The median swing is 5.13
-- points, which sits in the 5 to 7.5 bucket.
SELECT
    CASE
        WHEN swing_pp < 0 THEN 'Negative'
        WHEN swing_pp < 2.5 THEN '0 to 2.5 points'
        WHEN swing_pp < 5 THEN '2.5 to 5 points'
        WHEN swing_pp < 7.5 THEN '5 to 7.5 points'
        WHEN swing_pp < 10 THEN '7.5 to 10 points'
        ELSE '10 points or more'
    END AS swing_bucket,
    COUNT(*) AS municipalities,
    ROUND(AVG(lula_gain), 0) AS avg_lula_gain
FROM mun_swing_2026
GROUP BY swing_bucket
ORDER BY MIN(swing_pp) ASC;

-- Query 5.3: The decomposition by region, with a plain label.
-- The CTE pulls the regional rows. The CASE labels each region
-- by whether Lula's gain covered the whole eliminated pool
-- there. In the Northeast his gain was 163.2 percent of the
-- pool, and in the Southeast 110.5 percent, so in both regions
-- at least some of his votes must have come from other sources:
-- 1,144,753 in the Northeast and 457,379 in the Southeast. In
-- the South, Center-West, and North his gain was below the pool,
-- 88.1, 78.0, and 75.0 percent, so the eliminated pool alone
-- could have covered it there, in arithmetic, though the real
-- flows are not measured.
WITH regional AS (
    SELECT scope, lula_gain, eliminated_pool_r1,
           lula_gain_over_elim_pool_pct,
           min_lula_gain_from_other_sources
    FROM decomposition_2026
    WHERE scope NOT IN ('Brazil (incl. abroad)', 'Abroad')
)
SELECT scope,
       lula_gain,
       eliminated_pool_r1,
       ROUND(lula_gain_over_elim_pool_pct, 1) AS lula_gain_pct_of_pool,
       min_lula_gain_from_other_sources,
       CASE
           WHEN lula_gain_over_elim_pool_pct > 100
           THEN 'Gain beats the whole eliminated pool'
           ELSE 'Gain inside the eliminated pool'
       END AS label
FROM regional
ORDER BY lula_gain_over_elim_pool_pct DESC;

-- Query 5.4: States sorted into winner buckets for round 2.
-- The thresholds are stated in the query: Lula 60 percent or
-- more, Lula 50 to 60 percent, and Flavio won, meaning Lula
-- below 50 percent. Of the 27 states, 9 are in the top bucket,
-- 4 in the middle bucket, and 14 went to Flavio. Lula won 13
-- states in total. That corrects the Python project BUILD_REPORT,
-- which said 17. The 17 figure does not check out against
-- state_2026.csv, and the history table winner column for 2026
-- is hardcoded, so neither source supports 17. The 13 states
-- are the count used everywhere in this project.
SELECT
    CASE
        WHEN lula_share_valid >= 0.6 THEN 'Lula 60 percent or more'
        WHEN lula_share_valid >= 0.5 THEN 'Lula 50 to 60 percent'
        ELSE 'Flavio won'
    END AS winner_bucket,
    COUNT(*) AS states,
    GROUP_CONCAT(SG_UF, ', ') AS states_in_bucket
FROM state_2026
WHERE NR_TURNO = 2
  AND SG_UF != 'ZZ'
GROUP BY winner_bucket
ORDER BY MIN(lula_share_valid) DESC;

-- Query 5.5: The turnout correlation, computed in SQL.
-- The CTE computes the pieces of the Pearson correlation between
-- the abstention drop in points and two outcomes: the Lula vote
-- gain, and the Lula share swing in points. The formula is the
-- standard one, built from counts and sums, because SQLite has
-- no CORR function. The results are 0.052 against the vote gain
-- and 0.083 against the share swing. Both are weak. Turnout rose
-- almost everywhere, but where it rose most does not strongly
-- predict where Lula gained most. The Python project first
-- described this as substantial and corrected it to weak, and
-- this query reproduces the corrected figures exactly.
WITH stats AS (
    SELECT COUNT(*) AS n,
           SUM(abst_drop_pp) AS sx,
           SUM(lula_gain) AS sy_gain,
           SUM(swing_pp) AS sy_swing,
           SUM(abst_drop_pp * abst_drop_pp) AS sxx,
           SUM(abst_drop_pp * lula_gain) AS sxy_gain,
           SUM(abst_drop_pp * swing_pp) AS sxy_swing,
           SUM(lula_gain * lula_gain) AS syy_gain,
           SUM(swing_pp * swing_pp) AS syy_swing
    FROM mun_swing_2026
)
SELECT n,
       ROUND((n * sxy_gain - sx * sy_gain)
         / SQRT((n * sxx - sx * sx) * (n * syy_gain - sy_gain * sy_gain)), 3)
         AS corr_abst_drop_vs_lula_gain,
       ROUND((n * sxy_swing - sx * sy_swing)
         / SQRT((n * sxx - sx * sx) * (n * syy_swing - sy_swing * sy_swing)), 3)
         AS corr_abst_drop_vs_swing
FROM stats;

-- Query 5.6: Concentration, top 100 municipalities against the rest.
-- The CTE ranks municipalities by Lula gain and flags the top 100.
-- The top 100 hold 45.3 percent of the domestic Lula gain and
-- 38.7 percent of the domestic electorate, so the gain is
-- modestly concentrated, not dramatically. The other 5,471
-- municipalities hold the remaining 54.7 percent of the gain
-- and 61.3 percent of the electorate. The average gain in the
-- top 100 is 46,821 votes, against 1,033 votes in the rest, but
-- that gap is mostly size: the top 100 are the big cities.
WITH ranked AS (
    SELECT lula_gain, QT_APTOS_2,
           ROW_NUMBER() OVER (ORDER BY lula_gain DESC) AS rn
    FROM mun_swing_2026
)
SELECT
    CASE WHEN rn <= 100 THEN 'Top 100 municipalities'
         ELSE 'Other 5,471 municipalities'
    END AS group_name,
    COUNT(*) AS municipalities,
    SUM(lula_gain) AS lula_gain,
    ROUND(100.0 * SUM(lula_gain) / (SELECT SUM(lula_gain) FROM mun_swing_2026), 1) AS share_of_gain_pct,
    ROUND(100.0 * SUM(QT_APTOS_2) / (SELECT SUM(QT_APTOS_2) FROM mun_swing_2026), 1) AS share_of_electorate_pct,
    ROUND(AVG(lula_gain), 0) AS avg_lula_gain
FROM ranked
GROUP BY group_name
ORDER BY share_of_gain_pct DESC;
