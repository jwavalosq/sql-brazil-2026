-- ============================================================
-- Step 6: Capstone. Five recruiter style interview questions.
--
-- Each question is answered in one well commented query.
-- Try each question yourself first, then read the answer.
-- Every number below comes from the tables in this project.
-- Sources are named in PROVENANCE.md. No figure is invented.
-- One correction is carried through this whole file: Lula won
-- 13 of the 27 states in round 2, not 17. The 17 figure in the
-- Python project BUILD_REPORT does not check out against
-- state_2026.csv, and the hist_state winner column for 2026 is
-- hardcoded to Lula. The 13 state count is recomputed here.
-- ============================================================

-- Capstone 1: Where did Lula's extra 10.4 million votes come from?
-- Answer: Lula gained 10,376,694 votes between rounds and Flavio
-- gained 3,721,538, a combined gain of 14,098,232. The eliminated
-- candidates held 9,316,747 round 1 votes, and valid votes rose
-- by 4,781,485, from higher turnout and fewer blank and null
-- votes. Those two pools add to 14,098,232, exactly, so the
-- comeback is fully covered in aggregate. But Lula alone gained
-- 111.4 percent of the whole eliminated pool, so at least
-- 1,059,947 of his votes must have come from new voters, round 1
-- blank or null voters choosing a candidate, or Flavio switchers.
-- Aggregate data cannot split that remainder, and this project
-- does not pretend to. The valid increase itself splits into a
-- turnout increase of 2,960,239, a blank and null drop of
-- 1,816,000, and a 5,246 vote reconciliation residual, 0.04
-- percent of the combined gain.
SELECT scope,
       lula_gain, flavio_gain, combined_gain,
       eliminated_pool_r1, valid_increase,
       turnout_increase, blank_null_drop,
       valid_increase - turnout_increase - blank_null_drop AS residual,
       ROUND(lula_gain_over_elim_pool_pct, 1) AS lula_gain_pct_of_pool,
       min_lula_gain_from_other_sources
FROM decomposition_2026
WHERE scope = 'Brazil (incl. abroad)';

-- Capstone 2: Which states and regions decided the runoff?
-- Answer: Lula won 13 of the 27 states, Flavio won 14. Lula's
-- strongest region is the Northeast at 69.37 percent, then the
-- North at 50.01 percent. The Southeast, the biggest region by
-- votes, went to Flavio at 47.24 percent for Lula, but Lula
-- gained 4,800,333 votes there, more than anywhere else, and
-- flipped Minas Gerais, the bellwether state, from 43.33 percent
-- in round 1 to 50.43 percent in round 2. Only 2 states flipped
-- their winner against 2022: Amapa to the PT and Tocantins away
-- from the PT. The largest single state move against 2022 was
-- the Federal District, plus 4.54 points, still a PT loss at
-- 45.72 percent. This query lists every state with its 2022
-- share, its 2026 share, and the change, so the flips and the
-- biggest moves are visible at once.
SELECT a.SG_UF, a.region,
       ROUND(a.pt_share_valid * 100, 2) AS pt_share_2022_pct,
       ROUND(b.pt_share_valid * 100, 2) AS pt_share_2026_pct,
       ROUND((b.pt_share_valid - a.pt_share_valid) * 100, 2) AS change_pp,
       CASE WHEN b.pt_share_valid > 0.5 THEN 'Lula won'
            ELSE 'Flavio won' END AS winner_2026
FROM hist_state AS a
JOIN hist_state AS b
  ON a.SG_UF = b.SG_UF
WHERE a.year = 2022
  AND b.year = 2026
  AND a.SG_UF NOT IN ('ZZ', 'VT')
ORDER BY change_pp DESC;

-- Capstone 3: Was the gain broad across the country, or concentrated?
-- Answer: broad. Lula gained votes in 5,491 of 5,571 domestic
-- municipalities, 98.6 percent, and his share rose in 5,567,
-- 99.9 percent, though the share figure is partly mechanical.
-- The median municipality swing is plus 5.13 points and the
-- average is plus 5.30 points. Only 80 municipalities lost Lula
-- votes, and the biggest fall is 1,135 votes in Mazagao, Amapa.
-- The top 100 municipalities by gain hold 45.3 percent of the
-- domestic Lula gain against 38.7 percent of the domestic
-- electorate, so the gain leans toward big cities, but only
-- modestly: most of the gain sits in the other 5,471 places.
-- This query returns the breadth figures in one row, with the
-- top 100 concentration beside them.
SELECT
    (SELECT COUNT(*) FROM mun_swing_2026) AS municipalities,
    (SELECT SUM(lula_gain > 0) FROM mun_swing_2026) AS gained_votes,
    ROUND(100.0 * (SELECT SUM(lula_gain > 0) FROM mun_swing_2026)
        / (SELECT COUNT(*) FROM mun_swing_2026), 1) AS gained_votes_pct,
    (SELECT SUM(swing_pp > 0) FROM mun_swing_2026) AS gained_share,
    ROUND(AVG(swing_pp), 2) AS avg_swing_pp,
    (SELECT swing_pp FROM mun_swing_2026 ORDER BY swing_pp ASC LIMIT 1 OFFSET 2785) AS median_swing_pp,
    (SELECT SUM(lula_gain) FROM (SELECT lula_gain FROM mun_swing_2026 ORDER BY lula_gain DESC LIMIT 100)) AS top100_gain,
    ROUND(100.0 * (SELECT SUM(lula_gain) FROM (SELECT lula_gain FROM mun_swing_2026 ORDER BY lula_gain DESC LIMIT 100))
        / SUM(lula_gain), 1) AS top100_share_of_gain_pct
