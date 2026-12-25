-- Маркетплейс «ВсёТут»: исследование исходных данных.
-- PostgreSQL, схема ds_ecom.

-- Первичные и внешние ключи таблиц исходной схемы.
SELECT table_name, column_name, constraint_name
FROM information_schema.key_column_usage
WHERE table_schema = 'ds_ecom';

-- Просмотр содержимого и объёмов исходных таблиц.
SELECT *, count(*) OVER ()
FROM ds_ecom.orders;
SELECT *, count(*) OVER ()
FROM ds_ecom.users;
SELECT *, count(*) OVER ()
FROM ds_ecom.order_payments
ORDER BY order_id;
SELECT *, count(*) OVER ()
FROM ds_ecom.order_items;
SELECT *, count(*) OVER (), avg(review_score) OVER ()
FROM ds_ecom.order_reviews;

-- Проверка уникальности идентификаторов и составных ключей.
SELECT count(DISTINCT buyer_id) AS dist, count(*)
FROM ds_ecom.users;
SELECT count(DISTINCT user_id) AS dist, count(*)
FROM ds_ecom.users;
SELECT count(DISTINCT order_id) AS dist, count(*)
FROM ds_ecom.orders;
SELECT count(DISTINCT review_id), count(*)
FROM ds_ecom.order_reviews;
SELECT
    order_id,
    payment_sequential,
    COUNT(*) AS cnt
FROM ds_ecom.order_payments
GROUP BY order_id, payment_sequential
HAVING COUNT(*) > 1
ORDER BY cnt DESC;
SELECT
    order_id,
    order_item_id,
    COUNT(*) AS cnt
FROM ds_ecom.order_items
GROUP BY order_id, order_item_id
HAVING COUNT(*) > 1
ORDER BY cnt DESC;
SELECT count(DISTINCT product_id)
FROM ds_ecom.order_items;
-- Проверка пропусков.
SELECT *
FROM ds_ecom.users
WHERE user_id IS NULL
    OR zip_code_prefix IS NULL
    OR region IS NULL;
SELECT
    count(*) FILTER (WHERE buyer_id IS NULL) AS buyer_id,
    count(*) FILTER (WHERE order_status IS NULL) AS order_status,
    count(*) FILTER (WHERE order_purchase_ts IS NULL) AS order_purchase_ts,
    count(*) FILTER (WHERE order_approved_at IS NULL) AS order_approved_at,
    count(*) FILTER (WHERE order_delivered_carrier_ts IS NULL) AS order_delivered_carrier_ts,
    count(*) FILTER (WHERE order_delivered_ts IS NULL) AS order_delivered_ts,
    count(*) FILTER (WHERE order_estimated_delivery_dt IS NULL) AS order_estimated_delivery_dt
FROM ds_ecom.orders;
SELECT *
FROM ds_ecom.order_reviews
WHERE order_id IS NULL
    OR review_score IS NULL
    OR review_creation_date IS NULL
    OR review_answer_timestamp IS NULL
    OR review_id IS NULL;
SELECT *
FROM ds_ecom.order_payments
WHERE order_id IS NULL
    OR payment_sequential IS NULL
    OR payment_type IS NULL
    OR payment_installments IS NULL;
SELECT *
FROM ds_ecom.order_items
WHERE order_id IS NULL
    OR order_item_id IS NULL
    OR product_id IS NULL
    OR seller_id IS NULL
    OR shipping_limit_date IS NULL
    OR price IS NULL
    OR delivery_cost IS NULL;
-- Проверка значений категориальных признаков.
SELECT region
FROM ds_ecom.users u
GROUP BY region
ORDER BY region;
SELECT payment_type
FROM ds_ecom.order_payments op
GROUP BY payment_type;
SELECT order_status
FROM ds_ecom.orders o
GROUP BY order_status;

-- Распределение заказов по регионам и статусам.
SELECT region, count(*) AS c
FROM ds_ecom.users
JOIN ds_ecom.orders USING (buyer_id)
GROUP BY region
ORDER BY c DESC;
SELECT order_status, count(*)
FROM ds_ecom.orders o
WHERE order_status IN ('Доставлено', 'Отменено')
GROUP BY order_status;

-- Описательная статистика стоимости заказа с учётом доставки.
WITH amounts AS (
    SELECT sum(price) + sum(delivery_cost) AS s
    FROM ds_ecom.order_items
    GROUP BY order_id)
SELECT
    sum(s),
    min(s),
    max(s),
    PERCENTILE_DISC(0.5) WITHIN GROUP (ORDER BY s) AS med,
    avg(s),
    stddev(s),
    max(s) - min(s) AS RANGE,
    (SELECT s
    FROM amounts
    GROUP BY s
    ORDER BY count(*) DESC
    LIMIT 1) AS mode
FROM amounts;

-- Распределение заказов по месяцам.
SELECT date_trunc('month', order_purchase_ts) AS mon, count(*)
FROM ds_ecom.orders
GROUP BY mon
ORDER BY mon;
