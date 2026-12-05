# Lesson 1 - expected results (verified 2026-12-05)

## Slow query (02-slow-query.sql) - raw CSV, all states

- Run time: 540 ms
- Data scanned: **5.21 KB** (the whole 5,338-byte CSV file - Athena read it all,
  because a CSV has no partitioning and no column pruning)

| State | Count | Total premium |
|---|---|---|
| NY | 23 | 61894.55 |
| FL | 17 | 37836.61 |
| TX | 17 | 49597.96 |
| CA | 22 | 63649.77 |
| OH | 21 | 62347.10 |

100 rows, total premium 275325.99. The tiny extra digits (for example
61894.55000000001) are normal floating-point display for the `double` type,
not an error.

## Fast query (04-fast-query.sql) - Parquet, TX only

- Run time: 447 ms
- Data scanned: **0.16 KB**
- Result: TX, 17 rows, 49597.96 - matches the slow query's TX total exactly.

## Slow vs fast

| Query | Data scanned | Run time | Result |
|---|---|---|---|
| Slow (CSV, all states) | 5.21 KB | 540 ms | 100 rows, total 275325.99 |
| Fast (Parquet, TX only) | 0.16 KB | 447 ms | TX, 17 rows, 49597.96 |

Slow 5.21 KB vs fast 0.16 KB = **about 32x less data scanned** for the same
answer. Run time only fell from 540 ms to 447 ms because the sample is tiny -
Data scanned is the number that matters, because Athena charges per TB scanned.
