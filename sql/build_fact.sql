-- =====================================================================
-- Zomato Bangalore - build fact_restaurant at listing grain
-- Grain: one row per listing = restaurant name x location x listed type x listed city
-- Source: restaurants (clean flat table, 51,717 rows) -> 51,402 listings
--
-- Why this exists: an earlier pandas merge on name + location + votes
-- (a non-unique key) fanned the fact table out to 238,320 rows.
-- Duplicate listings in the source are collapsed to the copy with the most
-- votes (votes only accumulate, so that copy is the latest snapshot).
-- =====================================================================

CREATE TABLE fact_restaurant_v2 (
    listing_id     serial PRIMARY KEY,
    rest_id        integer REFERENCES dim_rest (rest_id),
    location_id    integer REFERENCES dim_location (location_id),
    listed_type_id integer REFERENCES dim_listedtype (listedtype_id),
    listed_city_id integer REFERENCES dim_listedcity (listedcity_id),
    rate           double precision,
    votes          integer,
    approx_cost    double precision
);

INSERT INTO fact_restaurant_v2
       (rest_id, location_id, listed_type_id, listed_city_id, rate, votes, approx_cost)
SELECT DISTINCT ON (dr.rest_id, dl.location_id, lt.listedtype_id, lc.listedcity_id)
       dr.rest_id, dl.location_id, lt.listedtype_id, lc.listedcity_id,
       r.rate, r.votes, r."approx_cost(for two people)"
FROM restaurants r
JOIN      dim_rest       dr ON dr.rest_name       = r.name
LEFT JOIN dim_location   dl ON dl.location_name   = r.location   -- keep the 21 rows with no location
JOIN      dim_listedtype lt ON lt.listedtype_name = r."listed_in(type)"
JOIN      dim_listedcity lc ON lc.listedcity_name = r."listed_in(city)"
ORDER BY dr.rest_id, dl.location_id, lt.listedtype_id, lc.listedcity_id,
         r.votes DESC, (r.rate IS NULL), r.rate DESC;

-- Reconciliation: both counts must match (51,402)
SELECT COUNT(*) FROM fact_restaurant_v2;
SELECT COUNT(*) FROM (SELECT DISTINCT name, location, "listed_in(type)", "listed_in(city)"
                      FROM restaurants) t;

-- Swap once reconciled
ALTER TABLE fact_restaurant    RENAME TO fact_restaurant_old;
ALTER TABLE fact_restaurant_v2 RENAME TO fact_restaurant;
