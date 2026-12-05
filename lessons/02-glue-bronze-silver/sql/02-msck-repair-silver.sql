-- Lesson 2, step 2 - tell Athena about the state partitions the Glue job wrote.
-- Run this after 01-create-silver-policies.sql, before any query on the table.
-- (The Gold table is not partitioned, so it needs no MSCK REPAIR.)

MSCK REPAIR TABLE insurance_client_dev.silver_policies;
