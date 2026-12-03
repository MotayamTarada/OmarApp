-- BROVIAL migration 001: invoice service date, discount rate and notes.
-- Only for databases created before 2026-11-27 (DDL.sql already contains
-- these columns). Run once against the BROVIAL database:
--   mysql -u USER -p DATABASE < Backend/DDL/migrations/001_invoice_details.sql

ALTER TABLE invoices
    ADD COLUMN service_date DATE NULL AFTER gross_total,
    ADD COLUMN discount_percent DECIMAL(5,2) NOT NULL DEFAULT 0.00 AFTER service_date,
    ADD COLUMN notes TEXT NULL AFTER discount_percent;
