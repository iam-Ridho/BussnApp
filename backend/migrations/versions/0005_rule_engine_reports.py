"""Tahap 3: hasil Rule Engine (score_runs, score_snapshots) dan rule_config.

- score_runs: satu baris per hitung ulang (data_version, tanggal acuan, versi konfigurasi);
  tidak pernah diubah, jadi tanpa updated_at. `details` menyimpan sisa respons diagnosis
  (kategori, confidence, break-even, metrik) agar GET /diagnosis dapat dilayani dari cache.
- score_snapshots: snapshot bulanan non-sementara (PRD 3.6). Penulisnya (pekerjaan terjadwal)
  baru dibuat di Tahap 5.
- rule_config: ambang R01-R11 dan A01-A02 (PRD 3.8, 3.9). Hanya dapat diubah lewat migrasi.
- scoring_config: indikator G, E, B diaktifkan karena rumusnya kini ada di Rule Engine.

Revision ID: 0005
Revises: 0004
"""

import sqlalchemy as sa
from alembic import op

revision = "0005"
down_revision = "0004"
branch_labels = None
depends_on = None

SCHEMA_SQL = """
CREATE TABLE rule_config (
  rule_id    text PRIMARY KEY,
  params     jsonb NOT NULL,
  kemudahan  smallint CHECK (kemudahan BETWEEN 1 AND 5),
  enabled    boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE score_runs (
  id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  business_id      uuid NOT NULL REFERENCES businesses(id) ON DELETE CASCADE,
  data_version     bigint NOT NULL,
  as_of            date NOT NULL,
  config_version   integer NOT NULL,
  score            integer NOT NULL CHECK (score BETWEEN 0 AND 100),
  is_provisional   boolean NOT NULL,
  confidence_k     numeric(4, 3) NOT NULL CHECK (confidence_k BETWEEN 0 AND 1),
  confidence_level text NOT NULL CHECK (confidence_level IN ('Rendah', 'Sedang', 'Tinggi')),
  hari_data        integer NOT NULL CHECK (hari_data >= 0),
  n_ind            integer NOT NULL CHECK (n_ind BETWEEN 0 AND 7),
  indicators       jsonb NOT NULL,
  details          jsonb NOT NULL DEFAULT '{}',
  created_at       timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT score_runs_version_uq UNIQUE (business_id, data_version, as_of, config_version)
);
CREATE INDEX score_runs_latest_idx ON score_runs (business_id, created_at DESC);

CREATE TABLE score_snapshots (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  business_id  uuid NOT NULL REFERENCES businesses(id) ON DELETE CASCADE,
  month        date NOT NULL CHECK (extract(day FROM month) = 1),
  score_run_id uuid NOT NULL REFERENCES score_runs(id) ON DELETE CASCADE,
  created_at   timestamptz NOT NULL DEFAULT now(),
  updated_at   timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT score_snapshots_month_uq UNIQUE (business_id, month)
);

-- Semua indikator aktif; bobot tetap dari PRD 3.6 (dinormalkan ulang oleh Rule Engine bila ada
-- indikator yang datanya belum cukup).
UPDATE scoring_config
   SET value = jsonb_build_object(
         'P', true, 'C', true, 'G', true, 'E', true, 'D', true, 'B', true, 'A', true),
       version = version + 1,
       updated_at = now()
 WHERE key = 'enabled';
"""

RLS_SQL = """
ALTER TABLE {t} ENABLE ROW LEVEL SECURITY;
ALTER TABLE {t} FORCE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON {t}
  USING      (business_id = nullif(current_setting('app.business_id', true), '')::uuid)
  WITH CHECK (business_id = nullif(current_setting('app.business_id', true), '')::uuid);
"""

GRANT_SQL = """
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'bussn_app') THEN
    GRANT SELECT, INSERT, UPDATE, DELETE ON score_runs, score_snapshots TO bussn_app;
    GRANT SELECT ON rule_config TO bussn_app;
    REVOKE INSERT, UPDATE, DELETE ON rule_config FROM bussn_app;
  END IF;
END $$;
"""

# (rule_id, params JSON, kemudahan). Titik dua di JSON aman karena memakai bind parameter.
RULES = [
    (
        "R01",
        '{"sedang": -0.04, "tinggi": -0.08, "min_hari_data_paruh": 10, "min_hari_penuh": 90}',
        3,
    ),
    ("R02", '{"sedang": 0.70, "tinggi": 0.80, "potensi_hemat": 0.05}', 3),
    ("R03", '{"sedang": 0.10, "tinggi": 0.25, "dampak": 3}', 4),
    ("R04", '{"dampak": 3}', 4),
    ("R05", '{"sedang": 2, "tinggi": 1, "dampak_sedang": 4, "dampak_tinggi": 5}', 2),
    ("R06", '{"sedang": 1.0, "tinggi": 0.8, "min_cmr": 0.05}', 2),
    ("R07", '{"sedang": 1.25, "tinggi": 1.0, "dampak": 4}', 2),
    ("R08", '{"sedang": 0.50, "tinggi": 0.30, "dampak": 3}', 5),
    ("R09", '{"dampak": 2}', 3),
    ("R10", '{"sedang": -0.10, "tinggi": -0.20}', 2),
    ("R11", '{"margin_rendah_pct": 20, "porsi_omzet_min": 0.30}', 4),
    ("A01", '{"sedang": 1.5, "tinggi": 2.0, "min_hari_data": 21}', None),
    ("A02", '{"sedang": 0.15, "tinggi": 0.30, "min_pembelian_sebelumnya": 2}', None),
]


def upgrade() -> None:
    op.execute(SCHEMA_SQL)
    for t in ("rule_config", "score_snapshots"):
        op.execute(
            f"CREATE TRIGGER {t}_set_updated_at BEFORE UPDATE ON {t} "
            "FOR EACH ROW EXECUTE FUNCTION set_updated_at()"
        )
    for t in ("score_runs", "score_snapshots"):
        op.execute(RLS_SQL.format(t=t))
    bind = op.get_bind()
    for rule_id, params, kemudahan in RULES:
        bind.execute(
            sa.text(
                "INSERT INTO rule_config (rule_id, params, kemudahan) "
                "VALUES (:rid, CAST(:params AS jsonb), :k)"
            ),
            {"rid": rule_id, "params": params, "k": kemudahan},
        )
    op.execute(GRANT_SQL)


def downgrade() -> None:
    raise NotImplementedError("Migrasi hanya maju (PRD 7.3)")