FROM mun_swing_2026;

-- Capstone 4: What does history say about a comeback like this?
-- Answer: the PT decisive round share was 31.71 percent in 1998,
-- 61.27 in 2002, 60.83 in 2006, 56.05 in 2010, 51.64 in 2014,
-- 44.87 in 2018, 50.90 in 2022, and 51.79 in 2026. The 2026
-- result is near the middle of that range, not an outlier. What
-- is unusual is the direction between rounds: Flavio led round 1
-- by 2,224,965 votes, 47.03 percent against 45.16, a lead of
-- 1.87 points, and Lula won round 2 by 4,430,191 votes, 51.79
-- against 48.21, a margin of 3.58 points. That is a swing of
-- 5.45 points in the margin between rounds. The Python project
-- checked the runoff history back to 1989 and found no earlier
-- case of a round 1 runner-up winning the runoff. This query
-- shows the PT share series with the change from the last
-- election, so the 2026 rise of 0.89 points over 2022 can be
-- read against the jumps and falls before it.
SELECT year,
       ROUND(100.0 * SUM(pt_votes) / SUM(valid), 2) AS pt_share_pct,
       ROUND(100.0 * SUM(pt_votes) / SUM(valid), 2)
         - LAG(ROUND(100.0 * SUM(pt_votes) / SUM(valid), 2))
           OVER (ORDER BY year ASC) AS change_pp
FROM hist_state
GROUP BY year
ORDER BY year ASC;

-- Capstone 5: What can the data say about the fraud claim, and what can it not say?
-- Answer: four tests the data can do, and one it cannot. One, the
-- gain was broad: Lula gained votes in 98.6 percent of
-- municipalities and in all 5 regions. Two, the gain was
-- arithmetically possible: the combined gain of 14,098,232
-- equals the eliminated pool of 9,316,747 plus the valid increase
-- of 4,781,485, exactly. Three, the gain was not dramatically
-- concentrated: the top 100 municipalities hold 45.3 percent of
-- the gain against 38.7 percent of the electorate. Four, gains
-- tracked turnout rises only weakly: the correlation between the
-- abstention drop and the Lula vote gain is 0.052, and against
-- the share swing it is 0.083. What the data cannot do is test
-- the specific claim, that a 2-hour voting extension changed the
-- result: the TSE files contain no voting-hours field and no
-- municipality-level extension list was found, so no
-- extended-hours comparison is presented. And vote totals alone
-- prove neither cleanliness nor fraud: small scale or local
-- irregularities would not necessarily move national totals.
-- This query returns the four test results in one row. The
-- dispute itself is labeled in the README and the story site:
-- Flavio refused to concede, alleged fraud over the extension,
-- and fled to Miami on Oct 28, 2026. The TSE count is the
-- source of truth, and the contestation is never treated, by
-- itself, as proof of fraud or proof of cleanliness.
SELECT
    (SELECT ROUND(100.0 * SUM(lula_gain > 0) / COUNT(*), 1) FROM mun_swing_2026) AS pct_municipalities_gained,
    (SELECT combined_gain FROM decomposition_2026 WHERE scope = 'Brazil (incl. abroad)') AS combined_gain,
    (SELECT eliminated_pool_r1 + valid_increase FROM decomposition_2026 WHERE scope = 'Brazil (incl. abroad)') AS pools_total,
    (SELECT ROUND(100.0 * SUM(lula_gain) / (SELECT SUM(lula_gain) FROM mun_swing_2026), 1) FROM (SELECT lula_gain FROM mun_swing_2026 ORDER BY lula_gain DESC LIMIT 100)) AS top100_share_of_gain_pct,
    (SELECT ROUND((COUNT(*) * SUM(abst_drop_pp * lula_gain) - SUM(abst_drop_pp) * SUM(lula_gain)) / SQRT((COUNT(*) * SUM(abst_drop_pp * abst_drop_pp) - SUM(abst_drop_pp) * SUM(abst_drop_pp)) * (COUNT(*) * SUM(lula_gain * lula_gain) - SUM(lula_gain) * SUM(lula_gain))), 3) FROM mun_swing_2026) AS corr_abst_drop_vs_lula_gain,
    (SELECT ROUND((COUNT(*) * SUM(abst_drop_pp * swing_pp) - SUM(abst_drop_pp) * SUM(swing_pp)) / SQRT((COUNT(*) * SUM(abst_drop_pp * abst_drop_pp) - SUM(abst_drop_pp) * SUM(abst_drop_pp)) * (COUNT(*) * SUM(swing_pp * swing_pp) - SUM(swing_pp) * SUM(swing_pp))), 3) FROM mun_swing_2026) AS corr_abst_drop_vs_swing;
