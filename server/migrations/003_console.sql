-- Console admin bootstrap, sessions, and admin auth.
CREATE TABLE IF NOT EXISTS console_setup (
  id INT PRIMARY KEY DEFAULT 1 CHECK (id = 1),
  setup_token TEXT,
  enroll_token TEXT,
  totp_secret TEXT,
  used BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS admins (
  name TEXT PRIMARY KEY,
  totp_secret TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS admin_sessions (
  token TEXT PRIMARY KEY,
  admin_name TEXT NOT NULL REFERENCES admins(name) ON DELETE CASCADE,
  expires_at TIMESTAMPTZ NOT NULL
);
CREATE INDEX IF NOT EXISTS admin_sessions_expires
  ON admin_sessions (expires_at);
