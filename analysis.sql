PRAGMA temp_store=MEMORY;
CREATE TABLE events AS
SELECT *,datetime(created_at,case when created_at like '%Z' then '+330 minutes' else '+0 minutes' end) ist
FROM orders WHERE rowid IN (SELECT min(rowid) FROM orders GROUP BY order_id);
CREATE UNIQUE INDEX event_key ON events(order_id);
CREATE TABLE clean AS
SELECT o.order_id,o.customer_id,o.store_id,s.city,o.ist,date(o.ist) dt,
cast(strftime('%H',o.ist) as integer) hr,o.gmv,o.discount,o.delivery_fee,
o.delivered_minutes<=o.promised_minutes timely,-coalesce(r.gmv,0) refund
FROM events o JOIN stores s USING(store_id)
LEFT JOIN events r ON r.order_id=o.order_id||'-R' AND r.status='REFUNDED'
WHERE o.status='DELIVERED' AND o.is_test='False';
CREATE TABLE launch AS
SELECT *,case when hr<4 then 'Night' else 'Day' end period,
margin*(gmv-discount)+delivery_fee-rider_cost_per_order-pack variable_cm
FROM clean JOIN cost_rider_by_hour ON hr=hour CROSS JOIN costs WHERE dt>='2026-09-28';
CREATE TABLE schedule AS
WITH RECURSIVE dates(d) AS (SELECT '2026-09-28' UNION ALL SELECT date(d,'+1 day') FROM dates WHERE d<(SELECT max(dt) FROM launch))
SELECT s.city,s.store_id,d,night_cost,coalesce(n,0) n FROM stores s CROSS JOIN dates CROSS JOIN costs
LEFT JOIN (SELECT store_id,dt,count(*) n FROM launch WHERE hr<4 GROUP BY 1,2) x ON s.store_id=x.store_id AND d=x.dt
WHERE night_enabled='True';
CREATE TABLE economics AS
SELECT city,period,count(*) n,sum(gmv) sales,sum(refund) refunds,sum(timely) timely,sum(variable_cm) pre,
case when period='Night' then (SELECT sum(night_cost) FROM schedule s WHERE s.city=l.city) else 0 end fixed
FROM launch l GROUP BY city,period;
CREATE TABLE users AS
SELECT a.customer_id,experiment_group,count(l.order_id) orders_night,coalesce(sum(variable_cm),0) contribution
FROM experiment_assignment a LEFT JOIN launch l ON a.customer_id=l.customer_id AND l.hr<4 GROUP BY 1,2;
-- Q1 Clean delivered orders
SELECT count(*) delivered FROM clean;
-- Q2 Ranked net GMV (INR)
SELECT city,round(sum(gmv-refund),2) net_gmv FROM launch GROUP BY city ORDER BY net_gmv DESC;
-- Q3 Night share (%)
SELECT round(100.0*avg(hr<4),4) pct FROM launch;
-- Q4 Average GMV (INR)
SELECT period,round(avg(gmv),2) aov FROM launch GROUP BY period;
-- Q5 On time (%)
SELECT period,round(100.0*avg(timely),4) pct FROM launch GROUP BY period;
-- Q6 Contribution per order (INR)
SELECT period,round(sum(pre-fixed)/sum(n),2) cm FROM economics GROUP BY period;
-- Q7 Lowest night contribution per order (INR)
SELECT city,round((pre-fixed)/n,2) cm FROM economics WHERE period='Night' ORDER BY cm LIMIT 1;
-- Q8 Repeat night customers (%)
SELECT round(100.0*avg(n>=2),4) pct,sum(n>=2) repeaters,count(*) buyers FROM (SELECT customer_id,count(*) n FROM launch WHERE hr<4 GROUP BY customer_id);
-- Q9 Refunded GMV (%)
SELECT period,round(100.0*sum(refund)/sum(gmv),4) pct FROM launch GROUP BY period;
-- Q10 Duplicate rows
SELECT count(*)-count(distinct order_id) removed FROM orders;
-- Q11 Raw UTC rows
SELECT count(*) utc FROM orders WHERE created_at LIKE '%Z';
-- Q12 Night orders per assigned user and lift
WITH rates AS (SELECT avg(orders_night) FILTER(WHERE experiment_group='free_delivery') f,avg(orders_night) FILTER(WHERE experiment_group='control') c FROM users)
SELECT round(f,6) free,round(c,6) control,round(100*(f/c-1),4) lift_pct FROM rates;
