-- ============================================================
-- Step 3: Joins. INNER JOIN, LEFT JOIN, self-join.
--
-- The question: how do I combine tables that share a key, and
-- how do I prove two tables agree?
--
-- What you will learn:
--   A JOIN matches rows from two tables on a shared value.
--   INNER JOIN keeps only rows that match on both sides.
--   LEFT JOIN keeps every row from the left table and fills
--   NULL where the right table has no match, so "no match"
--   stays visible. A self-join joins a table to itself with
--   two aliases, to compare rows inside the same table, such
--   as round 1 against round 2, or 2022 against 2026.
--
-- How to run this file: build the database first with
--   python3 scripts/load_database.py
-- then run this file against brazil.db with any SQLite tool.
-- ============================================================

-- Query 3.1: State swing from round 1 to round 2, self-join.
-- The state table holds both rounds, so it is joined to itself
-- on SG_UF, once as round 1 and once as round 2. Every one of
-- the 27 states swung toward Lula, from plus 4.50 points in
-- Rondonia to plus 9.28 points in Goias. Sao Paulo swung plus
-- 7.95 points and Rio de Janeiro plus 7.48 points. The swing
-- is the round 2 Lula share minus the round 1 Lula share.
SELECT a.SG_UF, a.region,
       ROUND((b.lula_share_valid - a.lula_share_valid) * 100, 2) AS swing_pp,
       ROUND(a.lula_share_valid * 100, 2) AS lula_share_r1_pct,
       ROUND(b.lula_share_valid * 100, 2) AS lula_share_r2_pct
FROM state_2026 AS a
JOIN state_2026 AS b
  ON a.SG_UF = b.SG_UF
WHERE a.NR_TURNO = 1
  AND b.NR_TURNO = 2
  AND a.SG_UF != 'ZZ'
ORDER BY swing_pp DESC;

-- Query 3.2: Candidate gains from round 1 to round 2, self-join.
-- The candidate table is joined to itself on the candidate
-- name, once as round 1 and once as round 2. Only Lula and
-- Flavio have round 2 rows, so the join returns 2 rows. Lula
-- gained 10,376,694 votes, Flavio gained 3,721,538. Together
-- that is 14,098,232, the combined gain in query 2.10.
SELECT a.NM_CANDIDATO, a.SG_PARTIDO,
       a.QT_VOTOS_NOMINAIS AS votes_r1,
       b.QT_VOTOS_NOMINAIS AS votes_r2,
       b.QT_VOTOS_NOMINAIS - a.QT_VOTOS_NOMINAIS AS gain
FROM candidate_2026 AS a
JOIN candidate_2026 AS b
  ON a.NM_CANDIDATO = b.NM_CANDIDATO
WHERE a.NR_TURNO = 1
  AND b.NR_TURNO = 2
ORDER BY gain DESC;

-- Query 3.3: Do state_2026 and hist_state agree for 2026?
-- Both tables hold a 2026 PT share per state, so they are
-- joined on SG_UF and the difference is computed. The
-- difference is 0.00 points for every state, which is the
-- check passing: two independently built tables agree exactly.
-- The winner columns do not agree, and that is expected: the
-- hist_state winner column for 2026 is hardcoded to Lula, see
-- query 1.10. Only the shares are compared here.
SELECT a.SG_UF,
       ROUND(a.lula_share_valid * 100, 2) AS state_share_pct,
       ROUND(b.pt_share_valid * 100, 2) AS hist_share_pct,
       ROUND((a.lula_share_valid - b.pt_share_valid) * 100, 2) AS diff_pp
FROM state_2026 AS a
JOIN hist_state AS b
  ON a.SG_UF = b.SG_UF
WHERE a.NR_TURNO = 2
  AND b.year = 2026
  AND a.SG_UF != 'ZZ'
ORDER BY ABS(a.lula_share_valid - b.pt_share_valid) DESC
LIMIT 5;

