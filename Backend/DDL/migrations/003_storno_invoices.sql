-- BROVIAL migration 003: cancellation invoices (Stornorechnungen).
-- Cancelling an invoice issues a separate document with its own number
-- (same sequence RE-YYYY-NNNNN), a reference to the original and negative
-- amounts; the original becomes "storniert".
--   * invoices.status gets the value 'storno' (the cancellation document)
--   * invoices.cancels_invoice_id: original invoice (at most one storno each)
--   * invoices.cancel_reason: optional reason, printed on the storno
--   * invoice_items.quantity may be negative (storno lines), but never 0
--
-- Only for databases created before 2026-11-28 (DDL.sql already contains
-- these changes). Run once against the BROVIAL database, e.g.:
--   mysql -u USER -p DATABASE < Backend/DDL/migrations/003_storno_invoices.sql

ALTER TABLE invoices
    MODIFY status ENUM('entwurf','offen','bezahlt','ueberfaellig','storniert','storno') NOT NULL DEFAULT 'offen',
    ADD COLUMN cancels_invoice_id INT UNSIGNED NULL AFTER offer_id,
    ADD COLUMN cancel_reason VARCHAR(500) NULL AFTER notes,
    ADD UNIQUE KEY uq_invoices_cancels (cancels_invoice_id),
    ADD CONSTRAINT fk_invoices_cancels FOREIGN KEY (cancels_invoice_id) REFERENCES invoices (id)
        ON DELETE RESTRICT ON UPDATE CASCADE;

-- DROP CONSTRAINT (not DROP CHECK) works on MySQL 8.0.19+ and MariaDB.
ALTER TABLE invoice_items DROP CONSTRAINT chk_invoice_items_quantity;
ALTER TABLE invoice_items ADD CONSTRAINT chk_invoice_items_quantity CHECK (quantity <> 0);
