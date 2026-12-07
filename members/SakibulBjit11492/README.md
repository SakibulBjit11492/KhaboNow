# KhaboNow: Orders-to-Insights Pipeline (Sprint 1, Jira Task 10.1)

**Member:** B · **Curated approach:** Option B (dynamic tables)

> Replace this file with `khabonow_README_template.md` when you get it, and keep the line above.

## Broken order rows found in batch 1 (M1)
Found by peeking into the staged files (`SELECT $1..$8 FROM @VENDOR_DROP/orders/`) before loading.

| # | File | Row | Value | Problem |
|---|---|---|---|---|
| 1 | orders/2026-12-01/orders_2026-12-01_part2.csv | 17 | order 1047, `amount = N/A` | amount is not a number |
| 2 | orders/2026-12-01/orders_2026-12-01_part3.csv | 2 | order 1050, `order_ts = 2026-12-01 25:00:00` | hour 25 is not a valid time |
| 3 | orders/2026-12-01/orders_2026-12-01_part3.csv | 12 | `order_id = 1O49` | letter O instead of zero, not a number |

Note: orders 1047 and 1050 still have delivery events in the 1 Dec JSON file.

## M5: Batch 2 (incremental test)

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

## M6: Consumption and security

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
