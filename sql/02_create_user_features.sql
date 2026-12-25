-- Маркетплейс «ВсёТут»: создание аналитической витрины пользователей.
-- В витрину входят пользователи трёх наиболее активных регионов;
-- учитываются доставленные и отменённые заказы.

CREATE TABLE ds_ecom.product_user_features AS
WITH order_rating AS (
    SELECT
        o.order_id,
        o.order_status,
        o.order_purchase_ts,
        o.buyer_id,
        avg(CASE WHEN r.review_score >= 10 THEN r.review_score / 10 ELSE r.review_score END) AS order_rating
    FROM ds_ecom.orders o
    LEFT JOIN ds_ecom.order_reviews r USING (order_id)
    WHERE o.order_status IN ('Доставлено', 'Отменено')
    GROUP BY o.order_id
),
order_cost AS (
    SELECT
        o.order_id,
        sum(oi.price + oi.delivery_cost) AS order_cost
    FROM ds_ecom.orders o
    LEFT JOIN ds_ecom.order_items oi USING (order_id)
    WHERE o.order_status = 'Доставлено'
    GROUP BY o.order_id
),
order_payment AS (
    SELECT
        op.order_id,
        max(CASE WHEN op.payment_installments > 1 THEN 1 ELSE 0 END) AS is_installment,
        max(CASE WHEN op.payment_type = 'промокод' THEN 1 ELSE 0 END) AS has_promo,
        max(CASE WHEN op.payment_sequential = (
            SELECT MIN(payment_sequential)
            FROM ds_ecom.order_payments op2
            WHERE op2.order_id = op.order_id
        ) THEN op.payment_type END) AS first_payment
    FROM ds_ecom.order_payments op
    GROUP BY op.order_id
),
order_info AS (
    SELECT
        r.order_id,
        r.order_status,
        r.order_purchase_ts,
        r.buyer_id,
        r.order_rating,
        oc.order_cost,
        op.is_installment,
        op.has_promo,
        op.first_payment
    FROM order_rating r
    LEFT JOIN order_cost oc USING (order_id)
    LEFT JOIN order_payment op USING (order_id)
)
SELECT
    u.user_id,
    u.region,
    min(oi.order_purchase_ts) AS first_order_ts,
    max(oi.order_purchase_ts) AS last_order_ts,
    max(oi.order_purchase_ts) - min(oi.order_purchase_ts) AS lifetime,
    count(oi.order_id) AS total_orders,
    avg(oi.order_rating) AS avg_order_rating,
    count(oi.order_rating) AS num_orders_with_rating,
    count(oi.order_id) FILTER (WHERE oi.order_status = 'Отменено') AS num_canceled_orders,
    round(count(oi.order_id) FILTER (WHERE oi.order_status = 'Отменено')::numeric / count(oi.order_id), 4) AS canceled_orders_ratio,
    sum(oi.order_cost) AS total_order_costs,
    round(avg(oi.order_cost), 2) AS avg_order_cost,
    sum(oi.is_installment) AS num_installment_orders,
    sum(oi.has_promo) AS num_orders_with_promo,
    max(CASE WHEN oi.first_payment = 'денежный перевод' THEN 1 ELSE 0 END) AS used_money_transfer,
    max(oi.is_installment) AS used_installments,
    CASE WHEN count(oi.order_id) FILTER (WHERE oi.order_status = 'Отменено') > 0 THEN 1 ELSE 0 END AS used_cancel
FROM ds_ecom.users u
JOIN order_info oi USING (buyer_id)
WHERE u.region IN (
    SELECT u1.region
    FROM ds_ecom.users u1
    JOIN ds_ecom.orders o1 USING (buyer_id)
    WHERE o1.order_status IN ('Доставлено', 'Отменено')
    GROUP BY u1.region
    ORDER BY count(*) DESC
    LIMIT 3)
GROUP BY u.user_id, u.region;
