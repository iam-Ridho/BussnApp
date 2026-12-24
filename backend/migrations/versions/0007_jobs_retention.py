"""Tahap 5: tabel jobs (ekspor dan hapus akun) dan fungsi daftar usaha untuk pekerjaan terjadwal.

- jobs: pekerjaan per pengguna (bukan per usaha) agar tetap terbaca setelah usaha dihapus.
  Dilindungi di lapisan aplikasi dengan filter `user_id`; berkas ekspor kedaluwarsa di `expires_at`.
- action_cards_problem_uq: satu kartu per masalah.
- FK transaksi/impor/rekap/item: ON DELETE SET NULL agar hapus akun tidak bergantung urutan cascade.
- list_business_ids(): SECURITY DEFINER, hanya mengembalikan id dan zona waktu usaha. Dipakai
  pekerjaan malam, snapshot bulanan, dan retensi untuk berkeliling usaha tanpa melonggarkan RLS:
  setiap pekerjaan per usaha tetap berjalan lewat `tenant_session`.

Revision ID: 0007
Revises: 0006
"""

from alembic import op

revision = "0007"
down_revision = "0006"
branch_labels = None
depends_on = None

SQL = """
CREATE TABLE jobs (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id      uuid NOT NULL,
  business_id  uuid,
  type         text NOT NULL CHECK (type IN ('export', 'delete_account')),
  status       text NOT NULL DEFAULT 'queued'
                 CHECK (status IN ('queued', 'running', 'done', 'failed')),
  result_key   text,
  error        text,
  expires_at   timestamptz,
  created_at   timestamptz NOT NULL DEFAULT now(),
  updated_at   timestamptz NOT NULL DEFAULT now(),
  finished_at  timestamptz
);
CREATE INDEX jobs_user_idx ON jobs (user_id, created_at DESC);

-- Satu kartu aksi per masalah (generate serentak tidak menggandakan kartu)
CREATE UNIQUE INDEX action_cards_problem_uq ON action_cards (problem_id);

-- Penghapusan akun menghapus usaha lewat ON DELETE CASCADE. FK NO ACTION antartabel yang sama-sama
-- ikut terhapus bergantung pada urutan cascade dan dapat menggagalkan penghapusan (ditemukan oleh
-- tes hapus akun dengan data impor CSV). Semua kolomnya nullable, produk hanya dinonaktifkan
-- (bukan dihapus) oleh API, jadi SET NULL aman dan menghilangkan ketergantungan urutan.
ALTER TABLE import_rows DROP CONSTRAINT import_rows_transaction_id_fkey,
  ADD CONSTRAINT import_rows_transaction_id_fkey
  FOREIGN KEY (transaction_id) REFERENCES transactions(id) ON DELETE SET NULL;
ALTER TABLE daily_recaps DROP CONSTRAINT daily_recaps_transaction_id_fkey,
  ADD CONSTRAINT daily_recaps_transaction_id_fkey
  FOREIGN KEY (transaction_id) REFERENCES transactions(id) ON DELETE SET NULL;
ALTER TABLE transaction_items DROP CONSTRAINT transaction_items_item_master_id_fkey,
  ADD CONSTRAINT transaction_items_item_master_id_fkey
  FOREIGN KEY (item_master_id) REFERENCES item_master(id) ON DELETE SET NULL;
ALTER TABLE transaction_items DROP CONSTRAINT transaction_items_product_id_fkey,
  ADD CONSTRAINT transaction_items_product_id_fkey
  FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE SET NULL;

CREATE OR REPLACE FUNCTION list_business_ids()
RETURNS TABLE (id uuid, timezone text)
LANGUAGE sql SECURITY DEFINER SET search_path = public AS
$$ SELECT b.id, b.timezone FROM businesses b $$;
REVOKE ALL ON FUNCTION list_business_ids() FROM PUBLIC;
"""

GRANT_SQL = """
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'bussn_app') THEN
    GRANT SELECT, INSERT, UPDATE ON jobs TO bussn_app;
    GRANT EXECUTE ON FUNCTION list_business_ids() TO bussn_app;
  END IF;
END $$;
"""


def upgrade() -> None:
    op.execute(SQL)
    op.execute(
        "CREATE TRIGGER jobs_set_updated_at BEFORE UPDATE ON jobs "
        "FOR EACH ROW EXECUTE FUNCTION set_updated_at()"
    )
    op.execute(GRANT_SQL)


def downgrade() -> None:
    raise NotImplementedError("Migrasi hanya maju (PRD 7.3)")
