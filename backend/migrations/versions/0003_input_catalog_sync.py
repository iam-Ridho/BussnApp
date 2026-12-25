"""Input struk, transaksi, impor CSV, katalog, stok, agregat harian, dan ai_events.

Revision ID: 0003
Revises: 0002
"""

from alembic import op

revision = "0003"
down_revision = "0002"
branch_labels = None
depends_on = None

TENANT_TABLES = {
    "receipts": "business_id",
    "imports": "business_id",
    "daily_recaps": "business_id",
    "streaks": "business_id",
    "daily_aggregates": "business_id",
    "products": "business_id",
    "item_master": "business_id",
    "ai_events": "business_id",
}

UPDATED_AT_TABLES = [
    "receipts",
    "imports",
    "import_rows",
    "daily_recaps",
    "streaks",
    "daily_aggregates",
    "products",
    "item_master",
    "item_aliases",
    "recipes",
    "transaction_items",
]

SCHEMA_SQL = """
CREATE TABLE receipts (
  id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  business_id      uuid NOT NULL REFERENCES businesses(id) ON DELETE CASCADE,
  image_key        text,
  image_phash      bigint,
  merchant         text,
  merchant_norm    text,
  receipt_date     date,
  total            bigint CHECK (total IS NULL OR total >= 0),
  ocr_json         jsonb,
  status           text NOT NULL DEFAULT 'scanned'
                     CHECK (status IN ('scanned', 'confirmed', 'discarded')),
  duplicate_of     uuid REFERENCES receipts(id),
  confirmed_at     timestamptz,
  image_deleted_at timestamptz,
  created_at       timestamptz NOT NULL DEFAULT now(),
  updated_at       timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX receipts_lookup_idx ON receipts (business_id, receipt_date, total);

CREATE TABLE imports (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  business_id uuid NOT NULL REFERENCES businesses(id) ON DELETE CASCADE,
  filename    text NOT NULL,
  row_count   integer NOT NULL CHECK (row_count >= 0),
  status      text NOT NULL DEFAULT 'preview' CHECK (status IN ('preview', 'committed')),
  created_at  timestamptz NOT NULL DEFAULT now(),
  updated_at  timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX imports_business_idx ON imports (business_id, created_at DESC);

CREATE TABLE import_rows (
  id             uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  import_id      uuid NOT NULL REFERENCES imports(id) ON DELETE CASCADE,
  row_hash       text NOT NULL,
  occurred_on    date NOT NULL,
  description    text NOT NULL,
  direction      text NOT NULL CHECK (direction IN ('debit', 'kredit')),
  amount         bigint NOT NULL CHECK (amount > 0),
  match_status   text NOT NULL CHECK (match_status IN ('cocok', 'belum_tercatat', 'duplikat')),
  transaction_id uuid REFERENCES transactions(id),
  created_at     timestamptz NOT NULL DEFAULT now(),
  updated_at     timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT import_rows_hash_uq UNIQUE (import_id, row_hash)
);

CREATE TABLE daily_recaps (
  id             uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  business_id    uuid NOT NULL REFERENCES businesses(id) ON DELETE CASCADE,
  recap_date     date NOT NULL,
  total          bigint NOT NULL CHECK (total >= 0),
  transaction_id uuid REFERENCES transactions(id),
  created_at     timestamptz NOT NULL DEFAULT now(),
  updated_at     timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT daily_recaps_uq UNIQUE (business_id, recap_date)
);

CREATE TABLE streaks (
  business_id    uuid PRIMARY KEY REFERENCES businesses(id) ON DELETE CASCADE,
  current        integer NOT NULL DEFAULT 0,
  longest        integer NOT NULL DEFAULT 0,
  last_logged_on date,
  created_at     timestamptz NOT NULL DEFAULT now(),
  updated_at     timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE daily_aggregates (
  business_id         uuid NOT NULL REFERENCES businesses(id) ON DELETE CASCADE,
  day                 date NOT NULL,
  sales               bigint NOT NULL DEFAULT 0,
  expense_by_category jsonb NOT NULL DEFAULT '{}',
  cash_in             bigint NOT NULL DEFAULT 0,
  cash_out            bigint NOT NULL DEFAULT 0,
  tx_count            integer NOT NULL DEFAULT 0,
  created_at          timestamptz NOT NULL DEFAULT now(),
  updated_at          timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (business_id, day)
);

CREATE TABLE products (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  business_id  uuid NOT NULL REFERENCES businesses(id) ON DELETE CASCADE,
  name         text NOT NULL,
  price        bigint NOT NULL CHECK (price >= 0),
  kemasan_cost bigint NOT NULL DEFAULT 0 CHECK (kemasan_cost >= 0),
  active       boolean NOT NULL DEFAULT true,
  created_at   timestamptz NOT NULL DEFAULT now(),
  updated_at   timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX products_business_idx ON products (business_id, active);

CREATE TABLE item_master (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  business_id     uuid NOT NULL REFERENCES businesses(id) ON DELETE CASCADE,
  canonical_name  text NOT NULL,
  unit            text NOT NULL DEFAULT 'pcs',
  last_unit_price bigint NOT NULL DEFAULT 0 CHECK (last_unit_price >= 0),
  stock_qty       numeric(12, 3) NOT NULL DEFAULT 0,
  min_stock       numeric(12, 3),
  category_code   text REFERENCES categories(code),
  created_at      timestamptz NOT NULL DEFAULT now(),
  updated_at      timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX item_master_business_idx ON item_master (business_id, canonical_name);

CREATE TABLE item_aliases (
  id             uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  item_master_id uuid NOT NULL REFERENCES item_master(id) ON DELETE CASCADE,
  alias_norm     text NOT NULL,
  source         text NOT NULL DEFAULT 'auto' CHECK (source IN ('auto', 'manual')),
  created_at     timestamptz NOT NULL DEFAULT now(),
  updated_at     timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX item_aliases_item_idx ON item_aliases (item_master_id, alias_norm);

CREATE TABLE recipes (
  id             uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  product_id     uuid NOT NULL REFERENCES products(id) ON DELETE CASCADE,
  item_master_id uuid NOT NULL REFERENCES item_master(id) ON DELETE CASCADE,
  qty_per_unit   numeric(12, 4) NOT NULL CHECK (qty_per_unit > 0),
  created_at     timestamptz NOT NULL DEFAULT now(),
  updated_at     timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT recipes_product_item_uq UNIQUE (product_id, item_master_id)
);

CREATE TABLE transaction_items (
  id             uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  transaction_id uuid NOT NULL REFERENCES transactions(id) ON DELETE CASCADE,
  product_id     uuid REFERENCES products(id),
  item_master_id uuid REFERENCES item_master(id),
  name           text NOT NULL,
  qty            numeric(12, 3) NOT NULL CHECK (qty > 0),
  unit_price     bigint NOT NULL CHECK (unit_price >= 0),
  subtotal       bigint NOT NULL CHECK (subtotal >= 0),
  hpp_snapshot   bigint,
  created_at     timestamptz NOT NULL DEFAULT now(),
  updated_at     timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX transaction_items_tx_idx ON transaction_items (transaction_id);

CREATE TABLE price_history (
  id             uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  item_master_id uuid NOT NULL REFERENCES item_master(id) ON DELETE CASCADE,
  receipt_id     uuid REFERENCES receipts(id) ON DELETE SET NULL,
  unit_price     bigint NOT NULL CHECK (unit_price >= 0),
  occurred_on    date NOT NULL,
  created_at     timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX price_history_item_date_idx ON price_history (item_master_id, occurred_on DESC);

CREATE TABLE stock_movements (
  id             uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  item_master_id uuid NOT NULL REFERENCES item_master(id) ON DELETE CASCADE,
  delta          numeric(12, 3) NOT NULL,
  reason         text NOT NULL CHECK (reason IN ('opening', 'purchase', 'sale', 'adjust')),
  transaction_id uuid REFERENCES transactions(id) ON DELETE SET NULL,
  occurred_on    date NOT NULL,
  created_at     timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX stock_movements_item_date_idx ON stock_movements (item_master_id, occurred_on DESC);

CREATE TABLE ai_events (
  id             uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  business_id    uuid NOT NULL REFERENCES businesses(id) ON DELETE CASCADE,
  task           text NOT NULL,
  provider       text NOT NULL,
  model          text NOT NULL,
  prompt_version text NOT NULL,
  status         text NOT NULL CHECK (status IN ('ok', 'fallback', 'error')),
  error_code     text,
  latency_ms     integer NOT NULL DEFAULT 0,
  tokens_in      integer NOT NULL DEFAULT 0,
  tokens_out     integer NOT NULL DEFAULT 0,
  cost_micro_usd bigint NOT NULL DEFAULT 0,
  prompt_hash    text,
  violations     jsonb,
  created_at     timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX ai_events_business_idx ON ai_events (business_id, created_at DESC);

ALTER TABLE transactions
  ADD CONSTRAINT transactions_receipt_fk
    FOREIGN KEY (receipt_id) REFERENCES receipts(id) ON DELETE SET NULL,
  ADD CONSTRAINT transactions_import_row_fk
    FOREIGN KEY (import_row_id) REFERENCES import_rows(id) ON DELETE SET NULL;
"""

RLS_SQL = """
ALTER TABLE {t} ENABLE ROW LEVEL SECURITY;
ALTER TABLE {t} FORCE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON {t}
  USING      ({c} = nullif(current_setting('app.business_id', true), '')\\:\\:uuid)
  WITH CHECK ({c} = nullif(current_setting('app.business_id', true), '')\\:\\:uuid);
"""


def upgrade() -> None:
    op.execute(SCHEMA_SQL)
    for t in UPDATED_AT_TABLES:
        op.execute(
            f"CREATE TRIGGER {t}_set_updated_at BEFORE UPDATE ON {t} "
            "FOR EACH ROW EXECUTE FUNCTION set_updated_at()"
        )
    for t, col in TENANT_TABLES.items():
        op.execute(RLS_SQL.format(t=t, c=col))


def downgrade() -> None:
    raise NotImplementedError("Migrasi hanya maju (PRD 7.3)")
