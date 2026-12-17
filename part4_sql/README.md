# Part 4 — SQL and commissioner briefing

AI-authored worked reference. The SQLite notebook was verified using SQLite 3.54.1. Install Pandas from `requirements.txt` and run `Part_4.ipynb` from this folder. It enables foreign keys, executes `schema.sql`, loads the four CSVs in parent-first order, and runs `queries.sql`. The CSVs were derived by the same cleaning rules demonstrated in Part 2 and are bundled independently.

The four tables represent codes, establishments, inspections, and citations. The primary keys preserve those grains. Foreign keys enforce the three parent relationships, and dedicated indexes support the joins. Unknown codes use a lookup row named UNK with unavailable point values. Duplicate visits, placeholders and orphan rows are removed before export. The integer visit day is days since 1 January 1970, so follow-up comparisons use arithmetic. The upper score validity threshold is applied during cleaning. The schema also checks nonnegative scores, months and Boolean flags.

## SQL decisions and checks

- The four-table inner join shows only citations with a matched visit, business and code. Each result is a citation, so counting its rows measures citations.
- The left anti-join preserves all establishments before filtering for missing visits. The right anti-join also preserves establishments, with date and visit type in the join condition so a prior-year visit cannot hide a missing 2025 initial visit.
- The fan-out check demonstrates that counting joined rows inflates a visit count. Count distinct visit IDs for visit-level metrics.
- The borough ranking requires three scored initial inspections per business to reduce rankings based on isolated visits. Window filters run in the outer query because the windowed rank must be calculated first. Ordinary rank leaves gaps after ties, while dense rank advances by one.
- The priority score averages up to two most recent valid initial scores and adds 10 points for any recorded closure. The 10-point bonus is a judgment call without a held-out validation. Equal scores share a rank, and the business ID makes result ordering reproducible.
- Pandas agrees with SQL on 21,288 initial visits, a mean score of 13.403167, 2,646 C-band visits, and the sum of borough repeat-offender counts. All table counts match and SQLite reports zero foreign-key violations.

| Construct | SQLite | MySQL 8 |
| --- | --- | --- |
| Date difference | Integer visit-day subtraction in this project | The same numeric subtraction works |
| Division | Integer operands can produce integer division | Slash produces a fractional result and DIV truncates |
| Percentages | Use `100.0 * count / total` | Same expression |
| Reserved words | Use descriptive identifiers and avoid ambiguous names | Same naming approach |
| Right join | SQLite 3.39+ | Supported |
| Foreign keys | Enabled per connection with PRAGMA | Enforced in InnoDB |
| Windows and CTEs | Verified in SQLite 3.54.1 | Supported in MySQL 8. The FoodSafety queries were executed in SQLite only. |

## Commissioner briefing

- The simulation contains 21,288 initial inspections with a mean scored result of 13.40. There were 2,646 C-band visits.
- Summer averaged around 15.3 points, compared with about 12.0 in November. Review summer staffing before deciding whether to shift capacity.
- Across cuisine groups with at least 100 scored visits, the highest means include 18.40 and 17.65. Treat group averages as audit signals and review individual inspection histories before scheduling.
- For the priority list, the synthetic establishment Golden Owl scores 75.5 from a two-visit mean of 65.5 and a prior closure. Review the top 20 alongside current permit and closure records.
- Of 8,016 poor initial visits with adequate follow-up time, 7,146 had a re-inspection within 60 days. A total of 5,336 reached A-band at that re-inspection.
- An establishment's own inspection history had the strongest held-out capture in Part 3. The SQL closure bonus is illustrative and needs its own validation.
- The records come from a fictional city and include repeat visits and missing values. The ranking describes this exercise and cannot justify decisions about actual businesses.

## Queries and recorded output

### Inventory

```sql
SELECT 'establishments' AS table_name,COUNT(*) AS n FROM establishments
UNION ALL SELECT 'inspections',COUNT(*) FROM inspections
UNION ALL SELECT 'violations',COUNT(*) FROM violations
UNION ALL SELECT 'violation_codes',COUNT(*) FROM violation_codes;
```

```text
     table_name      n
 establishments   7600
    inspections  31739
     violations 101701
violation_codes     27
```

### Worst initial visits

```sql
SELECT inspection_id, score AS severity FROM inspections
WHERE initial=1 AND score IS NOT NULL ORDER BY severity DESC,inspection_id LIMIT 10;
```

