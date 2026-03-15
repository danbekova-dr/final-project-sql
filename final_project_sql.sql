create database customer_transactions;
update customer set Gender = null where Gender = '';
update customer set Age = null where Age = '';
alter table customer modify age int null;

select * from customer;

create table transactions
(date_new date,
id_check int,
Id_client int,
Count_products decimal(10,3),
Sum_payment decimal(10,2));

load data infile "C:\\ProgramData\\MySQL\\MySQL Server 8.0\\Uploads\\transactions_final.csv"
into table Transactions
fields terminated by ','
lines terminated by '\n'
ignore 1 rows;

show variables like 'secure_file_priv';

WITH monthly_client AS (
SELECT
	Id_client,
	DATE_FORMAT(date_new, '%Y-%m') AS ym,
	COUNT(DISTINCT id_check) AS operations_cnt,
	SUM(Sum_payment) AS month_sum
	FROM transactions
	WHERE date_new >= '2015-06-01'
	AND date_new < '2016-06-01'
	GROUP BY Id_client, DATE_FORMAT(date_new, '%Y-%m')
),
continuous_clients AS (
SELECT
	Id_client
	FROM monthly_client
	GROUP BY Id_client
	HAVING COUNT(DISTINCT ym) = 12
),
client_year_stats AS (
	SELECT
	t.Id_client,
COUNT(DISTINCT t.id_check) AS total_operations,
ROUND(SUM(t.Sum_payment), 2) AS total_sum_period,
ROUND(SUM(t.Sum_payment) / COUNT(DISTINCT t.id_check), 2) AS avg_check_period,
ROUND(SUM(t.Sum_payment) / 12, 2) AS avg_monthly_sum
FROM transactions t
INNER JOIN continuous_clients cc
ON t.Id_client = cc.Id_client
WHERE t.date_new >= '2015-06-01'
AND t.date_new < '2016-06-01'
GROUP BY t.Id_client
)
SELECT
Id_client,
total_operations,
total_sum_period,
avg_check_period,
avg_monthly_sum
FROM client_year_stats
ORDER BY Id_client;

WITH monthly_client AS (
SELECT
Id_client,
DATE_FORMAT(date_new, '%Y-%m') AS ym,
COUNT(DISTINCT id_check) AS operations_cnt,
ROUND(SUM(Sum_payment), 2) AS month_sum,
ROUND(SUM(Sum_payment) / COUNT(DISTINCT id_check), 2) AS avg_check_month
FROM transactions
WHERE date_new >= '2015-06-01'
AND date_new < '2016-06-01'
GROUP BY Id_client, DATE_FORMAT(date_new, '%Y-%m')
),
continuous_clients AS (
SELECT
Id_client
FROM monthly_client
GROUP BY Id_client
HAVING COUNT(DISTINCT ym) = 12
)
SELECT
mc.Id_client,
mc.ym,
mc.operations_cnt,
mc.month_sum,
mc.avg_check_month
FROM monthly_client mc
INNER JOIN continuous_clients cc
ON mc.Id_client = cc.id_client
ORDER BY mc.Id_client, mc.ym;


SELECT
DATE_FORMAT(date_new, '%Y-%m') AS ym,
ROUND(AVG(Sum_payment), 2) AS avg_check_amount
FROM transactions
WHERE date_new >= '2015-06-01'
AND date_new < '2016-06-01'
GROUP BY DATE_FORMAT(date_new, '%Y-%m')
ORDER BY ym;

SELECT
DATE_FORMAT(date_new, '%Y-%m') AS ym,
COUNT(DISTINCT id_check) AS operations_cnt
FROM transactions
WHERE date_new >= '2015-06-01'
AND date_new < '2016-06-01'
GROUP BY DATE_FORMAT(date_new, '%Y-%m')
ORDER BY ym;

WITH monthly_client_ops AS (
SELECT
DATE_FORMAT(date_new, '%Y-%m') AS ym,
Id_client,
COUNT(DISTINCT id_check) AS ops_cnt
FROM transactions
WHERE date_new >= '2015-06-01'
AND date_new < '2016-06-01'
GROUP BY DATE_FORMAT(date_new, '%Y-%m'), id_client
)
SELECT
ym,
ROUND(AVG(ops_cnt), 2) AS avg_operations_per_client
FROM monthly_client_ops
GROUP BY ym
ORDER BY ym;


