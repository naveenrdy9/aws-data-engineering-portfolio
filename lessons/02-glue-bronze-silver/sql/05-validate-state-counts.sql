-- Lesson 2, validation 2 - policies per state.
-- Expect CA 22, FL 17, NY 23, OH 21, TX 17 - the same counts as the raw data.

SELECT state, COUNT(*) FROM insurance_client_dev.silver_policies GROUP BY state;