```text
inspection_id  severity
      4012356      76.0
      4003856      73.0
      4011723      73.0
      4021945      73.0
      4011495      72.0
      4013585      72.0
      4004109      71.0
      4005085      71.0
      4011907      71.0
      4012249      71.0
```

### Grade and visit combinations

```sql
SELECT DISTINCT inspection_type,grade FROM inspections ORDER BY inspection_type,grade;
```

```text
      inspection_type grade
      cycle / initial     A
      cycle / initial     Z
cycle / re-inspection     A
cycle / re-inspection     B
cycle / re-inspection     C
 pre-permit / initial     N
 pre-permit / initial     Z
```

### Recent closures

```sql
SELECT est_id, inspection_date AS closure_date FROM inspections
WHERE closed=1 ORDER BY closure_date DESC,inspection_id LIMIT 10;
```

```text
  est_id closure_date
22721187   2025-12-30
82979934   2025-12-29
73626045   2025-12-28
60695785   2025-12-25
68355532   2025-12-24
94207419   2025-12-22
98921326   2025-12-22
97490995   2025-12-16
59394226   2025-12-14
23797895   2025-12-12
```

### Cuisine averages

```sql
SELECT e.cuisine,COUNT(*) AS n,ROUND(AVG(i.score),2) AS mean_score
FROM inspections i INNER JOIN establishments e ON e.est_id=i.est_id
WHERE i.initial=1 AND i.score IS NOT NULL GROUP BY e.cuisine HAVING COUNT(*)>=100
ORDER BY mean_score DESC,e.cuisine;
```

```text
           cuisine    n  mean_score
           Seafood  613       18.40
     Sushi/Raw Bar  545       17.65
     Fried Chicken 1022       17.22
           Unknown  143       16.85
          Barbecue  247       16.35
  Eastern European  163       15.56
          Peruvian  107       15.16
         Caribbean  347       14.59
   Sandwiches/Deli 1494       14.57
         Soul Food  270       14.38
     Mediterranean  444       14.13
             Pizza 1676       13.70
        Vietnamese  252       13.50
           Spanish  178       13.47
             Greek  264       13.44
              Thai  526       13.44
         Ethiopian  105       13.36
          American 2296       13.32
           Mexican 1006       13.31
           Chinese 1547       13.28
          Japanese  453       13.22
           Italian  640       13.15
            French  161       12.97
           Burgers 1037       12.95
            Korean  375       12.64
    Latin American  469       12.61
    Middle Eastern  485       12.41
            Indian  493       12.18
  Bagels/Breakfast  460       11.96
Vegetarian/Healthy  278       11.72
 Ice Cream/Dessert  366       11.25
            Bakery  767       10.39
   Juice/Smoothies  503       10.20
        Coffee/Tea 1455        9.65
```

### Borough score bands

```sql
SELECT e.borough,COUNT(*) AS n,ROUND(AVG(i.score),2) AS mean_score,
ROUND(100.0*SUM(CASE WHEN i.band='A' THEN 1 ELSE 0 END)/COUNT(*),2) AS a_pct,
ROUND(100.0*SUM(CASE WHEN i.band='C' THEN 1 ELSE 0 END)/COUNT(*),2) AS c_pct
FROM inspections i INNER JOIN establishments e ON e.est_id=i.est_id
WHERE i.initial=1 AND i.score IS NOT NULL GROUP BY e.borough ORDER BY e.borough;
```

```text
       borough    n  mean_score  a_pct  c_pct
Harbor Heights 5100       13.63  60.37  12.82
    Northfield 4642       13.42  60.58  12.24
   Old Quarter 3733       12.86  63.33  11.17
     Southgate 4393       13.63  59.37  12.66
       Unknown  168       14.40  59.52  14.88
     Westbrook 3243       13.29  62.47  13.14
```

### Seasonality

```sql
SELECT month,COUNT(*) AS n,ROUND(AVG(score),2) AS mean_score
FROM inspections WHERE initial=1 AND score IS NOT NULL GROUP BY month ORDER BY month;
```

```text
 month    n  mean_score
     1 1545       12.39
     2 1563       12.12
     3 1802       12.31
     4 1709       12.46
     5 1768       12.39
     6 1779       15.31
     7 1946       15.24
     8 1925       15.33
     9 2035       14.98
    10 1979       12.71
    11 1814       12.01
    12 1414       12.68
```

### Critical citations by category

