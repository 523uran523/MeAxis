# MeAxis DB Schema v7 (outline)

- Finance tables: `fin_*`
- Focus tables: `foc_*`
- Shared: `sync_state`, `sync_outbox`, `financial_task`, `unified_goal`.
- All records store `created_at`, `updated_at`, `deleted_at`, `device_id` for sync-ready local-first mode.
- Money remains integer minor values.
- Focus timestamps use UTC epoch milliseconds; calendar strings normalized in UTC.
- Sync LWW uses `updated_at` + deterministic `device_id` tie-break.
- See pending Phase 1 migration modules under `lib/data/migrations/`.
