select *
from sales_reciepts;

select *
from customer;

select *
from dates;

select *
from generations;

select *
from pastry_inventory;

select *
from product;

select *
from sales_outlet;

select *
from sales_targets;

select *
from staff;

-- Executive Overview
-- 1. Doanh thu theo ngày
select transaction_date,
sum(line_item_amount) as revenue_by_day
from sales_reciepts
group by transaction_date
order by transaction_date;

-- 2. Tổng đơn hàng theo ngày
select transaction_date,
count(customer_id) as order_by_day
from sales_reciepts
group by transaction_date
order by transaction_date;

-- 3. Tổng số lượng bán
select transaction_date,
sum(quantity) as total_quantity
from sales_reciepts
group by transaction_date
order by transaction_date;

-- 4. Giá trị đơn hàng trung bình
select transaction_date,
sum(line_item_amount) as revenue_by_day,
count(customer_id) as total_orders,
round(sum(line_item_amount)/count(customer_id),2) as avg_order_value
from sales_reciepts
group by transaction_date
order by transaction_date;

-- 5. Tỉ lệ hoàn thành mục tiêu toàn tiệm
with reality as ( 
select sales_outlet_id,
sum(line_item_amount) as revenue_by_outlet
from sales_reciepts
group by sales_outlet_id)

select round(100.0*(sum(r.revenue_by_outlet)/sum(t.total_goal)),2) as target_achievement_rate
from reality r
join sales_targets t
on r.sales_outlet_id = t.sales_outlet_id;


-- Sales & Product Performance
-- 1. top 10 sản phẩm có doanh thu cao nhất & thấp nhất
select p.product_id,
p.product,
round(sum(r.line_item_amount),2) as revenue_by_product
from sales_reciepts r
join product p
on p.product_id = r.product_id
group by p.product_id, p.product
order by sum(r.line_item_amount); -- doanh thu thấp nhất

select p.product_id,
p.product,
round(sum(r.line_item_amount),2) as revenue_by_product
from sales_reciepts r
join product p
on p.product_id = r.product_id
group by p.product_id, p.product
order by sum(r.line_item_amount) desc; -- doanh thu cao nhất

-- 2. Doanh thu theo nhóm
select p.product_group,
round(sum(r.line_item_amount),2) as revenue_by_product
from sales_reciepts r
join product p
on p.product_id = r.product_id
group by p.product_group;

-- 3. So sánh doanh thu sản phẩm có và không có khuyến mãi
-- phân tách rõ các product id có promo và non promo 
with promo_revenue as(
select product_id, 
promo_item_yn,
sum(line_item_amount) as promo_revenue
from sales_reciepts
where promo_item_yn = 'y'
group by product_id, promo_item_yn) ,

non_promo_revenue as (
select product_id,
promo_item_yn,
sum(line_item_amount) as non_promo_revenue
from sales_reciepts
where promo_item_yn = 'n'
group by product_id, promo_item_yn) 

select n.product_id,
p.promo_revenue,
n.non_promo_revenue
from promo_revenue p
full join non_promo_revenue n
on p.product_id = n.product_id;

-- chỉ lấy các product id có cả promo và không promo
with promo_revenue as(
select product_id, 
promo_item_yn,
sum(line_item_amount) as promo_revenue
from sales_reciepts
where promo_item_yn = 'y'
group by product_id, promo_item_yn) ,

non_promo_revenue as (
select product_id,
promo_item_yn,
sum(line_item_amount) as non_promo_revenue
from sales_reciepts
where promo_item_yn = 'n'
group by product_id, promo_item_yn) 

select n.product_id,
round(100.0*sum(p.promo_revenue)/sum(n.non_promo_revenue),2)
from promo_revenue p
full join non_promo_revenue n
on p.product_id = n.product_id
where p.promo_revenue is not null
group by n.product_id;

-- Phân tích Pareto 80/20.
with product_revenue as (
select p.product,
round(sum(r.line_item_amount),2) as revenue_by_product
from sales_reciepts r
join product p
on p.product_id = r.product_id
group by p.product),

