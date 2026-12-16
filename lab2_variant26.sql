-- Лабораторная работа №2. Вариант 26. База: lab1_variant26.
-- Запускать в Query Tool после создания и заполнения таблиц lab1.
-- Условный код вида «посылка» в учебных данных lab1: 2.

-- 1. Вывести трек-номера для всех отправлений, где сумма марок не совпадает с итоговой стоимостью отправки.
SELECT DISTINCT c.tracking_number
FROM correspondence AS c
JOIN correspondence_receipt AS r
  ON r.tracking_number = c.tracking_number
WHERE c.stamp_amount <> r.total_shipping_cost
ORDER BY c.tracking_number;


-- 2. Вывести информацию о корреспонденции, отправленной за предыдущие 30 дней.
SELECT c.tracking_number,
       c.correspondence_type_id,
       c.weight_g,
       c.length_cm,
       c.width_cm,
       c.height_cm,
       c.sender_id,
       c.stamp_amount,
       r.post_office_id,
       r.accepted_at,
       r.declared_value,
       r.total_shipping_cost,
       r.paid,
       r.dispatched_at
FROM correspondence AS c
JOIN correspondence_receipt AS r
  ON r.tracking_number = c.tracking_number
WHERE r.dispatched_at >= CURRENT_TIMESTAMP - INTERVAL '30 days'
  AND r.dispatched_at <= CURRENT_TIMESTAMP
ORDER BY r.dispatched_at DESC;


-- 3. Создать таблицу, содержащую данные 1 запроса с указанием информации о приеме и отправке корреспонденции.
DROP TABLE IF EXISTS lab2_selected_mail;

SELECT c.tracking_number,
       c.correspondence_type_id,
       c.weight_g,
       c.length_cm,
       c.width_cm,
       c.height_cm,
       c.sender_id,
       c.stamp_amount,
       r.post_office_id,
       r.accepted_at,
       r.declared_value,
       r.total_shipping_cost,
       r.paid,
       r.dispatched_at
INTO lab2_selected_mail
FROM correspondence AS c
JOIN correspondence_receipt AS r
  ON r.tracking_number = c.tracking_number
WHERE c.stamp_amount <> r.total_shipping_cost;

ALTER TABLE lab2_selected_mail
  ADD CONSTRAINT lab2_selected_mail_pk
  PRIMARY KEY (post_office_id, tracking_number, accepted_at);

SELECT * FROM lab2_selected_mail ORDER BY tracking_number;


-- 4. Добавить в созданную таблицу все посылки, которые находились на каком-либо отделении больше недели.
INSERT INTO lab2_selected_mail (
    tracking_number, correspondence_type_id, weight_g,
    length_cm, width_cm, height_cm, sender_id, stamp_amount,
    post_office_id, accepted_at, declared_value,
    total_shipping_cost, paid, dispatched_at
)
SELECT c.tracking_number, c.correspondence_type_id, c.weight_g,
       c.length_cm, c.width_cm, c.height_cm, c.sender_id, c.stamp_amount,
       r.post_office_id, r.accepted_at, r.declared_value,
       r.total_shipping_cost, r.paid, r.dispatched_at
FROM correspondence AS c
JOIN correspondence_receipt AS r
  ON r.tracking_number = c.tracking_number
WHERE c.correspondence_type_id = 2
  AND r.dispatched_at > r.accepted_at + INTERVAL '7 days'
ON CONFLICT (post_office_id, tracking_number, accepted_at) DO NOTHING;

SELECT * FROM lab2_selected_mail ORDER BY tracking_number;


-- 5. В созданной таблице убрать отметку об оплате для всех посылок, если для оплаты итоговой стоимости требуется сдача с купюр номиналом 50, 100 и 200 рублей.
UPDATE lab2_selected_mail
SET paid = FALSE
WHERE correspondence_type_id = 2
  AND MOD(total_shipping_cost, 50) <> 0
  AND paid = TRUE;

SELECT tracking_number, correspondence_type_id, total_shipping_cost, paid
FROM lab2_selected_mail
ORDER BY tracking_number;


-- 6. Удалить из созданной таблицы все трек-номера, в записи которых все цифры одинаковые.
DELETE FROM lab2_selected_mail
WHERE tracking_number::TEXT = repeat(
    left(tracking_number::TEXT, 1),
    length(tracking_number::TEXT)
);

SELECT * FROM lab2_selected_mail ORDER BY tracking_number;


-- 7. Посчитать количество почтовых отделений, на которых была произведена оплата для каждого трек-номера отправленной корреспонденции.
SELECT c.tracking_number,
       COUNT(DISTINCT r.post_office_id)
         FILTER (WHERE r.paid = TRUE) AS paid_post_office_count
FROM correspondence AS c
JOIN correspondence_receipt AS sent
  ON sent.tracking_number = c.tracking_number
 AND sent.dispatched_at IS NOT NULL
LEFT JOIN correspondence_receipt AS r
  ON r.tracking_number = c.tracking_number
GROUP BY c.tracking_number
ORDER BY c.tracking_number;
