-- Migration 055: Decouple customer_invoices from purchase_invoices

ALTER TABLE customer_invoices
  ALTER COLUMN purchase_invoice_id DROP NOT NULL;

DO $$
BEGIN
  ALTER TABLE customer_invoices
    DROP CONSTRAINT IF EXISTS customer_invoices_purchase_invoice_id_key;
EXCEPTION WHEN undefined_object THEN NULL;
END$$;

ALTER TABLE customer_invoices
  DROP CONSTRAINT IF EXISTS uq_ci_estimate_id;

ALTER TABLE customer_invoices
  ADD CONSTRAINT uq_ci_estimate_id UNIQUE (estimate_id);

CREATE INDEX IF NOT EXISTS idx_ci_estimate ON customer_invoices(estimate_id);
