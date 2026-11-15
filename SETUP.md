# Setup & Environment

Environment and run instructions for the Zomato Bangalore analysis project.

## Stack

- **PostgreSQL 18** — database `zomato1`, holding the star-schema model
- **pgAdmin 4** — SQL client
- **Python 3 / pandas** (Jupyter via Anaconda) — cleaning and load
- **SQLAlchemy + psycopg2** — pandas → PostgreSQL load
- **Power BI Desktop** — dashboard (Windows only)
- **Git / GitHub** — version control

## Database

**Connection details**

| Setting  | Value       |
| -------- | ----------- |
| Host     | localhost   |
| Port     | 5432        |
| Database | zomato1     |
| User     | postgres    |

**Star schema**

| Table              | Role                                   | Rows    |
| ------------------ | -------------------------------------- | ------- |
| `fact_restaurant`  | Fact table, one row per listing        | 51,402  |
| `dim_rest`         | Restaurant (name) dimension            | 8,792   |
| `dim_location`     | Location / area dimension              | 94      |
| `dim_listedtype`   | Listing type dimension                 | 7       |
| `dim_listedcity`   | Listing city dimension                 | 30      |
| `dim_cuisine`      | Cuisine dimension                      | 108     |
| `dim_resttype`     | Restaurant type dimension              | 26      |
| `restcuisine`      | Bridge: restaurant ↔ cuisine (M:N)     | 21,476  |
| `resttype_bridge`  | Bridge: restaurant ↔ type (M:N)        | 10,596  |
| `restaurants`      | Clean flat source table (not modelled) | 51,717  |

**Build order:** `sql/schema.sql` (empty tables) → `notebooks/ZomatoNotebook.ipynb`
(flat table, dimensions, bridges) → `sql/build_fact.sql` (fact table).

`location`, `cuisine` and `resttype` dimensions each contain one row with a NULL name
(source rows with no value). Decide whether to label it "Unknown" or filter it in Power BI.

The two bridge tables model many-to-many relationships, so counts of
restaurants must use `COUNT(DISTINCT rest_id)` in SQL (or `DISTINCTCOUNT`
in DAX) to avoid fan-out inflating the numbers.

## Starting PostgreSQL (Windows)

PostgreSQL does **not** start automatically after a reboot on this machine —
start it manually before connecting.

Open **Command Prompt as Administrator**, then:

```
cd "C:\Program Files\PostgreSQL\18\bin"
pg_ctl -D "C:\Program Files\PostgreSQL\18\data" -l "%USERPROFILE%\Desktop\pg_log.txt" start
```

Expect `server started`. If it reports the server is already running, no
action is needed.

*Alternative:* open `services.msc`, find the PostgreSQL service, and click **Start**.

**Verify it is up:**

```sql
SELECT COUNT(*) FROM fact_restaurant;   -- expect 51402
```

## Connecting Power BI

**Get Data → More → Database → PostgreSQL database**

- **Server:** `localhost` (or `localhost:5432`)
- **Database:** `zomato1`
- **Connectivity:** Import (not DirectQuery)
- **Sign in:** Database → `postgres` user + password

Select the nine star-schema tables in the Navigator (not `restaurants`, and not
`fact_restaurant_old` if it still exists) and **Load**.

## Python → PostgreSQL (load)

```python
from sqlalchemy import create_engine

engine = create_engine(
    "postgresql+psycopg2://postgres:PASSWORD@localhost:5432/zomato1"
)
```

## Notes / gotchas

- **pgAdmin caches the schema tree** — press **F5** on a table after schema changes.
- **Windows paths in pandas** need a raw-string prefix: `r"C:\path\to\file.csv"`.
- **Secondary Mac (Homebrew):** the superuser is the OS username (e.g. `tommasofantini`),
  not `postgres` — add `-U <username>` to commands there.
