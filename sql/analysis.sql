Fix rounding: -- Top cuisines by average rating (min. 3 restaurants for coverage)

select cuisine_name, avg(rate), count(distinct rest_id)
from dim_cuisine
  join restcuisine using (cuisine_id)
  join fact_restaurant using (rest_id)
group by cuisine_name
having count(distinct rest_id) >= 3
order by avg(rate) desc;




-- Top 3 restaurants per area by average rating--
 
with area_rates as (
    select location_name,
           rest_name,
           avg(rate) as avg_rating
    from fact_restaurant
    join dim_location using (location_id)
    join dim_rest using (rest_id)
    where rate is not null
    group by location_name, rest_name
),
ranked as (
    select location_name,
           rest_name,
           avg_rating,
           row_number() over (
               partition by location_name
               order by avg_rating desc
           ) as rn
    from area_rates
)
select location_name, rest_name, avg_rating, rn
from ranked
where rn <= 3
order by location_name, rn;





Fix order: -- Hidden gems: restaurants rated 0.5+ above their area average, min 15 reviews

with rest_rates as (
	select rest_name, location_name, round(avg(rate)::numeric, 2) as rating, count(*) as number_reviews
	from fact_restaurant join dim_rest using (rest_id) 
	join dim_location using (location_id)
	where rate is not null
	group by rest_name, location_name
	),
with_area_avg as (
	select *,             
	round(avg(rating) over (partition by location_name)::numeric, 2) as area_avg 
	from rest_rates
	)
select * 
from with_area_avg
where rating > area_avg + 0.5 and number_reviews >= 15;