product_revenue_pct as (
select product,
revenue_by_product,
sum(revenue_by_product) over () as total_revenue,
round(100.0* revenue_by_product/sum(revenue_by_product) over (),2) as revenue_product_pct
from product_revenue)

select product,
revenue_by_product,
revenue_product_pct,
sum(revenue_product_pct) over (order by revenue_by_product desc rows between unbounded preceding and current row) as cummulative_pct
from product_revenue_pct
order by revenue_by_product desc;

-- Customer Behavior & Segmentation
-- 1. phân bổ khách hàng 
-- 1a. theo generation 
with customer_data as (
select r.customer_id, 
c.birth_year, 
g.generation
from sales_reciepts r
join customer c
	on r.customer_id = c.customer_id
join generations g
	on c.birth_year = g.birth_year)
	
select generation,
count(customer_id) as number
from customer_data
group by generation;

-- 1b. theo giới tính
with customer_data as (
select r.customer_id, 
c.birth_year, 
c.gender
from sales_reciepts r
join customer c
	on r.customer_id = c.customer_id)
	
select gender,
count(customer_id) as number
from customer_data
group by gender;

-- 2. Doanh thu theo từng nhóm khách hàng
-- 2a. theo generation
with customer_data as (
select r.customer_id, 
c.birth_year, 
g.generation,
r.line_item_amount
from sales_reciepts r
join customer c
	on r.customer_id = c.customer_id
join generations g
	on c.birth_year = g.birth_year)
	
select generation,
round(sum(line_item_amount),2) as generation_revenue
from customer_data
group by generation;

-- 2b. theo giới tính
with customer_data as (
select r.customer_id, 
c.birth_year, 
c.gender,
r.line_item_amount
from sales_reciepts r
join customer c
	on r.customer_id = c.customer_id)
	
select gender,
round(sum(line_item_amount),2) as gender_revenue
from customer_data
group by gender;

-- 3. Sở thích sản phẩm theo thế hệ.
with customer_info as ( -- lọc theo mỗi khách hàng sinh năm bao nhiêu
select r.customer_id,
c.birthdate,
datepart(year, c.birthdate) as birthyear,
r.product_id,
p.product_type
from sales_reciepts r
join customer c
	on r.customer_id = c.customer_id
join product p
	on r.product_id = p.product_id),
	
generation_info as ( -- mỗi năm sinh khách hàng tương ứng họ ở thế hệ nào
select ci.customer_id,
ci.birthdate,
ci.birthyear,
g.generation,
ci.product_id,
ci.product_type
from customer_info ci
join generations g
on ci.birthyear = g.birth_year),

total_buyers_ranking as ( -- mỗi sp có bao nhiêu khách hàng mua, họ tương ứng với thế hệ nào
select generation, 
product_type,
count(distinct customer_id) as total, 
-- đếm tổng có bao nhiêu khách hàng ở từng sp
dense_rank() over (partition by generation order by count(distinct customer_id) desc) as ranking
-- ranking các thế hệ (partition by - gộp bằng generation) mua sp nào nhiều nhất
from generation_info
group by generation, product_type)

select *
from total_buyers_ranking
where ranking ='1'; -- chỉ lọc các sp có ranking = 1 ở từng thế hệ

-- 4. Tỷ lệ mua hàng tại cửa hàng.
with orders as (
select distinct transaction_id, -- cần distinct ngày và transaction_id vì có ngày trùng id mua 2 món khác nhau => tính là 1 đơn
transaction_date,
sales_outlet_id,
instore_yn
from sales_reciepts
where instore_yn in ('0','1') )

select sales_outlet_id,
round(100.0*sum(case when instore_yn = '1' then 1 else 0 end)/count(*),2) as instore_pct
from orders
group by sales_outlet_id;


