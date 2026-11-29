-- 03_delivery_vs_review.sql
-- Question: do late deliveries receive lower review scores?
--
-- Data checks done before this analysis:
--   * 99,224 reviews for 98,673 orders; 547 orders have more than one review
--     -> scores are averaged per order before joining, to avoid double counting
--   * 8 'delivered' orders have no delivery date -> excluded
--   * Orders without a review are not included in this analysis
--   * order_estimated_delivery_date has no time component (always 00:00:00),
--     while order_delivered_customer_date has a real time. Comparing raw
--     timestamps wrongly flagged 1,292 same-day deliveries as "late".
--     -> lateness is therefore compared by DATE only.
--
-- Definition: an order is "late" when the actual delivery DATE is later than
-- the estimated delivery DATE.

-- Part 1: on-time vs late (date-based definition)
-- Run this to confirm the overall on-time vs late comparison.
WITH review_per_order AS (
    SELECT order_id,
           AVG(review_score) AS skor
    FROM olist_order_reviews_dataset
    GROUP BY order_id
)
SELECT
    CASE
        WHEN date(o.order_delivered_customer_date) > date(o.order_estimated_delivery_date)
        THEN 'terlambat'
        ELSE 'tepat waktu'
    END AS status_pengiriman,
    COUNT(*) AS jumlah_pesanan,
    ROUND(AVG(r.skor), 2) AS rata_skor_review
FROM olist_orders_dataset o
JOIN review_per_order r ON o.order_id = r.order_id
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL
  AND o.order_delivered_customer_date <> ''
GROUP BY status_pengiriman;

-- Part 2: does the score keep dropping as delays get longer?
-- Result (95,824 orders analyzed):
--   1. tepat waktu              89,443 orders   avg score 4.29
--   2. telat 1-3 hari            1,852 orders   avg score 3.29
--   3. telat 4-7 hari            1,748 orders   avg score 2.11
--   4. telat lebih dari 7 hari   2,781 orders   avg score 1.70
WITH review_per_order AS (
    SELECT order_id,
           AVG(review_score) AS skor
    FROM olist_order_reviews_dataset
    GROUP BY order_id
),
pengiriman AS (
    SELECT o.order_id,
           julianday(date(o.order_delivered_customer_date))
           - julianday(date(o.order_estimated_delivery_date)) AS selisih_hari
    FROM olist_orders_dataset o
    WHERE o.order_status = 'delivered'
      AND o.order_delivered_customer_date IS NOT NULL
      AND o.order_delivered_customer_date <> ''
)
SELECT
    CASE
        WHEN p.selisih_hari <= 0 THEN '1. tepat waktu'
        WHEN p.selisih_hari <= 3 THEN '2. telat 1-3 hari'
        WHEN p.selisih_hari <= 7 THEN '3. telat 4-7 hari'
        ELSE '4. telat lebih dari 7 hari'
    END AS kategori,
    COUNT(*) AS jumlah_pesanan,
    ROUND(AVG(r.skor), 2) AS rata_skor_review
FROM pengiriman p
JOIN review_per_order r ON p.order_id = r.order_id
GROUP BY kategori
ORDER BY kategori;
