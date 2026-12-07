# KhaboNow: Orders-to-Insights Pipeline (Sprint 1, Jira Task 10.1)

**Member:** B · **Curated approach:** Option B (dynamic tables)

## 1. How to deploy

One-time setup by hand (ACCOUNTADMIN): `sql/00_git_bootstrap.sql` (secret, API integration,
Git repository object `KHABONOW_DB.OPS.TEAM_REPO`), then grant `KHABONOW_ANALYST` to users.

Then, with role ACCOUNTADMIN and **warehouse KHABONOW_ETL_WH selected** in the worksheet:

```sql
ALTER GIT REPOSITORY KHABONOW_DB.OPS.TEAM_REPO FETCH;
EXECUTE IMMEDIATE FROM @KHABONOW_DB.OPS.TEAM_REPO/branches/main/members/SakibulBjit11492/sql/01_setup.sql;
EXECUTE IMMEDIATE FROM @KHABONOW_DB.OPS.TEAM_REPO/branches/main/members/SakibulBjit11492/sql/02_file_formats.sql;
EXECUTE IMMEDIATE FROM @KHABONOW_DB.OPS.TEAM_REPO/branches/main/members/SakibulBjit11492/sql/03_raw_load.sql;
EXECUTE IMMEDIATE FROM @KHABONOW_DB.OPS.TEAM_REPO/branches/main/members/SakibulBjit11492/sql/04_curated.sql;
EXECUTE IMMEDIATE FROM @KHABONOW_DB.OPS.TEAM_REPO/branches/main/members/SakibulBjit11492/sql/05_consume_and_security.sql;
```

Script rules: fully qualified names, no `USE`, every script safe to run twice
(`IF NOT EXISTS` for objects holding data, `OR REPLACE` only for derived objects).

## 2. Repo layout

| File | Purpose |
|---|---|
| `sql/00_git_bootstrap.sql` | One-time Git integration (placeholder token, never run in the deploy) |
| `sql/01_setup.sql` | Database, 5 schemas, 2 warehouses, stage with directory table |
| `sql/02_file_formats.sql` | CSV format (quoted commas) and JSON format (`STRIP_OUTER_ARRAY`) |
| `sql/03_raw_load.sql` | Raw tables with lineage, COPY INTO with `ON_ERROR`, quarantine |
| `sql/04_curated.sql` | Dynamic table chain → `CURATED.ORDERS_CURATED` |
| `sql/05_consume_and_security.sql` | Secure KPI view and `KHABONOW_ANALYST` role |
| `data/khabonow_vendor_file_generator.sql` | Stand-in vendor generator (official file not available) |

## 3.1 Raw ingestion and the ON_ERROR decision

Broken order rows in batch 1, found by peeking into the staged files before loading:

| # | File | Row | Value | Problem |
|---|---|---|---|---|
| 1 | orders/2026-12-01/orders_2026-12-01_part2.csv | 17 | order 1047, `amount = N/A` | amount is not a number |
| 2 | orders/2026-12-01/orders_2026-12-01_part3.csv | 2 | order 1050, `order_ts = 2026-12-01 25:00:00` | hour 25 is not a valid time |
| 3 | orders/2026-12-01/orders_2026-12-01_part3.csv | 12 | `order_id = 1O49` | letter O instead of zero, not a number |

**Choice: `ON_ERROR = CONTINUE` + quarantine table `RAW.ORDERS_REJECTED`.**

| Option | What would have happened on 1 Dec | Business cost |
|---|---|---|
| ABORT_STATEMENT | Whole load fails, 0 of 47 good rows loaded | City Ops sees no data for the day |
| SKIP_FILE | part2 and part3 skipped (31 good rows lost) | Revenue under-reported to Finance |
| CONTINUE (chosen) | 47 good rows loaded, 3 bad rows skipped | Only the 3 broken orders are missing, and the quarantine lists them |

✍️ *My reasoning (own words):* TODO

**Evidence (`COPY_HISTORY`):** part1 16/16 LOADED; part2 16 of 17 and part3 15 of 17 PARTIALLY_LOADED.
Re-running `03_raw_load.sql` loaded nothing: load metadata skips files already loaded.
Counts after batch 1: ORDERS_RAW 47 · DELIVERIES_RAW 31 · ORDERS_REJECTED 3.

## 3.2 Curated pipeline (Option B: dynamic tables)