-- 5. Phân khúc khách hàng theo mô hình RFM.
-- recency
select c.customer_id,
max(r.transaction_date) as last_day_purchase,
datediff(day, max(r.transaction_date),'2019-04-29') as recency
from sales_reciepts r
left join customer c
on r.customer_id = c.customer_id
group by c.customer_id
having c.customer_id is not null
order by datediff(day, max(r.transaction_date),'2019-04-29') desc;
-- frequency
select c.customer_id,
count(distinct r.transaction_id) as frequency
from sales_reciepts r
left join customer c
on c.customer_id = r.customer_id
group by c.customer_id
having c.customer_id is not null
order by count(distinct r.transaction_id) desc;
-- monetary
select c.customer_id,
round(sum(r.line_item_amount),2) as monetary
from sales_reciepts r
left join customer c
on r.customer_id = c.customer_id
group by c.customer_id
having c.customer_id is not null
order by round(sum(r.line_item_amount),2) desc;


-- 6. Trong số khách có hồ sơ đã mua trong kỳ, bao nhiêu người mua từ hai lần trở lên?
select c.customer_id,
count(distinct r.transaction_id) as frequency
from sales_reciepts r
left join customer c
on c.customer_id = r.customer_id
group by c.customer_id
having count(distinct r.transaction_id) >= 2 and c.customer_id is not null
order by count(distinct r.transaction_id) desc;


-- Store & Staff Performance
-- 1. Doanh thu thực tế so với mục tiêu từng chi nhánh
with reality as ( 
select sales_outlet_id,
sum(line_item_amount) as revenue_by_outlet
from sales_reciepts
group by sales_outlet_id)

select r.sales_outlet_id,
o.store_address,
round(100.0*(sum(r.revenue_by_outlet)/sum(t.total_goal)),2) as target_achievement_rate
from reality r
join sales_targets t
	on r.sales_outlet_id = t.sales_outlet_id
join sales_outlet o
	on r.sales_outlet_id = o.sales_outlet_id
group by r.sales_outlet_id, o.store_address;

--2. Xếp hạng doanh thu chi nhánh
select r.sales_outlet_id,
o.store_address,
sum(r.line_item_amount) as revenue_by_outlet
from sales_reciepts r
join sales_outlet o
on r.sales_outlet_id = o.sales_outlet_id
group by r.sales_outlet_id, o.store_address
order by sum(r.line_item_amount);

-- 3.Cơ cấu sản phẩm bán ra tại từng chi nhánh.
select r.product_id,
o.store_address,
p.product_type,
p.product,
count(p.product_type) as total_product
from sales_reciepts r
join sales_outlet o
on r.sales_outlet_id = o.sales_outlet_id
join product p
on r.product_id = p.product_id
group by r.product_id,o.store_address,p.product_type,p.product
order by o.store_address;

-- 4. Xếp hạng doanh thu theo nhân viên.
select r.staff_id,
s.first_name,
s.last_name,
s.position,
s.location,
round(sum(r.line_item_amount),2) as total_revenue
from sales_reciepts r
full join staff s
on r.staff_id = s.staff_id
group by r.staff_id, s.first_name, s.last_name, s.position, s.location
order by round(sum(r.line_item_amount),2) desc;


-- 5. Khung giờ cao điểm của từng cửa hàng.
with customer_visits as ( -- tìm mỗi khách tại một cửa hàng, trong một ngày và 1 khung giờ
select sales_outlet_id,
transaction_date,
datepart(hour, transaction_time) as transaction_hour,
count(customer_id) as total_customer
from sales_reciepts
group by sales_outlet_id, transaction_date,datepart(hour,transaction_time)),

hour_ranking as ( -- sắp xếp khung giờ nhiều khách hàng nhất tại từng cửa hàng vào từng ngày
select *,
dense_rank() over (partition by transaction_date, sales_outlet_id order by total_customer desc) as hour_rank
-- dense rank sắp xếp rank, partition gom từng ngày và từng cửa hàng, sắp xếp thứ tự dựa trên total customer
from customer_visits)

select * 
from hour_ranking
where hour_rank = '1' -- chỉ lọc khung giờ đông khách nhất
order by sales_outlet_id,transaction_date;









