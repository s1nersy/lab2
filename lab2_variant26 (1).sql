-- 1. Вывести трек-номера для всех отправлений, где сумма марок не совпадает с итоговой стоимостью отправки.
Select Distinct c.tracking_number
From correspondence As c
Join correspondence_receipt As r
  On r.tracking_number = c.tracking_number
Where c.stamp_amount <> r.total_shipping_cost
Order By c.tracking_number;


-- 2. Вывести информацию о корреспонденции, отправленной за предыдущие 30 дней.
Select c.tracking_number,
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
From correspondence As c
Join correspondence_receipt As r
  On r.tracking_number = c.tracking_number
Where r.dispatched_at >= CURRENT_TIMESTAMP - Interval '30 days'
  And r.dispatched_at <= CURRENT_TIMESTAMP
Order By r.dispatched_at Desc;


-- 3. Создать таблицу, содержащую данные 1 запроса с указанием информации о приеме и отправке корреспонденции.
Drop Table If Exists lab2_selected_mail;

Select c.tracking_number,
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
Into lab2_selected_mail
From correspondence As c
Join correspondence_receipt As r
  On r.tracking_number = c.tracking_number
Where c.stamp_amount <> r.total_shipping_cost;

Select * From lab2_selected_mail Order By tracking_number;


-- 4. Добавить в созданную таблицу все посылки, которые находились на каком-либо отделении больше недели.
Insert Into lab2_selected_mail (
    tracking_number, correspondence_type_id, weight_g,
    length_cm, width_cm, height_cm, sender_id, stamp_amount,
    post_office_id, accepted_at, declared_value,
    total_shipping_cost, paid, dispatched_at
)
Select c.tracking_number, c.correspondence_type_id, c.weight_g,
       c.length_cm, c.width_cm, c.height_cm, c.sender_id, c.stamp_amount,
       r.post_office_id, r.accepted_at, r.declared_value,
       r.total_shipping_cost, r.paid, r.dispatched_at
From correspondence As c
Join correspondence_receipt As r
  On r.tracking_number = c.tracking_number
Where c.correspondence_type_id = 2
  And r.dispatched_at > r.accepted_at + Interval '7 days'
  And Not Exists (
      Select 1
      From lab2_selected_mail As n
      Where n.post_office_id = r.post_office_id
        And n.tracking_number = r.tracking_number
        And n.accepted_at = r.accepted_at
  );

Select * From lab2_selected_mail Order By tracking_number;


-- 5. В созданной таблице убрать отметку об оплате для всех посылок, если для оплаты итоговой стоимости требуется сдача с купюр номиналом 50, 100 и 200 рублей.
Update lab2_selected_mail
Set paid = False
Where correspondence_type_id = 2
  And Mod(total_shipping_cost, 50) <> 0
  And paid = True;

Select tracking_number, correspondence_type_id, total_shipping_cost, paid
From lab2_selected_mail
Order By tracking_number;


-- 6. Удалить из созданной таблицы все трек-номера, в записи которых все цифры одинаковые.
Delete From lab2_selected_mail
Where tracking_number::Text = Repeat(
    Left(tracking_number::Text, 1),
    Length(tracking_number::Text)
);

Select * From lab2_selected_mail Order By tracking_number;


-- 7. Посчитать количество почтовых отделений, на которых была произведена оплата для каждого трек-номера отправленной корреспонденции.
Select c.tracking_number,
       Count(Distinct r.post_office_id)
         Filter (Where r.paid = True) As paid_post_office_count
From correspondence As c
Join correspondence_receipt As sent
  On sent.tracking_number = c.tracking_number
 And sent.dispatched_at Is Not Null
Left Join correspondence_receipt As r
  On r.tracking_number = c.tracking_number
Group By c.tracking_number
Order By c.tracking_number;
