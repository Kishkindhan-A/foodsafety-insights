# Part 2 — NumPy and Pandas

AI-authored worked reference using the supplied synthetic FoodSafety Insights data. Install the packages in `requirements.txt`, then open `Part_2.ipynb` from this folder and run all cells in order. It reads only this folder's CSVs.

## Data quality and features

The notebook prints the measured quality log, source profiles, row counts and missing-value percentages. It normalizes spellings and date patterns, flags ZIP mismatches, drops placeholder rows and broken establishment keys, and retains the first repeat ID and first normalized visit key. The citation table removes discarded parent keys. An unknown citation code stays in an Unknown lookup row with missing point values. Known code flags take priority over free-text critical flags. Invalid scores are repaired only when all points are known. Plausible recorded scores are kept even when the recalculated total differs.

Blank grade values are filled from the pre-permit rule, the pending rule or the score band, and recorded in `grade_filled`. An existing Z means pending. Unavailable scores and ZIP or permit values stay missing. A first visit has no previous visit date. A first initial has no prior initial score. Re-inspections and pre-permit visits have no initial-history features because those features compare like inspection types.

The inspection-to-register merge is a validated many-to-one left merge and preserves 31,739 visits. The citation lookup also uses a validated many-to-one left merge. A left anti-join identifies businesses absent from the visit table. The violation pivot turns categories into per-visit columns. Repeat-offender history means at least two earlier initial scores of 28 or more. At least one visit meets that prior-history rule for 309 businesses. Date gaps use all visit types, while previous score uses only initial visits.

The NumPy band assignment agrees with digitize. Safe division uses zero critical share for actual zero-citation visits. The percentile analysis uses valid initial scores and includes ties. The monthly matrix has a row for each month and a column for each borough, including Unknown. Quarter figures average the corresponding monthly means. Broadcasting compares monthly means to the borough baseline and calculates each borough's share of visits for the month. Higher mean scores in June–August appear across the seasonal tables. Sample counts are shown beside all aggregation figures.
## Part 2 validation

After cleaning, the inspection table contained 31,739 visits. Joining it to the establishment register kept the same row count, so the join did not lose or duplicate any visits.

The repeat-offender flag uses only earlier initial inspections for the same establishment. It is set when at least two earlier initial scores were 28 or higher. In this dataset, 309 establishments had at least one visit that met that rule.
