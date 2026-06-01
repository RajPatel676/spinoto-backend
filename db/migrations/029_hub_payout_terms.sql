-- ── Migration 029: Hub Payout Terms & PI Payment Schedule ────────────────────

-- 1. Add payout terms to hubs
ALTER TABLE hubs
  ADD COLUMN IF NOT EXISTS payout_terms       VARCHAR(20)  DEFAULT 'net_30'
    CHECK (payout_terms IN ('weekly','fortnightly','net_30','net_60','net_90','net_180','net_365','custom')),
  ADD COLUMN IF NOT EXISTS payout_cycle_days  INTEGER      DEFAULT 30;

COMMENT ON COLUMN hubs.payout_terms      IS 'How often this hub is paid: weekly=7d, fortnightly=14d, net_30=30d, etc.';
COMMENT ON COLUMN hubs.payout_cycle_days IS 'Used when payout_terms=custom. Number of days from PI approval to payout due.';

-- 2. Add payout fields to purchase_invoices
ALTER TABLE purchase_invoices
  ADD COLUMN IF NOT EXISTS payout_due_date   DATE,
  ADD COLUMN IF NOT EXISTS payout_schedule   VARCHAR(10)  DEFAULT 'lump_sum'
    CHECK (payout_schedule IN ('lump_sum','split'));

COMMENT ON COLUMN purchase_invoices.payout_due_date IS 'Date by which hub must be paid — set when PI is approved.';
COMMENT ON COLUMN purchase_invoices.payout_schedule IS 'lump_sum = one payment; split = multiple installments.';

-- 3. Create pi_payment_schedule for split installments
CREATE TABLE IF NOT EXISTS pi_payment_schedule (
  id                   SERIAL        PRIMARY KEY,
  purchase_invoice_id  INTEGER       NOT NULL REFERENCES purchase_invoices(id) ON DELETE CASCADE,
  installment_no       INTEGER       NOT NULL,          -- 1, 2, 3 …
  amount_due           NUMERIC(12,2) NOT NULL,
  due_date             DATE          NOT NULL,
  paid_amount          NUMERIC(12,2) NOT NULL DEFAULT 0,
  status               VARCHAR(15)   NOT NULL DEFAULT 'pending'
    CHECK (status IN ('pending','partially_paid','paid')),
  created_at           TIMESTAMPTZ   NOT NULL DEFAULT NOW(),
  updated_at           TIMESTAMPTZ   NOT NULL DEFAULT NOW(),

  UNIQUE (purchase_invoice_id, installment_no)
);

CREATE INDEX IF NOT EXISTS idx_pi_schedule_pi_id    ON pi_payment_schedule(purchase_invoice_id);
CREATE INDEX IF NOT EXISTS idx_pi_schedule_due_date ON pi_payment_schedule(due_date);
CREATE INDEX IF NOT EXISTS idx_pi_schedule_status   ON pi_payment_schedule(status);