```sql
SELECT c.category,COUNT(*) AS n,SUM(v.critical) AS critical,
SUM(CASE WHEN v.critical=0 THEN 1 ELSE 0 END) AS noncritical
FROM violations v INNER JOIN violation_codes c ON c.violation_code=v.violation_code
GROUP BY c.category ORDER BY n DESC,c.category;
```

```text
                 category     n  critical  noncritical
 Facility and maintenance 22538      1698        20840
      Temperature control 17261     14196         3065
         Personal hygiene 14004      8979         5025
      Cross-contamination 13964      9963         4001
                    Pests 11877      7493         4384
Food source and labelling 11604      4415         7189
            Documentation  8575         0         8575
                Chemicals  1629      1629            0
                  Unknown   249       114          135
```

### Four-table inner join

```sql
SELECT e.name,i.inspection_date,v.violation_id,c.description
FROM inspections i INNER JOIN establishments e ON e.est_id=i.est_id
INNER JOIN violations v ON i.inspection_id=v.inspection_id
INNER JOIN violation_codes c ON c.violation_code=v.violation_code
ORDER BY v.violation_id LIMIT 8;
```

```text
                name inspection_date violation_id                                description
   Fair Thistle Cafe      2023-02-01            1       Food not cooled or reheated properly
           Green Hen      2024-04-11           10           Evidence of cockroaches or flies
Harvest Alley Bistro      2025-11-10          100         Food-contact surface not sanitised
   Rustic Wren Grill      2022-05-02         1000 Floors, walls or ceilings dirty or damaged
   Royal Fork Eatery      2023-04-23        10000         Food-contact surface not sanitised
SUNNY THISTLE BISTRO      2025-06-23       100000     Hand-wash station lacks soap or towels
   Little Deck House      2023-02-16       100001 Floors, walls or ceilings dirty or damaged
    Green Cart Grill      2025-08-29       100002                   Equipment not maintained
```

### Left anti-join

```sql
SELECT COUNT(*) AS never_inspected FROM establishments e
LEFT JOIN inspections i ON i.est_id=e.est_id WHERE i.inspection_id IS NULL;
```

```text
 never_inspected
               3
```

### Right anti-join

```sql
SELECT COUNT(*) AS no_initial_in_2025 FROM inspections i
RIGHT JOIN establishments e ON i.est_id=e.est_id AND i.year=2025 AND i.initial=1
WHERE i.inspection_id IS NULL;
```

```text
 no_initial_in_2025
               2346
```

### Fan-out and correction

```sql
SELECT COUNT(*) AS citation_rows,COUNT(DISTINCT i.inspection_id) AS visits_with_citations
FROM inspections i INNER JOIN violations v ON v.inspection_id=i.inspection_id WHERE i.initial=1;
```

```text
 citation_rows  visits_with_citations
         72543                  18455
```

### Repeat offenders by borough

```sql
WITH repeaters AS (
 SELECT est_id FROM inspections WHERE initial=1 AND score>=28 GROUP BY est_id HAVING COUNT(*)>=2
)
SELECT e.borough,COUNT(*) AS n FROM repeaters r INNER JOIN establishments e ON e.est_id=r.est_id
GROUP BY e.borough ORDER BY e.borough;
```

```text
       borough   n
Harbor Heights 126
    Northfield 103
   Old Quarter  78
     Southgate 112
       Unknown   6
     Westbrook  89
```

### Named repeat watch list

```sql
WITH poor AS (SELECT est_id,COUNT(*) AS n FROM inspections WHERE initial=1 AND score>=28 GROUP BY est_id),
watch AS (SELECT est_id,n FROM poor WHERE n>=2)
SELECT e.name,e.borough,w.n FROM watch w INNER JOIN establishments e ON e.est_id=w.est_id
ORDER BY w.n DESC,e.est_id LIMIT 10;
```

```text
                 name        borough  n
    Humble Bison & Co      Southgate  4
            DailyWrap Harbor Heights  4
    Amber Window Cafe      Southgate  4
Harvest Bridge Bistro     Northfield  4
 Hidden Cellar Bistro Harbor Heights  4
     Humble Owl House     Northfield  4
         Blue Sparrow      Westbrook  4
     Crisp Mill Cafe       Westbrook  4
          Happy Pier     Old Quarter  4
    Crimson Cart & Co      Westbrook  4
```

### Worst businesses within borough

