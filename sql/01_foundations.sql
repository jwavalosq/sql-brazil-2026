-- ============================================================
-- Step 1: Foundations. SELECT, WHERE, ORDER BY, LIMIT, DISTINCT.
--
-- The question: what is in these tables, and how do I look at
-- just the rows I care about?
--
-- What you will learn:
--   SELECT picks columns. FROM picks the table. WHERE filters rows.
--   ORDER BY sorts rows. LIMIT keeps only the first few rows.
--   DISTINCT removes duplicates, so you see each value once.
--   LIKE lets you search inside text. The percent sign means
--   "any characters can go here".
--
-- How to run this file: build the database first with
--   python3 scripts/load_database.py
-- then run this file against brazil.db with any SQLite tool.
-- Every query below is independent. Run them in order.
--
-- The tables: national_2026, 2 rows, one per round.
-- candidate_2026, 14 rows, 12 candidates in round 1, 2 in
-- round 2. state_2026, 56 rows, 28 units times 2 rounds, the
-- 27 states plus ZZ, voters abroad. mun_2026, 11,514 rows,
-- 5,757 municipalities times 2 rounds. mun_swing_2026, 5,571
-- rows, one per domestic municipality. decomposition_2026,
-- 7 rows, Brazil plus abroad plus the 5 regions. hist_state,
-- 225 rows, one per state per election year, 1998 to 2026.
-- All figures come from the verified Brazil 2026 project CSVs,
-- built from TSE open data. See PROVENANCE.md for sources.
-- ============================================================

-- Query 1.1: The national result, both rounds.
-- SELECT * means "give me every column". ORDER BY NR_TURNO ASC
-- sorts round 1 first, because ASC means ascending, smallest
-- first. Round 1: Lula 53,879,538, Flavio 56,104,503. Round 2:
-- Lula 64,256,232, Flavio 59,826,041. The electorate is
-- 158,745,502 in both rounds. Turnout was 78.92 percent in
-- round 1 and 80.78 percent in round 2.
SELECT *
FROM national_2026
ORDER BY NR_TURNO ASC;

-- Query 1.2: Every candidate in round 1, most votes first.
-- ORDER BY QT_VOTOS_NOMINAIS DESC puts the largest vote total
-- first. Flavio leads with 56,104,503, Lula is second with
-- 53,879,538. The biggest eliminated candidate is Cury with
-- 3,448,569, then Renan Santos with 2,675,887, then Caiado
-- with 2,605,148, then Zema with 326,488. Six minor candidates
-- share the remaining 260,655 votes.
SELECT NM_CANDIDATO, SG_PARTIDO, QT_VOTOS_NOMINAIS
FROM candidate_2026
WHERE NR_TURNO = 1
ORDER BY QT_VOTOS_NOMINAIS DESC;

-- Query 1.3: The two candidates in round 2.
-- WHERE keeps only round 2 rows. There are 2: Lula with
-- 64,256,232 votes, 51.79 percent of valid votes, and Flavio
-- with 59,826,041 votes, 48.21 percent. The margin is
-- 4,430,191 votes, 3.58 points.
SELECT NM_CANDIDATO, SG_PARTIDO, QT_VOTOS_NOMINAIS
FROM candidate_2026
WHERE NR_TURNO = 2
ORDER BY QT_VOTOS_NOMINAIS DESC;

-- Query 1.4: The 10 states where Lula did best in round 2.
-- ORDER BY lula_share_valid DESC puts the highest Lula share
-- first. Piaui leads with 75.88 percent, then Bahia with
-- 71.31 percent, then Maranhao with 69.54 percent. All of the
-- top 5 are in the Northeast. At the other end, Roraima is
-- lowest with 27.54 percent, then Rondonia with 30.39 percent,
-- then Santa Catarina with 30.58 percent.
SELECT SG_UF, region,
       ROUND(lula_share_valid * 100, 2) AS lula_share_pct,
       lula, flavio
FROM state_2026
WHERE NR_TURNO = 2
  AND SG_UF != 'ZZ'
ORDER BY lula_share_valid DESC
LIMIT 10;

-- Query 1.5: Every region in the state table, listed once.
-- DISTINCT collapses repeats. There are 6 regions: Abroad,
-- Center-West, North, Northeast, South, Southeast. Abroad is
-- the ZZ unit, voters outside Brazil. The 5 domestic regions
-- are the ones used for regional analysis.
SELECT DISTINCT region
FROM state_2026
ORDER BY region ASC;

-- Query 1.6: How many state units, and how many regions?
-- COUNT(*) counts rows. COUNT(DISTINCT region) counts each
-- region once. There are 28 units in round 2, the 27 states
-- plus ZZ, and 6 regions. The 27 states are the base for
-- every "states won" count in this project.
SELECT COUNT(*) AS units,
       COUNT(DISTINCT region) AS regions
FROM state_2026
WHERE NR_TURNO = 2;

-- Query 1.7: The candidate rows with LULA in the name.
-- LIKE '%LULA%' means "the name contains the letters LULA
-- anywhere". The percent signs stand for any characters
-- before and after. There are 2 rows, one per round: Lula
-- with 53,879,538 votes in round 1 and 64,256,232 in round 2.
SELECT NR_TURNO, NM_CANDIDATO, SG_PARTIDO, QT_VOTOS_NOMINAIS
FROM candidate_2026
WHERE NM_CANDIDATO LIKE '%LULA%'
ORDER BY NR_TURNO ASC;

-- Query 1.8: The 10 municipalities with the most Lula votes
-- in round 2.
-- The municipality table has 5,757 places times 2 rounds.
-- Sao Paulo city leads with 3,864,354 Lula votes in round 2,
-- then Rio de Janeiro with 1,898,391, then Salvador with
-- 1,154,072. Big cities dominate the vote totals, which is
-- why the capstone also checks shares and gains per place.
SELECT NM_MUNICIPIO, SG_UF, lula, flavio, valid
FROM mun_2026
WHERE NR_TURNO = 2
ORDER BY lula DESC
LIMIT 10;

-- Query 1.9: The decomposition scopes, biggest Lula gain first.
-- The decomposition table has 7 rows: Brazil as a whole, abroad,
-- and the 5 regions. Brazil gained 10,376,694 Lula votes between
-- rounds. The Southeast contributed the most, 4,800,333, then
-- the Northeast with 2,955,848, then the South with 1,332,846.
SELECT scope, lula_gain, flavio_gain, combined_gain,
       eliminated_pool_r1
FROM decomposition_2026
ORDER BY lula_gain DESC;

-- Query 1.10: PT share by state in 2026, highest first.
-- hist_state holds the decisive round PT share for every
-- election year from 1998 to 2026. For 2026 the top state is
-- Piaui at 75.88 percent and the bottom state is Roraima at
-- 27.54 percent. Warning: do not trust the winner column in
-- this table for 2026. The Python build hardcoded the winner
-- to Lula for every 2026 row, even in states he lost. State
-- winners in this project are computed from state_2026, where
-- Lula share beats 50 percent. That gives 13 states won.
SELECT SG_UF, region,
       ROUND(pt_share_valid * 100, 2) AS pt_share_pct,
       pt_votes, valid
FROM hist_state
WHERE year = 2026
  AND SG_UF != 'ZZ'
ORDER BY pt_share_valid DESC
LIMIT 10;
