-- BROVIAL migration 002: extend the "no painting" rule of the catalog.
-- Malerarbeiten / Streichen are not offered. Until now the database refused
-- them in service names/slugs and option labels; with the admin catalog
-- editor the rule also covers service descriptions, question texts and
-- option values. The comparison uses the case-insensitive table collation,
-- so "Maler", "MALER" and "Anstreicher" are all refused.
--
-- Only for databases created before 2026-11-28 (DDL.sql already contains
-- these constraints). Run once:
--   mysql -u USER -p DATABASE < Backend/DDL/migrations/002_catalog_no_painting.sql

ALTER TABLE services
    ADD CONSTRAINT chk_services_text_no_painting CHECK (
        (short_description IS NULL OR (short_description NOT LIKE '%maler%' AND short_description NOT LIKE '%streich%'))
        AND (description IS NULL OR (description NOT LIKE '%maler%' AND description NOT LIKE '%streich%'))
    );

ALTER TABLE questions
    ADD CONSTRAINT chk_questions_no_painting CHECK (
        label NOT LIKE '%maler%' AND label NOT LIKE '%streich%'
        AND (help_text IS NULL OR (help_text NOT LIKE '%maler%' AND help_text NOT LIKE '%streich%'))
        AND (placeholder IS NULL OR (placeholder NOT LIKE '%maler%' AND placeholder NOT LIKE '%streich%'))
    );

ALTER TABLE question_options
    ADD CONSTRAINT chk_options_value_no_painting CHECK (
        value NOT LIKE '%maler%' AND value NOT LIKE '%streich%'
    );
