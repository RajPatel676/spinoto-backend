-- ── Migration 028: Work Execution — estimate work_status & status expansion ──

-- 1. Add work_status column to estimate_items (safe to re-run)
ALTER TABLE estimate_items
  ADD COLUMN IF NOT EXISTS work_status VARCHAR(20) NOT NULL DEFAULT 'pending';

-- 2. Add check constraint on estimate_items.work_status only if it doesn't exist
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'estimate_items_work_status_check'
      AND conrelid = 'estimate_items'::regclass
  ) THEN
    ALTER TABLE estimate_items
      ADD CONSTRAINT estimate_items_work_status_check
        CHECK (work_status IN ('pending', 'in_progress', 'completed'));
  END IF;
END $$;

-- 3. Expand estimates.status check to include work states.
--    The original CREATE TABLE defines this constraint inline (no explicit name),
--    so PostgreSQL may auto-generate a name that differs from 'estimates_status_check'.
--    We therefore find and drop ANY check constraint on the estimates table that
--    references the status column, then add the correct one.

DO $$
DECLARE
  r RECORD;
BEGIN
  -- Drop all existing check constraints on estimates that mention 'status'
  FOR r IN
    SELECT conname
    FROM   pg_constraint
    WHERE  conrelid = 'estimates'::regclass
      AND  contype  = 'c'
      AND  pg_get_constraintdef(oid) LIKE '%status%'
  LOOP
    EXECUTE 'ALTER TABLE estimates DROP CONSTRAINT ' || quote_ident(r.conname);
  END LOOP;

  -- Add the expanded constraint (skip if already present with the canonical name)
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conrelid = 'estimates'::regclass
      AND conname  = 'estimates_status_check'
  ) THEN
    ALTER TABLE estimates ADD CONSTRAINT estimates_status_check
      CHECK (status IN (
        'draft',
        'pending_company_review',
        'sent_to_customer',
        'partially_approved',
        'fully_approved',
        'revision_requested',
        'work_in_progress',
        'work_completed'
      ));
  END IF;
END $$;

COMMENT ON COLUMN estimate_items.work_status
  IS 'Hub work progress: pending → in_progress → completed. Only meaningful for customer_approved=true items.';
