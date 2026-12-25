-- Маркетплейс «ВсёТут»: аналитические запросы на основе витрины.
-- Предварительно выполните 02_create_user_features.sql.

/* 1. Сегментация пользователей по количеству заказов.
 * Метрики: число пользователей, среднее число заказов и средний чек.
 */

SELECT
    CASE
        WHEN total_orders = 1
         THEN '1 заказ'
        WHEN total_orders BETWEEN 2 AND 5
         THEN '2-5 заказов'
        WHEN total_orders BETWEEN 6 AND 10
         THEN '6-10 заказов'
        WHEN total_orders >= 11
         THEN '11 и более заказов'
    END AS order_segment,
    count(user_id) AS total_users,
    round(avg(total_orders), 2) AS avg_total_orders,
    round(COALESCE(sum(total_order_costs) / NULLIF(sum(total_orders) - sum(num_canceled_orders), 0), 0), 2) AS avg_order_cost
FROM ds_ecom.product_user_features
GROUP BY order_segment
ORDER BY min(total_orders);

/* Подавляющее большинство пользователей (60468) совершили только 1 заказ, и количество пользователей в сегменте уменьшается с ростом числа заказов (вплоть до 1 клиента на сегмент с 11+ заказами).
 * Это может говорить об успешном привлечении маркетплейсом новых клиентов, но сложностях с их удержанием.
 * Средний чек также убывает при увеличении числа заказов (от 3324.08 до 1244.80 руб.), что может быть связано с покупкой более дешевых товаров или использованием скидок/промокодов постоянными покупателями.
*/


/* 2. Ранжирование пользователей с тремя и более заказами по среднему чеку.
 * Топ-15 пользователей.
 */

SELECT
    user_id,
    avg_order_cost
FROM ds_ecom.product_user_features
WHERE total_orders >= 3
ORDER BY avg_order_cost DESC
LIMIT 15;

/* Топ-15 среди пользователей с 3+ заказами имеют средний чек от 5526.67 до 14716.67 руб., что заметно больше среднего чека для всех пользователей.
 * Это говорит о наличии клиентов, которые совершают регулярные покупки с высоким чеком.
 * Такие клиенты являются ценными для бизнеса, и возможно изучение их поведения поможет при разработке стратегий по удержанию пользователей.
*/


/* 3. Сравнение регионов по числу клиентов и заказов, среднему чеку,
 * долям заказов в рассрочку и с промокодами, доле клиентов с отменами.
 */

SELECT
    region,
    count(user_id) AS total_users,
    sum(total_orders) AS total_orders,
    round(COALESCE(sum(total_order_costs) / NULLIF(sum(total_orders) - sum(num_canceled_orders), 0), 0), 2) AS avg_order_cost,
    round(sum(num_installment_orders)::numeric / sum(total_orders), 4) AS installments_to_total,
    round(sum(num_orders_with_promo)::numeric / sum(total_orders), 4) AS promo_to_total,
    round(sum(used_cancel)::numeric / count(user_id), 4) AS used_cancel_to_total
FROM ds_ecom.product_user_features
GROUP BY region;

/* Москва явно лидирует по общему количеству клиентов (39386) и заказов (40747), что превосходит показатели Санкт-Петербурга и Новосибирской области более чем в 3 раза.
 * Однако Санкт-Петербург незначительно опережает другие регионы по среднему чеку (3612.08 руб.) и доле рассрочек (54.66%).
 * Доля заказов с промокодами мала во всех регионах (3.68-4.16%), что говорит о редком использовании промокодов клиентами.
 * Доля пользователей, отменивших хотя бы один заказ, минимальна (0.43-0.63%), что может служить показателем высокого качества сервиса.
*/


/* 4. Активность пользователей по месяцу первого заказа в 2023 году.
 * Метрики: число клиентов и заказов, средний чек, рейтинг, доля клиентов
 * с оплатой переводом и средняя продолжительность активности.
 */

SELECT
    EXTRACT(MONTH FROM first_order_ts) AS month_segment,
    count(user_id) AS total_users,
    sum(total_orders) AS total_orders,
    round(COALESCE(sum(total_order_costs) / NULLIF(sum(total_orders) - sum(num_canceled_orders), 0), 0), 2) AS avg_order_cost,
    COALESCE(sum(avg_order_rating * num_orders_with_rating) / NULLIF(sum(num_orders_with_rating), 0), 0) AS avg_order_rating,
    round(sum(used_money_transfer)::numeric / count(user_id), 4) AS used_money_transfer_to_total,
    avg(lifetime) AS avg_lifetime
FROM ds_ecom.product_user_features
WHERE EXTRACT(YEAR FROM first_order_ts) = 2023
GROUP BY month_segment
ORDER BY month_segment;

/* Пик первых заказов приходится на ноябрь (4703 клиента), возможно, это связано с распродажами в "черную пятницу",
 * также высокие показатели в декабре (3589 клиентов), что может быть связано с подготовкой к новогодним праздникам.
 * В общем и целом количество клиентов заметно увеличивается к концу года с 465 в январе, что может быть связано как с сезонными факторами, так и с ростом популярности платформы.
 * Средний чек остается относительно стабильным на протяжении всего года (2574-3280 руб.), с минимальными значениями в феврале и максимальными - в сентябре-октябре.
 * Рейтинг стабильно высокий (4.0-4.3), минимальные значения в ноябре (4.01) и декабре (4.08) - вероятно, связано с повышенной нагрузкой в период распродаж.
 * Доля оплат переводом также стабильна (19-22%).
 * Средняя продолжительность активности новых покупателей снижается с 12.8 дней в январе до 2 дней в декабре.
 */
