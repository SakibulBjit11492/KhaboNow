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
