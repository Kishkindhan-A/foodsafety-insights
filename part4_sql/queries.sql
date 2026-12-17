SELECT 'establishments' AS table_name,COUNT(*) AS n FROM establishments
UNION ALL SELECT 'inspections',COUNT(*) FROM inspections
UNION ALL SELECT 'violations',COUNT(*) FROM violations
UNION ALL SELECT 'violation_codes',COUNT(*) FROM violation_codes;

SELECT inspection_id, score AS severity FROM inspections
WHERE initial=1 AND score IS NOT NULL ORDER BY severity DESC,inspection_id LIMIT 10;

SELECT DISTINCT inspection_type,grade FROM inspections ORDER BY inspection_type,grade;

SELECT est_id, inspection_date AS closure_date FROM inspections
WHERE closed=1 ORDER BY closure_date DESC,inspection_id LIMIT 10;

SELECT e.cuisine,COUNT(*) AS n,ROUND(AVG(i.score),2) AS mean_score
FROM inspections i INNER JOIN establishments e ON e.est_id=i.est_id
WHERE i.initial=1 AND i.score IS NOT NULL GROUP BY e.cuisine HAVING COUNT(*)>=100
ORDER BY mean_score DESC,e.cuisine;

SELECT e.borough,COUNT(*) AS n,ROUND(AVG(i.score),2) AS mean_score,
ROUND(100.0*SUM(CASE WHEN i.band='A' THEN 1 ELSE 0 END)/COUNT(*),2) AS a_pct,
ROUND(100.0*SUM(CASE WHEN i.band='C' THEN 1 ELSE 0 END)/COUNT(*),2) AS c_pct
FROM inspections i INNER JOIN establishments e ON e.est_id=i.est_id
WHERE i.initial=1 AND i.score IS NOT NULL GROUP BY e.borough ORDER BY e.borough;

SELECT month,COUNT(*) AS n,ROUND(AVG(score),2) AS mean_score
FROM inspections WHERE initial=1 AND score IS NOT NULL GROUP BY month ORDER BY month;

SELECT c.category,COUNT(*) AS n,SUM(v.critical) AS critical,
SUM(CASE WHEN v.critical=0 THEN 1 ELSE 0 END) AS noncritical
FROM violations v INNER JOIN violation_codes c ON c.violation_code=v.violation_code
GROUP BY c.category ORDER BY n DESC,c.category;

SELECT e.name,i.inspection_date,v.violation_id,c.description
FROM inspections i INNER JOIN establishments e ON e.est_id=i.est_id
INNER JOIN violations v ON i.inspection_id=v.inspection_id
INNER JOIN violation_codes c ON c.violation_code=v.violation_code
ORDER BY v.violation_id LIMIT 8;

SELECT COUNT(*) AS never_inspected FROM establishments e
LEFT JOIN inspections i ON i.est_id=e.est_id WHERE i.inspection_id IS NULL;

SELECT COUNT(*) AS no_initial_in_2025 FROM inspections i
RIGHT JOIN establishments e ON i.est_id=e.est_id AND i.year=2025 AND i.initial=1
WHERE i.inspection_id IS NULL;

SELECT COUNT(*) AS citation_rows,COUNT(DISTINCT i.inspection_id) AS visits_with_citations
FROM inspections i INNER JOIN violations v ON v.inspection_id=i.inspection_id WHERE i.initial=1;

WITH repeaters AS (
 SELECT est_id FROM inspections WHERE initial=1 AND score>=28 GROUP BY est_id HAVING COUNT(*)>=2
)
SELECT e.borough,COUNT(*) AS n FROM repeaters r INNER JOIN establishments e ON e.est_id=r.est_id
GROUP BY e.borough ORDER BY e.borough;

WITH poor AS (SELECT est_id,COUNT(*) AS n FROM inspections WHERE initial=1 AND score>=28 GROUP BY est_id),
watch AS (SELECT est_id,n FROM poor WHERE n>=2)
SELECT e.name,e.borough,w.n FROM watch w INNER JOIN establishments e ON e.est_id=w.est_id
ORDER BY w.n DESC,e.est_id LIMIT 10;

WITH averages AS (
 SELECT e.borough,i.est_id,AVG(i.score) AS mean_score,COUNT(*) AS n
 FROM inspections i INNER JOIN establishments e ON e.est_id=i.est_id
 WHERE i.initial=1 AND i.score IS NOT NULL GROUP BY e.borough,i.est_id HAVING COUNT(*)>=3
), ranked AS (
 SELECT averages.*, ROW_NUMBER() OVER(PARTITION BY borough ORDER BY mean_score DESC,est_id) AS position_no FROM averages
)
SELECT borough,est_id,ROUND(mean_score,2) AS mean_score,n,position_no FROM ranked WHERE position_no<=2
ORDER BY borough,position_no;

SELECT inspection_id,score,RANK() OVER(ORDER BY score DESC) AS ordinary_rank,
DENSE_RANK() OVER(ORDER BY score DESC) AS dense_position FROM inspections
WHERE initial=1 AND score IS NOT NULL ORDER BY score DESC,inspection_id LIMIT 15;

WITH ranked AS (
 SELECT score,NTILE(5) OVER(ORDER BY score,inspection_id) AS tile FROM inspections WHERE initial=1 AND score IS NOT NULL
)
SELECT tile,COUNT(*) AS n,ROUND(AVG(score),2) AS mean_score FROM ranked GROUP BY tile ORDER BY tile;

WITH daily AS (SELECT visit_day, SUM(closed) AS n FROM inspections GROUP BY visit_day)
SELECT visit_day,n,SUM(n) OVER(ORDER BY visit_day ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS running_total
FROM daily ORDER BY visit_day DESC LIMIT 10;

WITH history AS (
 SELECT est_id,inspection_id,score,LAG(score) OVER(PARTITION BY est_id ORDER BY visit_day,inspection_id) AS prior
 FROM inspections
)
SELECT est_id,inspection_id,score,prior,score-prior AS change_points FROM history
WHERE prior IS NOT NULL AND score IS NOT NULL ORDER BY change_points DESC,inspection_id LIMIT 10;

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

SELECT COUNT(*) AS n,COUNT(score) AS scored,AVG(score) AS mean_score,
SUM(CASE WHEN score>=28 THEN 1 ELSE 0 END) AS c_visits FROM inspections WHERE initial=1;
