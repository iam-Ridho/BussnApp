"""Tahap 6: audit_logs (akses dan perubahan data sensitif, PRD 5.1, PDP, M8).

- Append-only: role aplikasi hanya boleh INSERT dan SELECT.
- `user_id` FK ke users dengan ON DELETE SET NULL: saat akun dihapus, baris audit tetap ada tetapi
  tidak lagi terhubung ke orang tersebut. Ini keputusan sementara; perlakuan akhir `audit_logs`
  setelah akun dihapus mengikuti kajian hukum (PRD PDP-10).
- `ip` disimpan terpotong (IPv4 /24, IPv6 /48) sebagai minimisasi data; `meta` tidak boleh berisi
  data pribadi (email, kata sandi, isi pesan).

Revision ID: 0008
Revises: 0007
"""

from alembic import op

revision = "0008"
down_revision = "0007"
branch_labels = None
depends_on = None

SQL = """
CREATE TABLE audit_logs (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id     uuid REFERENCES users(id) ON DELETE SET NULL,
  business_id uuid,
  action      text NOT NULL,
  entity      text,
  entity_id   text,
  ip          text,
  meta        jsonb NOT NULL DEFAULT '{}',
  created_at  timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX audit_logs_user_idx ON audit_logs (user_id, created_at DESC);
CREATE INDEX audit_logs_action_idx ON audit_logs (action, created_at DESC);
"""

GRANT_SQL = """
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'bussn_app') THEN
    GRANT SELECT, INSERT ON audit_logs TO bussn_app;
    REVOKE UPDATE, DELETE, TRUNCATE ON audit_logs FROM bussn_app;
  END IF;
END $$;
"""


def upgrade() -> None:
    op.execute(SQL)
    op.execute(GRANT_SQL)


def downgrade() -> None:
    raise NotImplementedError("Migrasi hanya maju (PRD 7.3)")
