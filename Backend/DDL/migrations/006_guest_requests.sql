-- BROVIAL migration 006: requests without an account ("Gastanfragen").
-- A visitor can send a request with name, email and phone only. The API keeps
-- them as a guest customer (is_guest = 1, no usable password). Registering
-- later on the same device turns that guest into a normal account; the
-- device proves it with a one-time claim token whose SHA-256 is stored here.
--
-- Re-runnable: each step checks whether it was already applied. Only needed
-- for databases created before 2026-12-03 (DDL.sql contains these columns).
-- phpMyAdmin: select the database, open the SQL tab and run this file.

SET @sql = IF(EXISTS(SELECT 1 FROM information_schema.COLUMNS
        WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'users' AND COLUMN_NAME = 'is_guest'),
    'DO 0',
    'ALTER TABLE users ADD COLUMN is_guest TINYINT(1) NOT NULL DEFAULT 0 AFTER is_active');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @sql = IF(EXISTS(SELECT 1 FROM information_schema.COLUMNS
        WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'users' AND COLUMN_NAME = 'guest_claim_hash'),
    'DO 0',
    'ALTER TABLE users ADD COLUMN guest_claim_hash CHAR(64) NULL AFTER is_guest');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;
