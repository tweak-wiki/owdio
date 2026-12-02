-- Sync batches: validated dose-summary payloads only. Never audio.
CREATE TABLE IF NOT EXISTS sync_batches (
  id BIGSERIAL PRIMARY KEY,
  org_id TEXT NOT NULL,
  session_id BIGINT NOT NULL,
  payload JSONB NOT NULL,
  received_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS sync_batches_org_session
  ON sync_batches (org_id, session_id, received_at DESC);
