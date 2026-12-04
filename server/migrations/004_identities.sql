-- Linked social identities: (provider, subject) -> member keys + history token.
CREATE TABLE IF NOT EXISTS identities (
  provider TEXT NOT NULL,
  subject TEXT NOT NULL,
  member_key TEXT NOT NULL,
  link_token TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (provider, subject, member_key)
);
-- History lookup by linked member keys.
CREATE INDEX IF NOT EXISTS sync_batches_member_key
  ON sync_batches ((payload ->> 'memberKey'));
