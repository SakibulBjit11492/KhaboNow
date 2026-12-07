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