```sql
WITH averages AS (
 SELECT e.borough,i.est_id,AVG(i.score) AS mean_score,COUNT(*) AS n
 FROM inspections i INNER JOIN establishments e ON e.est_id=i.est_id
 WHERE i.initial=1 AND i.score IS NOT NULL GROUP BY e.borough,i.est_id HAVING COUNT(*)>=3
), ranked AS (
 SELECT averages.*, ROW_NUMBER() OVER(PARTITION BY borough ORDER BY mean_score DESC,est_id) AS position_no FROM averages
)
SELECT borough,est_id,ROUND(mean_score,2) AS mean_score,n,position_no FROM ranked WHERE position_no<=2
ORDER BY borough,position_no;
```

```text
       borough   est_id  mean_score  n  position_no
Harbor Heights 76085793       63.67  3            1
Harbor Heights 30287661       53.33  3            2
    Northfield 62872507       64.33  3            1
    Northfield 47829552       53.00  3            2
   Old Quarter 51169233       54.50  4            1
   Old Quarter 19976779       48.67  3            2
     Southgate 13223904       51.33  3            1
     Southgate 60297387       48.00  4            2
       Unknown 35155994       37.75  4            1
       Unknown 39733030       34.75  4            2
     Westbrook 47527031       52.25  4            1
     Westbrook 49488702       49.75  4            2
```

### Rank and dense rank

```sql
SELECT inspection_id,score,RANK() OVER(ORDER BY score DESC) AS ordinary_rank,
DENSE_RANK() OVER(ORDER BY score DESC) AS dense_position FROM inspections
WHERE initial=1 AND score IS NOT NULL ORDER BY score DESC,inspection_id LIMIT 15;
```

```text
inspection_id  score  ordinary_rank  dense_position
      4012356   76.0              1               1
      4003856   73.0              2               2
      4011723   73.0              2               2
      4021945   73.0              2               2
      4011495   72.0              5               3
      4013585   72.0              5               3
      4004109   71.0              7               4
      4005085   71.0              7               4
      4011907   71.0              7               4
      4012249   71.0              7               4
      4014052   71.0              7               4
      4022130   71.0              7               4
      4030297   71.0              7               4
      4001751   70.0             14               5
      4008922   70.0             14               5
```

### Score quintiles

```sql
WITH ranked AS (
 SELECT score,NTILE(5) OVER(ORDER BY score,inspection_id) AS tile FROM inspections WHERE initial=1 AND score IS NOT NULL
)
SELECT tile,COUNT(*) AS n,ROUND(AVG(score),2) AS mean_score FROM ranked GROUP BY tile ORDER BY tile;
```

```text
 tile    n  mean_score
    1 4256        0.67
    2 4256        5.25
    3 4256       10.23
    4 4256       17.06
    5 4255       33.81
```

### Running closures

```sql
WITH daily AS (SELECT visit_day, SUM(closed) AS n FROM inspections GROUP BY visit_day)
SELECT visit_day,n,SUM(n) OVER(ORDER BY visit_day ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS running_total
FROM daily ORDER BY visit_day DESC LIMIT 10;
```

```text
 visit_day  n  running_total
     20453  0           1021
     20452  1           1021
     20451  1           1020
     20450  1           1019
     20449  0           1018
     20448  0           1018
     20447  1           1018
     20446  1           1017
     20445  0           1016
     20444  2           1016
```

### Change since previous visit

```sql
WITH history AS (
 SELECT est_id,inspection_id,score,LAG(score) OVER(PARTITION BY est_id ORDER BY visit_day,inspection_id) AS prior
 FROM inspections
)
SELECT est_id,inspection_id,score,prior,score-prior AS change_points FROM history
WHERE prior IS NOT NULL AND score IS NOT NULL ORDER BY change_points DESC,inspection_id LIMIT 10;
```

```text
  est_id inspection_id  score  prior  change_points
26044661       4027088   69.0    0.0           69.0
29103073       4008769   68.0    0.0           68.0
32727894       4011665   68.0    0.0           68.0
19203121       4028635   68.0    0.0           68.0
49955902       4031569   67.0    0.0           67.0
18060662       4009991   68.0    2.0           66.0
56153042       4010908   66.0    0.0           66.0
16052010       4011602   66.0    0.0           66.0
80213515       4011907   71.0    5.0           66.0
87997436       4012249   71.0    5.0           66.0
```

### Priority list

