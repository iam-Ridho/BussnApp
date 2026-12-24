"""Helper fungsi SECURITY DEFINER untuk lookup business_id milik user saat login/me.

Revision ID: 0002
Revises: 0001
"""

from alembic import op

revision = "0002"
down_revision = "0001"
branch_labels = None
depends_on = None

SQL = """
CREATE FUNCTION get_user_business_id(p_user_id uuid) RETURNS uuid
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT id FROM businesses WHERE user_id = p_user_id LIMIT 1;
$$;

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'bussn_app') THEN
    GRANT EXECUTE ON FUNCTION get_user_business_id(uuid) TO bussn_app;
  END IF;
END $$;
"""


def upgrade() -> None:
    op.execute(SQL)


def downgrade() -> None:
    raise NotImplementedError("Migrasi hanya maju (PRD 7.3)")
