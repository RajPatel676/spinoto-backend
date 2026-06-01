-- Fix: hours_before was INT which rejects 0.5 (30-minute window).
-- Change to NUMERIC(4,2) so 0.5, 2, and 24 all work correctly.
ALTER TABLE appointment_reminder_log
  ALTER COLUMN hours_before TYPE NUMERIC(4,2);