```sql
WITH recent AS (
 SELECT est_id,score,ROW_NUMBER() OVER(PARTITION BY est_id ORDER BY visit_day DESC,inspection_id DESC) AS visit_no
 FROM inspections WHERE initial=1 AND score IS NOT NULL
), history AS (
 SELECT est_id,AVG(score) AS recent_mean,COUNT(*) AS n FROM recent WHERE visit_no<=2 GROUP BY est_id
), closures AS (
 SELECT est_id,MAX(closed) AS any_closed FROM inspections GROUP BY est_id
), priorities AS (
 SELECT h.est_id,h.n,h.recent_mean,c.any_closed,h.recent_mean+10*c.any_closed AS priority_score
 FROM history h INNER JOIN closures c ON c.est_id=h.est_id
)
SELECT RANK() OVER(ORDER BY p.priority_score DESC) AS priority_rank,e.name,e.borough,p.n,
ROUND(p.recent_mean,2) AS recent_mean,p.any_closed,ROUND(p.priority_score,2) AS priority_score
FROM priorities p INNER JOIN establishments e ON p.est_id=e.est_id
ORDER BY p.priority_score DESC,p.est_id LIMIT 20;
```

```text
 priority_rank                   name        borough  n  recent_mean  any_closed  priority_score
             1             Golden Owl    Old Quarter  2         65.5           1            75.5
             2              Salt Fork     Northfield  2         64.5           1            74.5
             2    Windy Meadow Bistro Harbor Heights  2         64.5           1            74.5
             4         Wandering Dune    Old Quarter  2         64.0           1            74.0
             4            Coral Crown    Old Quarter  2         64.0           1            74.0
             6    Morning Cellar Cafe     Northfield  2         63.5           1            73.5
             7       Iron Plum Bistro Harbor Heights  2         63.0           1            73.0
             7              Zesty Key     Northfield  1         63.0           1            73.0
             9            Sleepy Cart     Northfield  1         61.0           1            71.0
            10     Harvest Lark House      Southgate  2         60.5           1            70.5
            11 Crimson Cellar Kitchen Harbor Heights  2         60.0           1            70.0
            12   Evening Acorn Eatery      Westbrook  2         59.0           1            69.0
            13      Green Pearl House      Westbrook  1         58.0           1            68.0
            14    Zesty Pantry Eatery Harbor Heights  2         57.5           1            67.5
            14          Sweet Terrace      Westbrook  2         57.5           1            67.5
            16    Humble Pepper House Harbor Heights  1         67.0           0            67.0
            17       VELVET OWL HOUSE      Westbrook  2         56.5           1            66.5
            17               PureWrap     Northfield  2         56.5           1            66.5
            19          Lantern Ridge Harbor Heights  2         65.0           0            65.0
            20            Sweet Basil Harbor Heights  2         54.5           1            64.5
```

### Follow-up within 60 days

```sql
WITH eligible AS (
 SELECT inspection_id,est_id,visit_day FROM inspections
 WHERE initial=1 AND score>=14 AND visit_day<=20453-60
), matched AS (
 SELECT e.inspection_id,r.score,ROW_NUMBER() OVER(PARTITION BY e.inspection_id
 ORDER BY r.visit_day,r.inspection_id) AS visit_no
 FROM eligible e INNER JOIN inspections r ON r.est_id=e.est_id AND r.visit_day>e.visit_day
 AND r.visit_day<=e.visit_day+60 AND r.inspection_type='cycle / re-inspection'
)
SELECT (SELECT COUNT(*) FROM eligible) AS eligible_poor,COUNT(*) AS followed,
SUM(CASE WHEN score<14 THEN 1 ELSE 0 END) AS follow_up_a FROM matched WHERE visit_no=1;
```

```text
 eligible_poor  followed  follow_up_a
          8016      7146         5336
```

### Overall initial visits

```sql
SELECT COUNT(*) AS n,COUNT(score) AS scored,AVG(score) AS mean_score,
SUM(CASE WHEN score>=28 THEN 1 ELSE 0 END) AS c_visits FROM inspections WHERE initial=1;
```

```text
    n  scored  mean_score  c_visits
21288   21279   13.403167      2646
```
## Checking the follow-up counts

The 60-day follow-up query includes only initial inspections that scored 14 or higher and had a full 60 days of data after the visit. Of the 8,016 eligible inspections, 7,146 had a documented re-inspection within 60 days. That leaves 870 visits without a recorded re-inspection in that window. Of the visits that did receive a follow-up, 5,336 had a follow-up score in the A band.