```
RAW.ORDERS_RAW     ──► CURATED.DT_ORDERS_LATEST      (TARGET_LAG = DOWNSTREAM) ─┐
                                                                                 ├─► CURATED.ORDERS_CURATED (TARGET_LAG = 10 minutes)
RAW.DELIVERIES_RAW ──► CURATED.DT_DELIVERIES_PARSED  (TARGET_LAG = DOWNSTREAM) ─┘
```

- **Latest status by event time:** `QUALIFY ROW_NUMBER() OVER (PARTITION BY order_id ORDER BY updated_ts DESC, …) = 1`.
  Load order is never used, so late events can't overwrite newer ones.
- **Re-sent deliveries** collapse the same way, by `order_id`.
- **Delivery columns only for DELIVERED orders:** `LEFT JOIN … AND o.status = 'DELIVERED'`.
- **Refresh modes** (`SHOW DYNAMIC TABLES`): DT_ORDERS_LATEST = ADAPTIVE, DT_DELIVERIES_PARSED = ADAPTIVE,
  ORDERS_CURATED = FULL. Default `AUTO` resolved these at creation.
  Reason given for FULL: *"Change tracking is not supported on queries containing outer joins with …"*.
  My `LEFT JOIN` has an extra condition (`AND o.status = 'DELIVERED'`) inside `ON`, so Snowflake can't
  work out incrementally which rows change when an order's status flips. FULL is fine at 63 rows. At scale
  I'd keep only the key in `ON` and blank out non-delivered columns in the `SELECT`
  (`IFF(o.status = 'DELIVERED', d.rider_id, NULL)`), so the table could refresh incrementally, and I'd set
  `REFRESH_MODE` explicitly instead of `AUTO` (`GET_DDL` shows `refresh_mode = AUTO`).
- Checkpoint after batch 1: 47 rows, 0 duplicates, CANCELLED 4 / DELIVERED 29 / OUT_FOR_DELIVERY 9 / PLACED 1 / PREPARING 4, revenue 20790.00.

**Deliveries 1047 and 1050** arrived on 1 Dec but their order rows were rejected.
On 1 Dec their order rows were broken and went to quarantine, so they weren't in `ORDERS_CURATED`
(it starts FROM orders, so a delivery with no order has nothing to join to). Their deliveries stayed in
`DELIVERIES_RAW`, because raw keeps everything the vendor sent. In batch 2 the vendor re-sent the corrected
order rows, and the dynamic tables joined them to the waiting deliveries automatically, with no code change.
Both now show as DELIVERED with rider data (1047: R07 Tanvir, 1050: R04 Jamal).

## 3.3 Batch 2: incremental test

**Trap found:** after the 2 Dec drop, `DELIVERIES_RAW` grew by 1 instead of 23. The vendor
switched to one JSON array per file, so the whole file loaded as a single VARIANT row
(`TYPEOF(src) = ARRAY`, 23 elements).

**Fix:**
1. `FF_DELIVERIES_JSON` now has `STRIP_OUTER_ARRAY = TRUE` (safe for the old one-object-per-line files too).
2. Deleted the 1 bad row, then reloaded only that file with `FILES = ('2026-12-02/deliveries_2026-12-02.json')` and `FORCE = TRUE` → 23 rows.
   FORCE was needed because load metadata already marked the file as loaded. It is dangerous in the
   normal script: it would reload every file on every run and create duplicates.

**Lesson:** Snowflake runs what is on GitHub. An unpushed fix was overwritten by the old file format from Git.

### Final scorecard (after batch 2): 13/13 PASS
| Check | Result |
|---|---|
| ORDERS_RAW = 96 | PASS |
| DELIVERIES_RAW = 54 | PASS |
| ORDERS_REJECTED = 3 | PASS |
| ORDERS_CURATED = 63 | PASS |
| No duplicates | PASS |
| CANCELLED = 9 | PASS |
| DELIVERED = 51 | PASS |
| OUT_FOR_DELIVERY = 2 | PASS |
| PREPARING = 1 | PASS |
| Delivered revenue = 39060.00 | PASS |
| Order 1003 = DELIVERED (late PREPARING event ignored) | PASS |
| Order 1044 amount = 640.00 (correction applied) | PASS |
| Every delivered order has rider data | PASS |

### Idempotency
Re-ran `03_raw_load.sql` and refreshed `ORDERS_CURATED`: COPY loaded nothing, the refresh
returned "No new data", and the scorecard stayed 13/13 PASS.

