"""Perbaikan Tahap 2.5: pencarian usaha tanpa SECURITY DEFINER, kunci akun di database,
penambahan agregat harian yang atomik.

1. Policy RLS `owner_lookup` (hanya SELECT) menggantikan fungsi get_user_business_id.
   Fungsi SECURITY DEFINER mengembalikan kosong bila pemilik tabel bukan superuser,
   karena FORCE ROW LEVEL SECURITY berlaku juga untuk pemilik.
2. Kolom failed_login_count dan locked_until di users (tahan restart dan multi-worker).
3. Fungsi jsonb_add_ints untuk menambah angka per kunci JSON secara atomik.

Revision ID: 0004
Revises: 0003
"""

from alembic import op

revision = "0004"
down_revision = "0003"
branch_labels = None
depends_on = None

SQL = """
CREATE POLICY owner_lookup ON businesses FOR SELECT
  USING (user_id = nullif(current_setting('app.user_id', true), '')::uuid);

DROP FUNCTION IF EXISTS get_user_business_id(uuid);

ALTER TABLE users
  ADD COLUMN failed_login_count smallint NOT NULL DEFAULT 0 CHECK (failed_login_count >= 0),
  ADD COLUMN locked_until timestamptz;

CREATE FUNCTION jsonb_add_ints(a jsonb, b jsonb) RETURNS jsonb
LANGUAGE sql IMMUTABLE AS $$
  SELECT coalesce(
    jsonb_object_agg(
      k,
      GREATEST(0, coalesce((a ->> k)::bigint, 0) + coalesce((b ->> k)::bigint, 0))
    ),
    '{}'::jsonb)
  FROM (
    SELECT jsonb_object_keys(coalesce(a, '{}'::jsonb) || coalesce(b, '{}'::jsonb)) AS k
  ) keys
$$;
"""


def upgrade() -> None:
    op.execute(SQL)


def downgrade() -> None:
    raise NotImplementedError("Migrasi hanya maju (PRD 7.3)")
