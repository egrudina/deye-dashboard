-- Where consumption came from, moment by moment (see src/energy.ts). Battery share = load - grid - sun.
ALTER TABLE hourly ADD COLUMN grid_to_load_wh REAL NOT NULL DEFAULT 0;
ALTER TABLE hourly ADD COLUMN pv_to_load_wh REAL NOT NULL DEFAULT 0;

-- Recompute all existing hours from `samples` (the rollup job does it a few days per run, then deletes this key).
INSERT OR REPLACE INTO config (key, value, updated_at)
SELECT 'hourly_redo', json_object('next', MIN(hour_ts)), 0 FROM hourly HAVING MIN(hour_ts) IS NOT NULL;
