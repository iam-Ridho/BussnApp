"""Tahap 4: masalah, anomali, kartu aksi, rencana growth, pesan chat, dan cache AI.

- problems: satu baris per kemunculan masalah. Indeks unik parsial menjaga hanya satu baris
  berstatus aktif atau diabaikan per (usaha, aturan). `clear_since` mencatat tanggal pertama
  kondisi tidak terpenuhi (selesai setelah 7 hari berturut-turut, PRD 3.8).
- anomalies: `event_key` mencegah anomali kejadian yang sama tercatat dua kali.
- action_cards, growth_plans, chat_messages: tabel dibuat sekarang; endpoint dan penulisnya
  ada di Tahap 5. Enkripsi kolom `chat_messages.content` (AES-256-GCM) juga Tahap 5.
- ai_cache: cache keluaran AI per (usaha, tugas, kunci) agar narasi tidak dibayar dua kali
  untuk versi data yang sama (guardrail G8).

Revision ID: 0006
Revises: 0005
"""

from alembic import op

revision = "0006"
down_revision = "0005"
branch_labels = None
depends_on = None

SCHEMA_SQL = """
CREATE TABLE problems (
  id             uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  business_id    uuid NOT NULL REFERENCES businesses(id) ON DELETE CASCADE,
  rule_id        text NOT NULL REFERENCES rule_config(rule_id),
  severity       text NOT NULL CHECK (severity IN ('Sedang', 'Tinggi')),
  dampak         smallint NOT NULL CHECK (dampak BETWEEN 1 AND 5),
  kemudahan      smallint NOT NULL CHECK (kemudahan BETWEEN 1 AND 5),
  priority       smallint NOT NULL CHECK (priority BETWEEN 1 AND 25),
  rank           smallint CHECK (rank >= 1),
  trigger_value  numeric,
  facts          jsonb NOT NULL DEFAULT '{}',
  status         text NOT NULL DEFAULT 'aktif' CHECK (status IN ('aktif', 'selesai', 'diabaikan')),
  first_seen_at  timestamptz NOT NULL DEFAULT now(),
  resolved_at    timestamptz,
  snoozed_until  date,
  clear_since    date,
  created_at     timestamptz NOT NULL DEFAULT now(),
  updated_at     timestamptz NOT NULL DEFAULT now()
);
CREATE UNIQUE INDEX problems_open_uq ON problems (business_id, rule_id)
  WHERE status IN ('aktif', 'diabaikan');
CREATE INDEX problems_list_idx ON problems (business_id, status, priority DESC);

CREATE TABLE anomalies (
  id             uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  business_id    uuid NOT NULL REFERENCES businesses(id) ON DELETE CASCADE,
  code           text NOT NULL REFERENCES rule_config(rule_id),
  severity       text NOT NULL CHECK (severity IN ('Sedang', 'Tinggi')),
  transaction_id uuid REFERENCES transactions(id) ON DELETE SET NULL,
  receipt_id     uuid REFERENCES receipts(id) ON DELETE SET NULL,
  item_master_id uuid REFERENCES item_master(id) ON DELETE SET NULL,
  event_key      text NOT NULL,
  facts          jsonb NOT NULL DEFAULT '{}',
  status         text NOT NULL DEFAULT 'baru' CHECK (status IN ('baru', 'wajar', 'salah_catat')),
  created_at     timestamptz NOT NULL DEFAULT now(),
  updated_at     timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT anomalies_event_uq UNIQUE (business_id, code, event_key)
);
CREATE INDEX anomalies_list_idx ON anomalies (business_id, status, created_at DESC);

CREATE TABLE action_cards (
  id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  business_id      uuid NOT NULL REFERENCES businesses(id) ON DELETE CASCADE,
  problem_id       uuid NOT NULL REFERENCES problems(id) ON DELETE CASCADE,
  title            text NOT NULL,
  steps            jsonb NOT NULL DEFAULT '[]',
  why              text NOT NULL DEFAULT '',
  rank             smallint NOT NULL CHECK (rank >= 1),
  target_date      date,
  status           text NOT NULL DEFAULT 'belum_mulai'
                     CHECK (status IN ('belum_mulai', 'dikerjakan', 'selesai', 'dilewati')),
  verified_by_data boolean NOT NULL DEFAULT false,
  created_at       timestamptz NOT NULL DEFAULT now(),
  updated_at       timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX action_cards_list_idx ON action_cards (business_id, status, rank);

CREATE TABLE growth_plans (
  id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  business_id   uuid NOT NULL REFERENCES businesses(id) ON DELETE CASCADE,
  goal          text NOT NULL CHECK (goal IN ('tambah_alat', 'buka_cabang', 'tambah_stok')),
  investasi_min bigint NOT NULL CHECK (investasi_min > 0),
  investasi_maks bigint NOT NULL CHECK (investasi_maks >= investasi_min),
  assumptions   jsonb NOT NULL DEFAULT '{}',
  projection    jsonb NOT NULL DEFAULT '{}',
  plan          jsonb,
  data_version  bigint NOT NULL,
  created_at    timestamptz NOT NULL DEFAULT now(),
  updated_at    timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX growth_plans_list_idx ON growth_plans (business_id, created_at DESC);

CREATE TABLE chat_messages (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  business_id uuid NOT NULL REFERENCES businesses(id) ON DELETE CASCADE,
  role        text NOT NULL CHECK (role IN ('user', 'assistant')),
  content     text NOT NULL,
  scope       text CHECK (scope IN ('in_scope', 'out_of_scope')),
  fact_refs   jsonb NOT NULL DEFAULT '[]',
  created_at  timestamptz NOT NULL DEFAULT now(),
  updated_at  timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX chat_messages_list_idx ON chat_messages (business_id, created_at DESC);

CREATE TABLE ai_cache (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  business_id uuid NOT NULL REFERENCES businesses(id) ON DELETE CASCADE,
  task        text NOT NULL,
  cache_key   text NOT NULL,
  response    jsonb NOT NULL,
  created_at  timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT ai_cache_uq UNIQUE (business_id, task, cache_key)
);
"""

RLS_SQL = """
ALTER TABLE {t} ENABLE ROW LEVEL SECURITY;
ALTER TABLE {t} FORCE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON {t}
  USING      (business_id = nullif(current_setting('app.business_id', true), '')::uuid)
  WITH CHECK (business_id = nullif(current_setting('app.business_id', true), '')::uuid);
"""

TABLES = ["problems", "anomalies", "action_cards", "growth_plans", "chat_messages", "ai_cache"]
UPDATED_AT = ["problems", "anomalies", "action_cards", "growth_plans", "chat_messages"]

GRANT_SQL = """
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'bussn_app') THEN
    GRANT SELECT, INSERT, UPDATE, DELETE ON
      problems, anomalies, action_cards, growth_plans, chat_messages, ai_cache TO bussn_app;
  END IF;
END $$;
"""


def upgrade() -> None:
    op.execute(SCHEMA_SQL)
    for t in UPDATED_AT:
        op.execute(
            f"CREATE TRIGGER {t}_set_updated_at BEFORE UPDATE ON {t} "
            "FOR EACH ROW EXECUTE FUNCTION set_updated_at()"
        )
    for t in TABLES:
        op.execute(RLS_SQL.format(t=t))
    op.execute(GRANT_SQL)


def downgrade() -> None:
    raise NotImplementedError("Migrasi hanya maju (PRD 7.3)")
