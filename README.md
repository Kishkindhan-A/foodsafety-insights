# FoodSafety Insights

This project explores restaurant inspection records for Riverton, a fictional city. I look at where high scores occur, which inspection histories could help prioritize follow-up, and how often businesses were re-inspected within 60 days.

The assessment program supplied the synthetic FoodSafety Insights dataset. It covers 2022–2025 and includes establishments, inspections, violations, and violation codes. Higher inspection scores indicate more serious findings in this dataset.

## Project parts

1. [Python foundations](part1_python_foundations/) — Clean the raw records, identify duplicates, and check inspection scores against violation points.
2. [NumPy and Pandas](part2_numpy_pandas/) — Join the tables, build inspection history features, and summarize scores by borough, cuisine, and business size.
3. [Visualisation and exploratory analysis](part3_visualization_eda/) — Explore seasonal patterns, test prioritization rules, and compare follow-up rates.
4. [SQL and commissioner briefing](part4_sql/) — Build the SQLite database, run the queries, and check selected results against Pandas.

## Main findings

The cleaned dataset contains **31,739 inspections**, including **21,288 initial inspections**. The average scored initial inspection was **13.40 points**. Of the **8,016** initial inspections that scored at least 14 and had a full 60-day observation window, **7,146** had a recorded re-inspection within 60 days. These results describe the fictional dataset.

## AI assistance

I used Codex to develop and test the worked reference, including the notebooks, charts, SQL queries, and README drafts.
