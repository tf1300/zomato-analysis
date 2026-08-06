-- =====================================================================
-- Zomato Bangalore - analytical queries
-- Star-schema model in PostgreSQL (database: zomato1)
-- Each query answers one business question; see the header above each.
-- Ratings are computed at full precision and rounded for display only.
-- =====================================================================


-- ---------------------------------------------------------------------
-- 1. Top cuisines by average rating
--    Cuisines ranked by their mean restaurant rating. Only cuisines
--    offered by at least 3 distinct restaurants are included, so a
--    single lucky restaurant cannot crown an entire cuisine.
--    COUNT(DISTINCT rest_id) counts restaurants, not joined rows -
--    the bridge table (restcuisine) fans out one restaurant into many.
-- ---------------------------------------------------------------------
select cuisine_name,
       round(avg(rate)::numeric, 2) as avg_rating,
       count(distinct rest_id)      as num_restaurants
from dim_cuisine
join restcuisine     using (cuisine_id)
join fact_restaurant using (rest_id)
where rate is not null
group by cuisine_name
having count(distinct rest_id) >= 3
order by avg(rate) desc;


-- ---------------------------------------------------------------------
-- 2. Top 3 restaurants per area by average rating
--    Restaurants are ranked within each location and the three
--    highest-rated per area are returned. Ranking is done on the full
--    precision average; the displayed value is rounded.
-- ---------------------------------------------------------------------
with area_rates as (
    select location_name,
           rest_name,
           avg(rate) as avg_rating
    from fact_restaurant
    join dim_location using (location_id)
    join dim_rest     using (rest_id)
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
           ) as rank_in_area
    from area_rates
)
select location_name,
       rest_name,
       round(avg_rating::numeric, 2) as avg_rating,
       rank_in_area
from ranked
where rank_in_area <= 3
order by location_name, rank_in_area;


-- ---------------------------------------------------------------------
-- 3. Hidden gems
--    Restaurants rated at least 0.5 above their own area's average,
--    with a minimum of 15 reviews so the score is reliable rather than
--    the fluke of one or two glowing ratings. The area average is taken
--    over every restaurant in the area (the true local baseline); the
--    review floor guards only the trustworthiness of each gem.
-- ---------------------------------------------------------------------
with rest_rates as (
    select rest_name,
           location_name,
           avg(rate) as rating,
           count(*)  as num_reviews
    from fact_restaurant
    join dim_rest     using (rest_id)
    join dim_location using (location_id)
    where rate is not null
    group by rest_name, location_name
),
with_area_avg as (
    select rest_name,
           location_name,
           rating,
           num_reviews,
           avg(rating) over (partition by location_name) as area_avg
    from rest_rates
)
select rest_name,
       location_name,
       round(rating::numeric, 2)   as rating,
       round(area_avg::numeric, 2) as area_avg,
       num_reviews
from with_area_avg
where rating > area_avg + 0.5
  and num_reviews >= 15
order by location_name, rating desc;