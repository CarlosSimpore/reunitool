# Kysely migrations

Add migrations here using a zero-padded, timestamped `.ts` module name. Export `up(db)` and `down(db)` functions. Changes must be additive/backward compatible first, tenant-aware, and reversible or have a documented mitigation before they can be applied. Never edit an already-applied migration; add a new migration instead.

This bootstrap directory intentionally contains no domain schema. Production migrations require their owning domain Story, current `dev` migration review, and explicit tenant/RLS coverage.