SELECT
DATE_FORMAT(date_new, '%Y-%m') AS ym,
COUNT(DISTINCT Id_client) AS active_clients
FROM transactions
WHERE date_new >= '2015-06-01'
AND date_new < '2016-06-01'
GROUP BY DATE_FORMAT(date_new, '%Y-%m')
ORDER BY ym;


SELECT
ROUND(AVG(active_clients), 2) AS avg_active_clients_per_month
FROM (
SELECT
DATE_FORMAT(date_new, '%Y-%m') AS ym,
COUNT(DISTINCT Id_client) AS active_clients
FROM transactions
WHERE date_new >= '2015-06-01'
AND date_new < '2016-06-01'
GROUP BY DATE_FORMAT(date_new, '%Y-%m')
) t;

WITH monthly_stats AS (
SELECT
DATE_FORMAT(date_new, '%Y-%m') AS ym,
COUNT(DISTINCT id_check) AS operations_cnt,
SUM(Sum_payment) AS month_sum
FROM transactions
WHERE date_new >= '2015-06-01'
AND date_new < '2016-06-01'
GROUP BY DATE_FORMAT(date_new, '%Y-%m')
),
year_totals AS (
SELECT
COUNT(DISTINCT id_check) AS total_operations_year,
SUM(Sum_payment) AS total_sum_year
FROM transactions
WHERE date_new >= '2015-06-01'
AND date_new < '2016-06-01'
)
SELECT
ms.ym,
ms.operations_cnt,
ROUND(ms.month_sum, 2) AS month_sum,
ROUND(ms.operations_cnt * 100.0 / yt.total_operations_year, 2) AS operations_share_pct,
ROUND(ms.month_sum * 100.0 / yt.total_sum_year, 2) AS sum_share_pct
FROM monthly_stats ms
CROSS JOIN year_totals yt
ORDER BY ms.ym;

WITH base AS (
SELECT
DATE_FORMAT(t.date_new, '%Y-%m') AS ym,
CASE
WHEN UPPER(TRIM(c.Gender)) = 'M' THEN 'M'
WHEN UPPER(TRIM(c.Gender)) = 'F' THEN 'F'
ELSE 'NA'
END AS gender_group,
t.Id_client,
t.Sum_payment
FROM transactions t
LEFT JOIN customer c
ON t.Id_client = c.Id_client
),
gender_month AS (
SELECT
ym,
gender_group,
COUNT(DISTINCT Id_client) AS clients_cnt,
SUM(Sum_payment) AS gender_sum
FROM base
GROUP BY ym, gender_group
),
month_total AS (
SELECT
ym,
SUM(gender_sum) AS total_month_sum
FROM gender_month
GROUP BY ym
)
SELECT
gm.ym,
gm.gender_group,
gm.clients_cnt,
ROUND(gm.gender_sum, 2) AS gender_sum,
ROUND(gm.gender_sum / mt.total_month_sum * 100, 2) AS spend_share_percent
FROM gender_month gm
JOIN month_total mt
ON gm.ym = mt.ym
ORDER BY gm.ym, gm.gender_group;


SELECT
CASE
WHEN c.age IS NULL THEN 'NA'
WHEN c.age BETWEEN 0 AND 9 THEN '0-9'
WHEN c.age BETWEEN 10 AND 19 THEN '10-19'
WHEN c.age BETWEEN 20 AND 29 THEN '20-29'
WHEN c.age BETWEEN 30 AND 39 THEN '30-39'
WHEN c.age BETWEEN 40 AND 49 THEN '40-49'
WHEN c.age BETWEEN 50 AND 59 THEN '50-59'
WHEN c.age BETWEEN 60 AND 69 THEN '60-69'
WHEN c.age BETWEEN 70 AND 79 THEN '70-79'
WHEN c.age BETWEEN 80 AND 89 THEN '80-89'
ELSE '90+'
END AS age_group,
ROUND(SUM(t.Sum_payment), 2) AS total_sum_period,
COUNT(DISTINCT t.id_check) AS total_operations_period
FROM transactions t
LEFT JOIN customer c
ON t.Id_client = c.`Id_client`
WHERE t.date_new >= '2015-06-01'
AND t.date_new < '2016-06-01'
GROUP BY age_group
ORDER BY age_group;