**Why 96 raw rows but 63 curated?** Raw keeps everything the vendor sent, including the re-sent
part1 file (new name, so load metadata can't detect it). The curated layer keeps the latest event
per order with `QUALIFY ROW_NUMBER()`.

## 3.4 Warehouses

| Warehouse | Size | Auto-suspend | Used for |
|---|---|---|---|
| KHABONOW_ETL_WH | XSMALL | 60 s | COPY loads, dynamic table refreshes |
| KHABONOW_BI_WH | XSMALL | 60 s | Analysts reading the KPI view |

**Evidence**

| Measure | Value | Source |
|---|---|---|
| Files in stage | 7 | `DIRECTORY(@VENDOR_DROP)` |
| Total data | 24.8 KB (largest file 9 KB) | `DIRECTORY(@VENDOR_DROP)` |
| Dynamic table refreshes | 119, avg 0.44 s, max 1.66 s | `QUERY_HISTORY_BY_WAREHOUSE` |
| COPY statements | 13, max 1.22 s | `QUERY_HISTORY` |
| Credits, KHABONOW_ETL_WH | 0.1705 | `WAREHOUSE_METERING_HISTORY` (7 days) |
| Credits, KHABONOW_BI_WH | 0.8615 | `WAREHOUSE_METERING_HISTORY` (7 days) |

**Why XSMALL:** about 25 KB in 7 files, and every job finishes in under 2 seconds. A larger warehouse
only helps when there is enough work to split across more compute; here it would cost 2–8× more
for the same result.

**Why 60 s auto-suspend:** Snowflake bills at least 60 seconds each time a warehouse resumes, then per
second. Our jobs take under 2 s, so cost is driven by how often the warehouse wakes up, not by how big
the work is. Suspending right after the 60 s minimum wastes almost nothing. This is also why
`ORDERS_CURATED` uses `TARGET_LAG = 10 minutes` rather than 1 minute: fewer wake-ups.

**Why two warehouses:** analysts can never slow down loading, and credits show who spent what.

**Honest note:** the COPY loads ran on `KHABONOW_BI_WH` (and earlier setup on `P1880_M_WH`), because
that warehouse was still selected in the worksheet. Together with the checks and security tests run on it, that's why BI shows more
credits than ETL. Since the scripts can't contain `USE`, the deploy instructions (section 1) now say to
select `KHABONOW_ETL_WH` first.

**At 500 files an hour** instead of 7 a day: Snowpipe (event-driven loading) instead of scheduled COPY,
a shorter `TARGET_LAG`, and re-check the timings to see if the ETL warehouse needs to grow.

## 3.5 Consumption and security

**Secure view** `KHABONOW_DB.CONSUME.V_CITY_DAILY_KPIS`: one row per city per day
(8 rows: 4 cities × 2 days), no customer-level columns. Totals match curated:
63 orders, 51 delivered, 9 cancelled, 39060.00 delivered revenue.
`SECURE` hides the definition; `COPY GRANTS` keeps the analyst's SELECT when the view is replaced.

**Role** `KHABONOW_ANALYST` (rolls up to SYSADMIN): USAGE on `KHABONOW_BI_WH`,
USAGE on `KHABONOW_DB` and `KHABONOW_DB.CONSUME`, SELECT on the view. Nothing else.
Assigning the role to users is a one-time manual step (session variables don't work in `EXECUTE IMMEDIATE FROM`).

### Security tests (as KHABONOW_ANALYST, `USE SECONDARY ROLES NONE`, warehouse KHABONOW_BI_WH)
| Test | Action | Expected | Result |
|---|---|---|---|
| T1 | SELECT from V_CITY_DAILY_KPIS | 8 rows | PASS (8 rows) |
| T2 | SELECT from CURATED.ORDERS_CURATED | fails | PASS (schema not authorized) |
| T3 | SELECT from RAW.ORDERS_RAW | fails | PASS (schema not authorized) |
| T4 | GET_DDL on the view | fails | PASS (object does not exist or not authorized) |
| T5 | USE WAREHOUSE KHABONOW_ETL_WH | fails | PASS (object does not exist or not authorized) |

**Why can the analyst read the view but not the table?** A view runs with its owner's privileges.
The analyst only needs SELECT on the view; the view reads ORDERS_CURATED on the owner's behalf.
`USE SECONDARY ROLES NONE` was essential: otherwise Snowsight's secondary roles (incl. ACCOUNTADMIN)
would make the "should fail" tests pass.
