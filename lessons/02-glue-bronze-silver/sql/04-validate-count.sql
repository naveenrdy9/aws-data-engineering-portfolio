-- Lesson 2, validation 1 - row count of Silver policies.
-- Expect 100: 100 unique policies in Bronze, all premiums > 0, so the
-- Glue cleaning filters removed nothing.

SELECT COUNT(*) FROM insurance_client_dev.silver_policies;
