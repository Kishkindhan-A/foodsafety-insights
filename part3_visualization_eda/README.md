# Part 3 — Visualisation and exploratory analysis

AI-authored worked reference using the supplied synthetic FoodSafety dataset. Install the packages in `requirements.txt` and run `Part_3.ipynb` from this folder. It reads its four CSVs from `data/` and saves PNGs in `charts/`.

The notebook normalizes names, dates and grades, removes repeated or orphan visits, and reconciles unreliable scores from known citation points. Its profile identifies structural gaps for first visits and for prior-initial history on noninitial visits. Initial score mean, median and mode were 13.40, 10 and 0. Citation count mean, median and mode were 3.41, 3 and 1. Both have positive skew with mean above median and mode. There are 848 score outliers and 588 citation-count outliers under the IQR rule. Keep them because the tail contains meaningful severe visits in the simulation.

## Chart readings

| Chart | Interpretation and chart choice |
| --- | --- |
| [Score distribution](charts/scores.png) | Many initial scores sit within the A band. The histogram still has a long tail past 28. Vertical band markers make the thresholds easy to read against the distribution. |
| [Seasonality](charts/seasonality.png) | Mean initial score rises to roughly 15.2–15.3 in June–August and falls to 12.0 in November. Pests account for 13.2% of summer citations against 11.0% outside summer. A line shows the month sequence, and the band shows the uncertainty of the monthly mean estimate under resampling. |
| [Borough and cuisine](charts/borough_cuisine.png) | A raw leader has only four visits and a mean of 34.25. With at least 30 visits, a different cell leads at 21.13 over 62 visits. A heatmap shows the two-way table and keeps small cells masked. |
| [Citation types](charts/citations.png) | Temperature control contributes many critical citations. T01 appears 7,715 times across retained visits. Horizontal bars fit the category and code labels and show relative counts. |
| [Size bands](charts/size.png) | Independent businesses averaged 13.97 across 15,206 initial visits. Chains averaged 11.34 across 2,289 visits. Box plots show how much the distributions overlap despite the group averages. |
| [Prior scores](charts/history.png) | Earlier and current scores vary widely even among businesses with similar prior scores. History works better as a group prioritization signal than as a precise forecast for a single visit. A scatter plot shows the spread directly. |
| [Cuisine funnel plot](charts/cuisine_funnel.png) | The bands narrow around the city mean of 13.40 as sample size grows. Seafood and Fried Chicken appear above the descriptive limits, and Coffee/Tea and Bakery appear below, while many other groups fall inside. The funnel makes the sample-size dependence visible. |
| [Correlations](charts/correlation.png) | Score correlates 0.969 with citation count and 0.963 with critical count, the two strongest pairs. Both partly reflect how citation points build the score. A heatmap compares many numeric associations at once, and those associations cannot establish causation. |

### Follow-up funnel

| Stage | Visits | Conversion |
| --- | ---: | ---: |
| Eligible initial visits | 20,520 | 100.0% |
| Initial score of at least 14 | 8,016 | 39.1% |
| Re-inspected within 60 days | 7,146 | 89.1% |
| Re-inspection score in A band | 5,336 | 74.7% |

The largest drop is the entry screen for visits scoring at least 14. Of the poor initial visits with a full observation window, about 11% have no re-inspection in 60 days. Late December visits without 60 future days are excluded to avoid classifying unobservable follow-ups as failures.

### Fairness and small samples

The chart outputs show raw and minimum-30 rankings side by side. Standardize descriptively by giving every visit the citywide mean for its cuisine and size combination, then average those expected scores by borough. Southgate averaged 13.63 versus 13.65 expected, and Old Quarter averaged 12.86 versus 13.28 expected. The observed gap is about 0.77 points and the mix predicts about 0.37 points, roughly half the gap. Harbor Heights averaged 13.63 versus 13.42 expected.

The cuisine funnel assumes independent visits and fixed limits. Repeated establishments and multiple comparisons make those bounds descriptive. Borough or cuisine league tables would overstate the evidence. A small cell with a large score should prompt an audit of the underlying records. A group average cannot establish a particular business's risk.

### Held-out back-test

Rankings use 2022–2024 initial visits and score the first scored 2025 initial visit per establishment. Businesses without usable history receive the training city average. A seeded tie-break prevents file order from driving the result. The test has 5,254 businesses, with 1,051 in each top list. Base rates are 11.7% for score 28+ and 36.2% for score 14+.

| Ranking | Capture of score 28+ | Capture of score 14+ |
| --- | ---: | ---: |
| Own mean history | 38.9% | 30.1% |
| Cuisine history | 30.2% | 23.9% |
| Size | 14.8% | 17.1% |
| Random | 20.8% | 20.3% |

The result is limited to businesses that had an observed scored initial visit in 2025. Inspection timing and repeat visits may reflect existing scheduling decisions, and the simulation cannot tell whether a policy would improve real outcomes.

### Policy briefing

- The historic mean prior score gave the best held-out capture among the four transparent rules.
- Prioritize recent high scores and independently review closures before allocating visits.
- Mean initial scores rose to about 15.3 in summer, with relatively more pest and temperature-control citations.
- Follow-up occurred within 60 days for 7,146 of 8,016 eligible poor initial visits.
- The cuisine and borough mix comparison explains about half the Southgate–Old Quarter gap.
- Small-cell results are useful for data review, and individual decisions should rely on documented inspection histories.
- The patterns describe a synthetic city and an observed inspection schedule.
## Why I used a minimum sample size

One borough-and-cuisine group averaged 34.25 points across just 4 inspections. After requiring at least 30 inspections per group, the highest average was 21.13 points across 62 inspections. This shows how a few visits can move a small group's average. I use the heatmap to spot patterns worth checking and review each establishment's own inspection history before drawing conclusions about it.
