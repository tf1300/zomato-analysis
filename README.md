# Zomato Bangalore: restaurant market analysis

End-to-end analytics project on ~51,700 Zomato restaurant listings in Bangalore: raw CSV → pandas cleaning → PostgreSQL star schema → SQL analysis → Power BI.

## Business questions

Framed as a brief for a hospitality investor considering opening restaurants in Bangalore:

1. **Location:** where are restaurants concentrated, and how does that compare with average ratings by area?
2. **Cuisine:** which cuisines perform best on rating, and how does that relate to cost?
3. **Online ordering:** do restaurants that offer online ordering rate differently from those that don't?

## Pipeline

| Step | Tool | Output |
| --- | --- | --- |
| Audit and cleaning | pandas (`notebooks/ZomatoNotebook.ipynb`) | Clean flat table `restaurants` (51,717 rows) |
| Dimensional model | PostgreSQL (`sql/schema.sql`) | Star schema in database `zomato1` |
| Dimensions and bridges | pandas → PostgreSQL | 6 dimensions, 2 bridge tables |
| Fact table | SQL (`sql/build_fact.sql`) | `fact_restaurant` (51,402 rows) |
| Analysis | SQL (`sql/analysis.sql`) | Ranked and filtered business queries |
| Dashboard | Power BI | In progress (see Status) |

## Data model

- **Fact:** `fact_restaurant`, one row per **listing** (restaurant name × location × listed type × listed city), with `rate`, `votes` and `approx_cost`.
- **Dimensions:** `dim_rest`, `dim_location`, `dim_listedtype`, `dim_listedcity`, `dim_cuisine`, `dim_resttype`.
- **Bridges:** `restcuisine` and `resttype_bridge` resolve the many-to-many relationships (one restaurant serves several cuisines and has several types).

`rest_id` identifies a restaurant **name**, so a chain's branches share one ID. An individual outlet is `rest_id` + `location_id`. Counts of restaurants therefore need an explicit choice between brands and outlets, and must use `COUNT(DISTINCT …)` across the bridges.

## Data quality fix: fact table fan-out

Profiling the fact table showed 238,320 rows built from a 51,717-row source.

- **Cause:** an early pandas step merged `address` back in from the raw CSV on `name + location + votes`. That key is not unique, so each row was paired with every row sharing it.
- **Proof:** if every row is multiplied by its own matches, the table should hold Σ n² rows over that key. That predicts 238,373 rows, against 238,320 actual.
- **Fix:** the merge was removed, and the fact table is now built in SQL directly from the clean source at listing grain: **51,402 rows**, reconciled exactly against the number of distinct listings in the source.
- **Duplicate listings in the source** (the same listing captured more than once, sometimes with different values) are collapsed to the copy with the **most votes**. Votes only accumulate over time, so that copy is taken as the latest snapshot. This is an assumption, not something the data states.

## Other cleaning decisions

- `rate`: `/5` suffix and whitespace removed; `NEW` (unrated) set to NULL. Missing ratings are kept as NULL, never imputed.
- `approx_cost(for two people)`: thousands separators removed, converted to numeric.
- Dropped: `phone` (mixed formats, two numbers in one cell), `url`, `address`, `dish_liked` (54% null), `reviews_list` (malformed), `menu_item` (unusable).

## Status

- [x] Cleaning, star schema, dimensions, bridges
- [x] Fact table rebuilt at listing grain and reconciled
- [ ] Re-run `sql/analysis.sql` on the corrected fact table
- [ ] Power BI dashboard (being rebuilt as a `.pbip` project)

## Repository

```
notebooks/ZomatoNotebook.ipynb   cleaning, dimensions, bridges
sql/schema.sql                   table definitions
sql/build_fact.sql               fact table build and reconciliation
sql/analysis.sql                 business queries
SETUP.md                         environment and run instructions
```

The dataset is from Kaggle and is not included in the repo (`*.csv` is git-ignored).
