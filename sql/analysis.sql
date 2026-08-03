-- Top cuisines by average rating (min. 3 restaurants for coverage)
select cuisine_name, avg(rate), count(distinct rest_id)
from dim_cuisine
  join restcuisine using (cuisine_id)
  join fact_restaurant using (rest_id)
group by cuisine_name
having count(distinct rest_id) >= 3
order by avg(rate) desc;