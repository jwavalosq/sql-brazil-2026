# Provenance: Brazil 2026 in SQL

## Source, with what was taken from it

All 7 CSVs in data/processed/ are copies of the verified processed files from the Python project, ~/workspace/brazil-2026-elections/data/processed/. No new data was collected for this SQL project, and no number was invented. The Python project fetched and checked the data on Nov 2, 2026. Its full provenance is in ~/workspace/brazil-2026-elections/data/raw/PROVENANCE.md. Read that file for the complete source notes. The summary below is what this SQL project uses.

- TSE open data, Superior Electoral Court, candidate votes by municipality and zone (`votacao_candidato_munzona_<YEAR>.zip`, 1998 to 2026), president rows only, from `*_BR.csv`, except 1998, see below. Download URLs: https://cdn.tse.jus.br/estatistica/sead/odsele/votacao_candidato_munzona/votacao_candidato_munzona_<YEAR>.zip. The raw ZIPs, about 2.4 GB in total, were deleted after processing in the Python project, to keep the folder reasonable. They are re-downloadable from these URLs. See the Python project's data/raw/PROVENANCE.md for exact sizes.
- TSE open data, turnout details by municipality and zone (`detalhe_votacao_munzona_<YEAR>.zip`, same years), president rows only, filtered to CD_CARGO=1. Download URLs: https://cdn.tse.jus.br/estatistica/sead/odsele/detalhe_votacao_munzona/detalhe_votacao_munzona_<YEAR>.zip. Kept in the Python project's data/raw/ folder.
- Municipality shapes, IBGE-derived GeoJSON mirror `tbrugz/geodata-br` (`geojs-100-mun.json`), used in the Python project because the official IBGE shapefile is 203 MB and the IBGE Malhas API was unreachable from the build machine. This SQL project has no municipality maps, so the shapes file is not copied here.
- Runoff-history cross-checks, TSE national results, and 2002 to 2022 round 1 leads via the TSE-based series reproduced in the pre-election runoff analysis cited in the Python project's BUILD_REPORT.md. 1989 first-round shares, Collor 30.48 percent, Lula 17.19 percent, from the published record. Used only for the national runoff-history note. 1989 is not in the regional series.

## File structure, measured, not assumed

- national_2026.csv: 2 rows plus header, 14 columns. Round 1: Lula 53,879,538, Flavio 56,104,503, other valid 9,316,747, valid 119,300,788, electorate 158,745,502, turnout 125,275,835, abstentions 33,469,244, blank 2,300,798, null 3,669,003. Round 2: Lula 64,256,232, Flavio 59,826,041, other valid 0, valid 124,082,273, turnout 128,236,074, abstentions 30,509,005, blank 1,430,496, null 2,723,305.
- candidate_2026.csv: 14 rows plus header, 4 columns. 12 candidates in round 1, 2 in round 2.
- state_2026.csv: 56 rows plus header, 15 columns. 28 units times 2 rounds: 27 states plus ZZ, voters abroad.
- mun_2026.csv: 11,514 rows plus header, 19 columns. 5,757 municipalities times 2 rounds: 5,571 domestic plus 186 abroad locations coded ZZ.
- mun_swing_2026.csv: 5,571 rows plus header, 20 columns. One row per domestic municipality.
- decomposition_2026.csv: 7 rows plus header, 10 columns. Scopes: Brazil (incl. abroad), Abroad, Center-West, North, Northeast, South, Southeast.
- hist_state.csv: 225 rows plus header, 17 columns. Years 1998, 2002, 2006, 2010, 2014, 2018, 2022, 2026. 28 rows per year, except 2010 with 29 rows, because it also carries VT, in-transit votes, with an empty region.

## Data quirks, handled honestly in the loader

- The `winner` column in hist_state is WRONG for 2026. The Python build script set the winner to Lula and the winner votes to the PT votes for every 2026 row, so it names Lula the winner even in states he lost. All 28 rows for 2026 say Lula. The loader keeps the column as-is, so the file matches its source, but no query in this project uses it for 2026. State winners are recomputed from `state_2026`, where Lula share beats 50 percent of valid votes. That gives 13 states won, not 17 as the Python project BUILD_REPORT claimed. The 17 figure does not check out and is corrected here, in the README, and in BUILD_REPORT.md.
- The 2010 VT row and the ZZ abroad rows are kept, because their votes count in the national totals. Regional analysis filters them out: VT has no region, ZZ is its own Abroad group. National history shares sum all hist_state rows, which reproduces the brief figures, 1998 31.71 percent through 2026 51.79 percent. Excluding ZZ and VT moves 2014 from 51.64 to 51.68 percent and 2018 from 44.87 to 44.90 percent.
- 1998 is structurally different. The 1998 ZIP has no `*_BR.csv` file, so president rows came from `*_BRASIL.csv`, read in chunks with only president rows kept. Its `QT_VOTOS_NOMINAIS` column is all zeros, so the valid column was used instead. The result validates: FHC 35,936,382 (53.06 percent), Lula 21,475,211 (31.71 percent).
- The `*_BRASIL.csv` trap: each TSE ZIP contains a `*_BRASIL.csv` file duplicating every office, including president rows already in `*_BR.csv`. It was excluded in the Python build, so nothing is double-counted.
- The leading-zero trap: TSE municipality codes are zero-padded in turnout files but not in votes files. Both were normalised to the unpadded form before merging in the Python build. Without this, the first Python build produced a wrong electorate of 141.8 million instead of 158.7 million.
- TSE codes are not IBGE codes. The join to shapes in the Python project matched by state and normalised name, not by code. 5,537 of 5,571 domestic municipalities matched, 34 unmatched are kept in the CSVs and excluded from maps only. This SQL project has no municipality maps, so nothing is lost.
- The decomposition identity holds exactly by definition of valid votes: combined gain 14,098,232 equals eliminated pool 9,316,747 plus valid increase 4,781,485. The 5,246 vote gap is in the second reconciliation, turnout increase plus blank and null drop against valid increase, 0.04 percent of the combined gain.
- The abstention-drop correlations were first described as substantial in the Python project and corrected to weak before delivery: 0.052 against the Lula vote gain and 0.083 against the share swing. This SQL project recomputes both in query 5.5 and reproduces the corrected figures exactly.

## The dispute, and what the files can and cannot test

Flavio Bolsonaro refused to concede after the runoff, alleged fraud over a Supreme Court judge's last-minute order extending voting by two hours in certain regions, pledged to seek annulment, and fled to Miami on October 28, 2026, after a passport-surrender order. The TSE, foreign governments, and his own party (PL) accepted the result. The TSE count is the source of truth in this project.

What the files can test: whether the gain was broad, whether the pools cover the gains, whether the gain was concentrated, and whether gains tracked turnout rises. What they cannot test: the extended-hours claim. The TSE files used contain no voting-hours or extension-region field, and no public municipality-level extension list was found in them. No extended-versus-others comparison is presented anywhere in this project. Totals prove neither cleanliness nor fraud.

## What was not done

- No rows were invented. No votes were invented. No demographic overlay was built, because the 2022 Census overlay was cut in the Python project when the IBGE APIs were unreachable.
- No exact split of Lula's gain into votes from particular eliminated candidates' voters was built. Aggregate data cannot measure that split.
- No extended-hours comparison was built. Inventing the cut would be fabricating the test.
- No churn classifier or forecast was built. No language model was trained or used.
- Published at github.com/jwavalosq/sql-brazil-2026, story site https://jwavalosq.github.io/sql-brazil-2026/.
