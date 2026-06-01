-- Migration 033: Add rate_mode to purchase_invoices
-- Tracks whether the invoice was calculated using commission % or tech rates (service/parts separately)
-- Values: 'commission' | 'tech_rate'

ALTER TABLE purchase_invoices
  ADD COLUMN IF NOT EXISTS rate_mode VARCHAR(20) NOT NULL DEFAULT 'commission';

-- Back-fill existing rows: if commission_percent IS NULL or 0, it was generated before tech-rate existed
-- so we leave them as 'commission' (safest default for historical data)
-- No data migration needed — all existing invoices used commission logic
