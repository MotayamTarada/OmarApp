-- BROVIAL migration 005: Fliesenarbeiten questions.
--   * "Fliesensockel" becomes a yes/no question ("Fliesensockel gewünscht?")
--     instead of a length in metres, shown with the general questions after
--     "Alte Fliesen entfernen?". Existing answers are kept: a length > 0
--     becomes "Ja", 0 becomes "Nein".
--   * "Fliesenformat" gets the option "Sonstiges".
--
-- Catalog data, not structure: DML.sql already contains these changes for
-- fresh installs. Safe to run more than once. Run against the BROVIAL
-- database, e.g.:
--   mysql -u USER -p DATABASE < Backend/DDL/migrations/005_fliesen_questions.sql
-- (phpMyAdmin: select the database, Import this file.)

-- 1. Existing answers: metres → yes/no (before the question changes type).
UPDATE request_answers a
JOIN questions q ON q.id = a.question_id
SET a.value_bool = IF(a.value_number > 0, 1, 0),
    a.value_number = NULL,
    a.unit = NULL
WHERE q.service_id = 2
  AND q.label = 'Fliesensockel'
  AND q.field_type = 'number';

-- 2. The question itself.
UPDATE questions
SET label = 'Fliesensockel gewünscht?',
    field_type = 'boolean',
    category = 'allgemein',
    unit = NULL,
    min_value = NULL,
    max_value = NULL,
    sort_order = 70
WHERE service_id = 2
  AND label = 'Fliesensockel'
  AND field_type = 'number';

-- 3. "Sonstiges" as the last tile format (only once).
INSERT INTO question_options (question_id, label, value, sort_order, is_active)
SELECT q.id, 'Sonstiges', 'sonstiges', 50, 1
FROM questions q
WHERE q.service_id = 2
  AND q.label = 'Fliesenformat'
  AND NOT EXISTS (
      SELECT 1 FROM question_options o WHERE o.question_id = q.id AND o.value = 'sonstiges'
  );