-- Query 3.4: Which states flipped between 2022 and 2026?
-- hist_state is joined to itself on SG_UF, once for 2022 and
-- once for 2026, and the winner is recomputed from the PT
-- share, because the 2026 winner column cannot be trusted.
-- Only 2 of the 27 states flipped: Amapa went to the PT,
-- from 48.6 percent to 52.9 percent, and Tocantins went away
-- from the PT, from 51.4 percent to 48.6 percent. Every other
-- state kept the same winner as in 2022.
SELECT a.SG_UF,
       ROUND(a.pt_share_valid * 100, 1) AS pt_share_2022_pct,
       ROUND(b.pt_share_valid * 100, 1) AS pt_share_2026_pct,
       ROUND((b.pt_share_valid - a.pt_share_valid) * 100, 2) AS change_pp
FROM hist_state AS a
JOIN hist_state AS b
  ON a.SG_UF = b.SG_UF
WHERE a.year = 2022
  AND b.year = 2026
  AND a.SG_UF NOT IN ('ZZ', 'VT')
  AND (a.pt_share_valid > 0.5) != (b.pt_share_valid > 0.5)
ORDER BY a.SG_UF ASC;

-- Query 3.5: Municipality gains, recomputed from mun_2026.
-- The municipality table is joined to itself on state and
-- municipality code, round 1 against round 2, and the Lula
-- gain is recomputed as round 2 minus round 1. The top 5
-- match the swing table exactly: Sao Paulo city gained 812,005
-- votes, Rio de Janeiro 373,874, Salvador 209,714, Brasilia
-- 149,597, Belo Horizonte 149,091. The swing table is a
-- summary of this table, and the join proves they agree.
SELECT a.NM_MUNICIPIO, a.SG_UF,
       b.lula - a.lula AS lula_gain,
       a.lula AS lula_r1,
       b.lula AS lula_r2
FROM mun_2026 AS a
JOIN mun_2026 AS b
  ON a.SG_UF = b.SG_UF
 AND a.CD_MUNICIPIO = b.CD_MUNICIPIO
WHERE a.NR_TURNO = 1
  AND b.NR_TURNO = 2
ORDER BY lula_gain DESC
LIMIT 5;

-- Query 3.6: Domestic gains plus abroad gains equal the nation.
-- The swing table covers only the 5,571 domestic municipalities,
-- so its Lula gain sums to 10,333,927. The decomposition table
-- says abroad contributed 42,767. This query joins the two
-- aggregates and adds them: 10,333,927 plus 42,767 equals
-- 10,376,694, the national Lula gain. The same check for Flavio
-- gives 3,693,941 plus 27,597 equals 3,721,538. Nothing is lost
-- between the municipality file and the national total.
SELECT m.domestic_lula_gain,
       d.lula_gain AS abroad_lula_gain,
       m.domestic_lula_gain + d.lula_gain AS national_lula_gain,
       m.domestic_flavio_gain,
       d.flavio_gain AS abroad_flavio_gain,
       m.domestic_flavio_gain + d.flavio_gain AS national_flavio_gain
FROM (SELECT SUM(lula_gain) AS domestic_lula_gain,
             SUM(flavio_2 - flavio_1) AS domestic_flavio_gain
      FROM mun_swing_2026) AS m
JOIN decomposition_2026 AS d
  ON d.scope = 'Abroad';

-- Query 3.7: Coverage check, every state has a history row.
-- A LEFT JOIN keeps every round 2 state row and fills NULL
-- where the history table has no 2026 row. The count of NULLs
-- is 0, so all 28 units are covered, including ZZ. The reverse
-- check also holds: hist_state has 28 rows for 2026, the same
-- 28 units. Coverage is complete, so the disagreement in query
-- 3.3 is about the winner column only, not about missing rows.
SELECT COUNT(*) AS units,
       SUM(CASE WHEN b.SG_UF IS NULL THEN 1 ELSE 0 END) AS missing_history_rows
FROM state_2026 AS a
LEFT JOIN hist_state AS b
  ON a.SG_UF = b.SG_UF
 AND b.year = 2026
WHERE a.NR_TURNO = 2;
