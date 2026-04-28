# EdTech Event Analytics Pipeline

> Snowflake + dbt pipeline for product analytics on an early-childhood EdTech platform. Tracks user adoption, engagement, retention, and feature usage across schools and educators.

---

## Architecture

```
┌──────────────┐     ┌──────────────┐     ┌──────────────────────┐     ┌─────────────────────┐
│   Seeds      │     │   Staging    │     │    Intermediate      │     │       Marts          │
│              │     │              │     │                      │     │                      │
│ raw_events   │────▶│ stg_events   │────▶│ int_sessions         │────▶│ fct_daily_engagement │
│ users        │────▶│ stg_users    │     │ int_event_classif.   │────▶│ fct_feature_adoption │
│ schools      │────▶│ stg_schools  │     │                      │     │ fct_retention_cohorts│
│              │     │              │     │                      │     │ dim_user_segments    │
└──────────────┘     └──────────────┘     └──────────────────────┘     └─────────────────────┘
      CSV              Views (dedup,          Tables (sessionize,        Tables (incremental
                        parse JSON,            classify events,           engagement, adoption,
                        cast types)            map categories)            retention, segments)
```

## Models

| Layer | Model | Grain | Materialization | Description |
|-------|-------|-------|-----------------|-------------|
| **staging** | `stg_events` | 1 row per event | view | Deduplicate, parse JSON properties, cast types |
| **staging** | `stg_users` | 1 row per user | view | Clean user dim, derive tenure segment |
| **staging** | `stg_schools` | 1 row per school | view | Clean school dim |
| **intermediate** | `int_sessions` | 1 row per session | table | 30-min inactivity sessionization with session metrics |
| **intermediate** | `int_event_classification` | 1 row per event | table | Map events to categories + engagement tiers |
| **marts** | `fct_daily_engagement` | 1 row per user per day | **incremental** | DAU/session counts, high-value ratios by role & school |
| **marts** | `fct_feature_adoption` | 1 row per user | table | Feature adoption flags + time-to-first-use |
| **marts** | `fct_retention_cohorts` | 1 row per cohort per week | table | Weekly cohort retention matrix (26 weeks) |
| **marts** | `dim_user_segments` | 1 row per user | table | Engagement segments: power_user → churned |

## Macros

| Macro | Purpose |
|-------|---------|
| `safe_divide(num, denom)` | Division with zero/null guard — returns 0 instead of error |
| `date_spine(start, end)` | Generate continuous date range for gap-filling |
| `pivot_events(column, values)` | Pivot event categories into wide-format columns |

## Data Quality

**Schema tests** (in `_*_schema.yml`):
- `unique`, `not_null` on all primary keys
- `accepted_values` on enums (event_type, platform, role, tier, engagement_segment)
- `relationships` between events → users → schools

**Custom tests** (in `tests/`):
- `assert_events_after_signup` — no event should precede user signup date
- `assert_retention_rate_bounds` — retention rate must be between 0 and 1

## Setup

### Prerequisites
- Snowflake account with `TRANSFORMER` role
- dbt-core + dbt-snowflake installed (`pip install dbt-snowflake`)
- Python 3.9+ (for seed generation)

### Step-by-step

```bash
# 1. Clone the repo
git clone https://github.com/chaituhe/edtech-event-analytics.git
cd edtech-event-analytics

# 2. Generate seed data (optional — CSVs already included)
python generate_seeds.py

# 3. Set up Snowflake environment
# Run in Snowflake worksheet:
#   CREATE DATABASE IF NOT EXISTS EDTECH_ANALYTICS;
#   CREATE WAREHOUSE IF NOT EXISTS TRANSFORMING WITH WAREHOUSE_SIZE = 'XSMALL';
#   CREATE ROLE IF NOT EXISTS TRANSFORMER;
#   GRANT ALL ON DATABASE EDTECH_ANALYTICS TO ROLE TRANSFORMER;
#   GRANT USAGE ON WAREHOUSE TRANSFORMING TO ROLE TRANSFORMER;

# 4. Configure dbt profile
# Copy profiles.yml to ~/.dbt/profiles.yml and set env vars:
export SNOWFLAKE_ACCOUNT=your_account
export SNOWFLAKE_USER=your_user
export SNOWFLAKE_PASSWORD=your_password

# 5. Load seed data
dbt seed

# 6. Run models
dbt run

# 7. Run tests
dbt test

# 8. Generate docs
dbt docs generate
dbt docs serve
```

## Decisions & Trade-offs

1. **Seeds instead of raw ingestion** — For portfolio demonstration. Production would use Snowpipe or Fivetran.
2. **30-min session window** — Industry standard for web analytics. Configurable via variable if needed.
3. **Incremental on daily engagement** — Largest table; incremental merge avoids full rebuild on each run.
4. **Engagement segments** — Thresholds (20 active days = power user, 60 days inactive = churned) are reasonable defaults; production would tune these with stakeholder input.
5. **26-week retention cap** — Keeps the cohort matrix manageable; covers ~6 months of lifecycle.

## What This Would Look Like in Production

- **Ingestion**: Snowpipe auto-ingest from S3/event bus → raw schema
- **Orchestration**: Airflow/dbt Cloud scheduled DAG with Slack alerting
- **CI/CD**: GitHub Actions running `dbt build` on PR, promoting to prod on merge
- **Monitoring**: dbt source freshness checks + elementary or re_data for anomaly detection
- **BI Layer**: Tableau/Looker connected to mart schemas for self-service dashboards

---

Built by [Chaitanya Padamata](https://linkedin.com/in/cp9999) | [GitHub](https://github.com/chaituhe)
