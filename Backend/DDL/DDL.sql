-- =====================================================================
-- BROVIAL · Schema (DDL) – vollständiger, aktueller Stand für eine Neuinstallation.
--
-- Die Datei legt KEINE Datenbank an und wählt keine aus: sie wird in die
-- Datenbank importiert, die beim Aufruf gewählt ist (Shared Hosting:
-- Datenbank im Hosting-Panel anlegen, in phpMyAdmin auswählen, „Importieren“).
--   Kommandozeile:  mysql -u USER -p DATENBANK < Backend/DDL/DDL.sql
--   danach:         mysql -u USER -p DATENBANK < Backend/DML/DML.sql
--
-- Enthält bereits alle Migrationen (Backend/DDL/migrations/001–005). Diese
-- werden nur gebraucht, um eine ÄLTERE bestehende Datenbank zu aktualisieren.
-- Erfordert MySQL 8.0.19+ oder MariaDB 10.4+ (CHECK-Constraints werden erzwungen).
-- Alle Tabellen nutzen IF NOT EXISTS: ein erneuter Lauf löscht keine Daten.
-- =====================================================================


SET NAMES utf8mb4;

-- ---------------------------------------------------------------------
-- Benutzer (Kunden, Admins, Mitarbeiter-Logins)
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS users (
    id              INT UNSIGNED NOT NULL AUTO_INCREMENT,
    role            ENUM('customer','admin','employee') NOT NULL DEFAULT 'customer',
    first_name      VARCHAR(100) NOT NULL,
    last_name       VARCHAR(100) NOT NULL,
    email           VARCHAR(190) NOT NULL,
    password_hash   VARCHAR(255) NOT NULL,
    phone           VARCHAR(40)  NULL,
    company         VARCHAR(150) NULL,
    street          VARCHAR(150) NULL,
    zip             VARCHAR(10)  NULL,
    city            VARCHAR(100) NULL,
    is_active       TINYINT(1)   NOT NULL DEFAULT 1,
    -- Request sent without an account: no usable password; registering on the
    -- sending device (SHA-256 of its claim token) turns it into a normal account.
    is_guest        TINYINT(1)   NOT NULL DEFAULT 0,
    guest_claim_hash CHAR(64)    NULL,
    last_login_at   DATETIME     NULL,
    created_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uq_users_email (email),
    KEY idx_users_role (role)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------
-- Mitarbeiter (optional mit eigenem Login über user_id)
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS employees (
    id              INT UNSIGNED NOT NULL AUTO_INCREMENT,
    user_id         INT UNSIGNED NULL,
    first_name      VARCHAR(100) NOT NULL,
    last_name       VARCHAR(100) NOT NULL,
    email           VARCHAR(190) NULL,
    phone           VARCHAR(40)  NULL,
    position        VARCHAR(100) NULL,
    hourly_rate     DECIMAL(10,2) NULL,
    calendar_color  CHAR(7)      NOT NULL DEFAULT '#FFC400',
    is_active       TINYINT(1)   NOT NULL DEFAULT 1,
    created_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uq_employees_user (user_id),
    KEY idx_employees_active (is_active),
    CONSTRAINT fk_employees_user FOREIGN KEY (user_id) REFERENCES users (id)
        ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------
-- Dienstleistungen (Gewerke)
-- Malerarbeiten / Streichen sind KEINE buchbaren Einzelleistungen:
-- der CHECK verhindert, dass sie als Leistung angelegt werden.
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS services (
    id              INT UNSIGNED NOT NULL AUTO_INCREMENT,
    name            VARCHAR(120) NOT NULL,
    slug            VARCHAR(120) NOT NULL,
    icon            VARCHAR(64)  NOT NULL DEFAULT 'handyman',
    short_description VARCHAR(255) NULL,
    description     TEXT         NULL,
    sort_order      INT          NOT NULL DEFAULT 0,
    is_active       TINYINT(1)   NOT NULL DEFAULT 1,
    created_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uq_services_slug (slug),
    KEY idx_services_active_sort (is_active, sort_order),
    CONSTRAINT chk_services_no_painting CHECK (
        name NOT LIKE '%maler%' AND name NOT LIKE '%streich%'
        AND slug NOT LIKE '%maler%' AND slug NOT LIKE '%streich%'
    ),
    CONSTRAINT chk_services_text_no_painting CHECK (
        (short_description IS NULL OR (short_description NOT LIKE '%maler%' AND short_description NOT LIKE '%streich%'))
        AND (description IS NULL OR (description NOT LIKE '%maler%' AND description NOT LIKE '%streich%'))
    )
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------
-- Dynamische Fragen je Gewerk
-- unit: Mengeneinheit für number-Felder (m2 = m², m = Meter, stueck = Stück)
-- category: steuert die Gruppierung im Formular
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS questions (
    id              INT UNSIGNED NOT NULL AUTO_INCREMENT,
    service_id      INT UNSIGNED NOT NULL,
    label           VARCHAR(255) NOT NULL,
    help_text       VARCHAR(500) NULL,
    placeholder     VARCHAR(255) NULL,
    field_type      ENUM('single_choice','multi_choice','number','text','textarea','boolean','date') NOT NULL,
    category        ENUM('allgemein','menge','material') NOT NULL DEFAULT 'allgemein',
    unit            ENUM('m2','m','stueck') NULL,
    min_value       DECIMAL(12,2) NULL,
    max_value       DECIMAL(12,2) NULL,
    is_required     TINYINT(1)   NOT NULL DEFAULT 0,
    sort_order      INT          NOT NULL DEFAULT 0,
    is_active       TINYINT(1)   NOT NULL DEFAULT 1,
    created_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    KEY idx_questions_service_sort (service_id, is_active, sort_order),
    CONSTRAINT fk_questions_service FOREIGN KEY (service_id) REFERENCES services (id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT chk_questions_unit CHECK (unit IS NULL OR field_type = 'number'),
    CONSTRAINT chk_questions_range CHECK (min_value IS NULL OR max_value IS NULL OR min_value <= max_value),
    CONSTRAINT chk_questions_no_painting CHECK (
        label NOT LIKE '%maler%' AND label NOT LIKE '%streich%'
        AND (help_text IS NULL OR (help_text NOT LIKE '%maler%' AND help_text NOT LIKE '%streich%'))
        AND (placeholder IS NULL OR (placeholder NOT LIKE '%maler%' AND placeholder NOT LIKE '%streich%'))
    )
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS question_options (
    id              INT UNSIGNED NOT NULL AUTO_INCREMENT,
    question_id     INT UNSIGNED NOT NULL,
    label           VARCHAR(255) NOT NULL,
    value           VARCHAR(120) NOT NULL,
    sort_order      INT          NOT NULL DEFAULT 0,
    is_active       TINYINT(1)   NOT NULL DEFAULT 1,
    created_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uq_question_options_value (question_id, value),
    KEY idx_question_options_sort (question_id, is_active, sort_order),
    CONSTRAINT fk_question_options_question FOREIGN KEY (question_id) REFERENCES questions (id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT chk_options_no_painting CHECK (
        label NOT LIKE '%maler%' AND label NOT LIKE '%streich%'
    ),
    CONSTRAINT chk_options_value_no_painting CHECK (
        value NOT LIKE '%maler%' AND value NOT LIKE '%streich%'
    )
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------
-- Anfragen (Aufträge) und Statusworkflow
-- neu → angebot_erstellt → angenommen → geplant → in_arbeit → abgeschlossen (→ storniert)
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS requests (
    id              INT UNSIGNED NOT NULL AUTO_INCREMENT,
    request_number  VARCHAR(20)  NOT NULL,
    customer_id     INT UNSIGNED NOT NULL,
    title           VARCHAR(200) NOT NULL,
    description     TEXT         NULL,
    street          VARCHAR(150) NULL,
    zip             VARCHAR(10)  NULL,
    city            VARCHAR(100) NULL,
    preferred_date  DATE         NULL,
    status          ENUM('neu','angebot_erstellt','angenommen','geplant','in_arbeit','abgeschlossen','storniert') NOT NULL DEFAULT 'neu',
    created_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uq_requests_number (request_number),
    KEY idx_requests_customer (customer_id, created_at),
    KEY idx_requests_status (status, created_at),
    CONSTRAINT fk_requests_customer FOREIGN KEY (customer_id) REFERENCES users (id)
        ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Mehrfachauswahl: eine Anfrage kann mehrere Gewerke enthalten
CREATE TABLE IF NOT EXISTS request_services (
    id              INT UNSIGNED NOT NULL AUTO_INCREMENT,
    request_id      INT UNSIGNED NOT NULL,
    service_id      INT UNSIGNED NOT NULL,
    note            VARCHAR(500) NULL,
    created_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uq_request_services (request_id, service_id),
    KEY idx_request_services_service (service_id),
    CONSTRAINT fk_request_services_request FOREIGN KEY (request_id) REFERENCES requests (id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_request_services_service FOREIGN KEY (service_id) REFERENCES services (id)
        ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Antworten auf dynamische Fragen.
-- Auswahlfragen: eine Zeile je gewählter Option (option_id gesetzt).
-- Übrige Typen: genau eine Zeile mit dem passenden value_*-Feld.
CREATE TABLE IF NOT EXISTS request_answers (
    id              INT UNSIGNED NOT NULL AUTO_INCREMENT,
    request_id      INT UNSIGNED NOT NULL,
    question_id     INT UNSIGNED NOT NULL,
    option_id       INT UNSIGNED NULL,
    value_text      TEXT         NULL,
    value_number    DECIMAL(12,2) NULL,
    value_bool      TINYINT(1)   NULL,
    value_date      DATE         NULL,
    unit            ENUM('m2','m','stueck') NULL,
    created_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uq_request_answers_option (request_id, question_id, option_id),
    KEY idx_request_answers_question (question_id),
    KEY idx_request_answers_option (option_id),
    CONSTRAINT fk_request_answers_request FOREIGN KEY (request_id) REFERENCES requests (id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_request_answers_question FOREIGN KEY (question_id) REFERENCES questions (id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_request_answers_option FOREIGN KEY (option_id) REFERENCES question_options (id)
        ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Foto- und Video-Uploads (Dateien liegen in Backend/uploads)
CREATE TABLE IF NOT EXISTS request_media (
    id              INT UNSIGNED NOT NULL AUTO_INCREMENT,
    request_id      INT UNSIGNED NOT NULL,
    uploaded_by     INT UNSIGNED NOT NULL,
    media_type      ENUM('image','video') NOT NULL,
    file_path       VARCHAR(255) NOT NULL,
    original_name   VARCHAR(255) NOT NULL,
    mime_type       VARCHAR(100) NOT NULL,
    size_bytes      INT UNSIGNED NOT NULL,
    created_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uq_request_media_path (file_path),
    KEY idx_request_media_request (request_id),
    CONSTRAINT fk_request_media_request FOREIGN KEY (request_id) REFERENCES requests (id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_request_media_user FOREIGN KEY (uploaded_by) REFERENCES users (id)
        ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------
-- Angebote (individuell kalkuliert, MwSt. standardmäßig 19 %)
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS offers (
    id              INT UNSIGNED NOT NULL AUTO_INCREMENT,
    offer_number    VARCHAR(20)  NOT NULL,
    request_id      INT UNSIGNED NOT NULL,
    created_by      INT UNSIGNED NULL,
    status          ENUM('entwurf','gesendet','angenommen','abgelehnt','abgelaufen') NOT NULL DEFAULT 'entwurf',
    valid_until     DATE         NULL,
    notes           TEXT         NULL,
    subtotal        DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    discount_percent DECIMAL(5,2) NOT NULL DEFAULT 0.00,
    discount_amount DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    net_total       DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    vat_rate        DECIMAL(5,2) NOT NULL DEFAULT 19.00,
    vat_amount      DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    gross_total     DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    sent_at         DATETIME     NULL,
    responded_at    DATETIME     NULL,
    created_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uq_offers_number (offer_number),
    KEY idx_offers_request (request_id, status),
    KEY idx_offers_created_by (created_by),
    CONSTRAINT fk_offers_request FOREIGN KEY (request_id) REFERENCES requests (id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_offers_created_by FOREIGN KEY (created_by) REFERENCES users (id)
        ON DELETE SET NULL ON UPDATE CASCADE,
    CONSTRAINT chk_offers_discount CHECK (discount_percent BETWEEN 0 AND 100),
    CONSTRAINT chk_offers_vat CHECK (vat_rate BETWEEN 0 AND 100)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS offer_items (
    id              INT UNSIGNED NOT NULL AUTO_INCREMENT,
    offer_id        INT UNSIGNED NOT NULL,
    service_id      INT UNSIGNED NULL,
    position        INT UNSIGNED NOT NULL DEFAULT 1,
    item_type       ENUM('leistung','material','sonstiges') NOT NULL DEFAULT 'leistung',
    description     VARCHAR(500) NOT NULL,
    quantity        DECIMAL(12,2) NOT NULL DEFAULT 1.00,
    unit            ENUM('m2','m','stueck','std','pauschal') NOT NULL DEFAULT 'stueck',
    unit_price      DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    total           DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    created_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    KEY idx_offer_items_offer (offer_id, position),
    KEY idx_offer_items_service (service_id),
    CONSTRAINT fk_offer_items_offer FOREIGN KEY (offer_id) REFERENCES offers (id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_offer_items_service FOREIGN KEY (service_id) REFERENCES services (id)
        ON DELETE SET NULL ON UPDATE CASCADE,
    CONSTRAINT chk_offer_items_quantity CHECK (quantity >= 0),
    CONSTRAINT chk_offer_items_price CHECK (unit_price >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------
-- Termine
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS appointments (
    id              INT UNSIGNED NOT NULL AUTO_INCREMENT,
    request_id      INT UNSIGNED NULL,
    customer_id     INT UNSIGNED NULL,
    employee_id     INT UNSIGNED NULL,
    created_by      INT UNSIGNED NULL,
    title           VARCHAR(200) NOT NULL,
    starts_at       DATETIME     NOT NULL,
    ends_at         DATETIME     NOT NULL,
    status          ENUM('angefragt','bestaetigt','abgesagt','erledigt') NOT NULL DEFAULT 'angefragt',
    notes           TEXT         NULL,
    inspection_street VARCHAR(190) NULL,
    inspection_zip    CHAR(5)      NULL,
    inspection_city   VARCHAR(100) NULL,
    inspection_name   VARCHAR(190) NULL,
    inspection_phone  VARCHAR(40) NULL,
    inspection_email  VARCHAR(190) NULL,
    created_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    KEY idx_appointments_starts (starts_at),
    KEY idx_appointments_employee (employee_id, starts_at),
    KEY idx_appointments_customer (customer_id, starts_at),
    KEY idx_appointments_request (request_id),
    KEY idx_appointments_created_by (created_by),
    CONSTRAINT fk_appointments_request FOREIGN KEY (request_id) REFERENCES requests (id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_appointments_customer FOREIGN KEY (customer_id) REFERENCES users (id)
        ON DELETE SET NULL ON UPDATE CASCADE,
    CONSTRAINT fk_appointments_employee FOREIGN KEY (employee_id) REFERENCES employees (id)
        ON DELETE SET NULL ON UPDATE CASCADE,
    CONSTRAINT fk_appointments_created_by FOREIGN KEY (created_by) REFERENCES users (id)
        ON DELETE SET NULL ON UPDATE CASCADE,
    CONSTRAINT chk_appointments_time CHECK (ends_at > starts_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------
-- Chat je Anfrage
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS messages (
    id              INT UNSIGNED NOT NULL AUTO_INCREMENT,
    request_id      INT UNSIGNED NOT NULL,
    sender_id       INT UNSIGNED NOT NULL,
    body            TEXT         NOT NULL,
    read_at         DATETIME     NULL,
    created_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    KEY idx_messages_request (request_id, created_at),
    KEY idx_messages_sender (sender_id),
    CONSTRAINT fk_messages_request FOREIGN KEY (request_id) REFERENCES requests (id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_messages_sender FOREIGN KEY (sender_id) REFERENCES users (id)
        ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------
-- Benachrichtigungen
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS notifications (
    id              INT UNSIGNED NOT NULL AUTO_INCREMENT,
    user_id         INT UNSIGNED NOT NULL,
    type            VARCHAR(50)  NOT NULL,
    title           VARCHAR(200) NOT NULL,
    body            VARCHAR(1000) NULL,
    link            VARCHAR(255) NULL,
    read_at         DATETIME     NULL,
    created_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    KEY idx_notifications_user (user_id, read_at, created_at),
    CONSTRAINT fk_notifications_user FOREIGN KEY (user_id) REFERENCES users (id)
        ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------
-- Rechnungen
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS invoices (
    id              INT UNSIGNED NOT NULL AUTO_INCREMENT,
    invoice_number  VARCHAR(20)  NOT NULL,
    request_id      INT UNSIGNED NOT NULL,
    offer_id        INT UNSIGNED NULL,
    cancels_invoice_id INT UNSIGNED NULL,   -- Stornorechnung: die stornierte Rechnung
    customer_id     INT UNSIGNED NOT NULL,
    created_by      INT UNSIGNED NULL,
    -- storno = Stornorechnung (eigene Nummer, negative Beträge); storniert = aufgehobene Rechnung
    status          ENUM('entwurf','offen','bezahlt','ueberfaellig','storniert','storno') NOT NULL DEFAULT 'offen',
    issue_date      DATE         NOT NULL,
    due_date        DATE         NOT NULL,
    subtotal        DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    discount_amount DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    net_total       DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    vat_rate        DECIMAL(5,2) NOT NULL DEFAULT 19.00,
    vat_amount      DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    gross_total     DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    service_date    DATE         NULL,      -- Leistungsdatum (§ 14 UStG)
    discount_percent DECIMAL(5,2) NOT NULL DEFAULT 0.00,
    notes           TEXT         NULL,
    cancel_reason   VARCHAR(500) NULL,
    pdf_path        VARCHAR(255) NULL,
    paid_at         DATETIME     NULL,
    created_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uq_invoices_number (invoice_number),
    UNIQUE KEY uq_invoices_cancels (cancels_invoice_id),
    KEY idx_invoices_customer (customer_id, issue_date),
    KEY idx_invoices_request (request_id),
    KEY idx_invoices_offer (offer_id),
    KEY idx_invoices_status (status, due_date),
    KEY idx_invoices_created_by (created_by),
    CONSTRAINT fk_invoices_request FOREIGN KEY (request_id) REFERENCES requests (id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_invoices_offer FOREIGN KEY (offer_id) REFERENCES offers (id)
        ON DELETE SET NULL ON UPDATE CASCADE,
    CONSTRAINT fk_invoices_cancels FOREIGN KEY (cancels_invoice_id) REFERENCES invoices (id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_invoices_customer FOREIGN KEY (customer_id) REFERENCES users (id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_invoices_created_by FOREIGN KEY (created_by) REFERENCES users (id)
        ON DELETE SET NULL ON UPDATE CASCADE,
    CONSTRAINT chk_invoices_dates CHECK (due_date >= issue_date)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS invoice_items (
    id              INT UNSIGNED NOT NULL AUTO_INCREMENT,
    invoice_id      INT UNSIGNED NOT NULL,
    service_id      INT UNSIGNED NULL,
    position        INT UNSIGNED NOT NULL DEFAULT 1,
    item_type       ENUM('leistung','material','sonstiges') NOT NULL DEFAULT 'leistung',
    description     VARCHAR(500) NOT NULL,
    quantity        DECIMAL(12,2) NOT NULL DEFAULT 1.00,
    unit            ENUM('m2','m','stueck','std','pauschal') NOT NULL DEFAULT 'stueck',
    unit_price      DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    total           DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    created_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    KEY idx_invoice_items_invoice (invoice_id, position),
    KEY idx_invoice_items_service (service_id),
    CONSTRAINT fk_invoice_items_invoice FOREIGN KEY (invoice_id) REFERENCES invoices (id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_invoice_items_service FOREIGN KEY (service_id) REFERENCES services (id)
        ON DELETE SET NULL ON UPDATE CASCADE,
    CONSTRAINT chk_invoice_items_quantity CHECK (quantity <> 0),   -- negativ nur in Stornorechnungen
    CONSTRAINT chk_invoice_items_price CHECK (unit_price >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------
-- Bewertungen (1–5 Sterne, eine Bewertung je Auftrag und Kunde)
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS reviews (
    id              INT UNSIGNED NOT NULL AUTO_INCREMENT,
    request_id      INT UNSIGNED NOT NULL,
    customer_id     INT UNSIGNED NOT NULL,
    rating          TINYINT UNSIGNED NOT NULL,
    comment         TEXT         NULL,
    is_published    TINYINT(1)   NOT NULL DEFAULT 1,
    created_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uq_reviews_request_customer (request_id, customer_id),
    KEY idx_reviews_customer (customer_id),
    CONSTRAINT fk_reviews_request FOREIGN KEY (request_id) REFERENCES requests (id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_reviews_customer FOREIGN KEY (customer_id) REFERENCES users (id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT chk_reviews_rating CHECK (rating BETWEEN 1 AND 5)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------
-- Referenzen ("Unsere Arbeiten"): fertige Aufträge mit Fotos, vom Admin gepflegt.
-- Wie im Katalog lehnt die Datenbank Malerarbeiten / Streichen ab.
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS projects (
    id              INT UNSIGNED NOT NULL AUTO_INCREMENT,
    title           VARCHAR(150) NOT NULL,
    description     TEXT         NULL,
    service_id      INT UNSIGNED NULL,
    city            VARCHAR(100) NULL,
    completed_on    DATE         NULL,
    is_published    TINYINT(1)   NOT NULL DEFAULT 0,
    sort_order      INT          NOT NULL DEFAULT 0,
    created_by      INT UNSIGNED NULL,
    created_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    KEY idx_projects_published (is_published, sort_order),
    KEY idx_projects_service (service_id),
    KEY idx_projects_created_by (created_by),
    CONSTRAINT fk_projects_service FOREIGN KEY (service_id) REFERENCES services (id)
        ON DELETE SET NULL ON UPDATE CASCADE,
    CONSTRAINT fk_projects_created_by FOREIGN KEY (created_by) REFERENCES users (id)
        ON DELETE SET NULL ON UPDATE CASCADE,
    CONSTRAINT chk_projects_no_painting CHECK (
        title NOT LIKE '%maler%' AND title NOT LIKE '%streich%'
        AND (description IS NULL OR (description NOT LIKE '%maler%' AND description NOT LIKE '%streich%'))
    )
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS project_images (
    id              INT UNSIGNED NOT NULL AUTO_INCREMENT,
    project_id      INT UNSIGNED NOT NULL,
    file_path       VARCHAR(255) NOT NULL,   -- resized photo (max 1920 px), random name
    thumb_path      VARCHAR(255) NOT NULL,   -- preview (max 640 px)
    mime_type       VARCHAR(50)  NOT NULL,
    width           INT UNSIGNED NOT NULL,
    height          INT UNSIGNED NOT NULL,
    file_size       INT UNSIGNED NOT NULL,
    caption         VARCHAR(255) NULL,
    sort_order      INT          NOT NULL DEFAULT 0,
    created_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    KEY idx_project_images_project (project_id, sort_order),
    CONSTRAINT fk_project_images_project FOREIGN KEY (project_id) REFERENCES projects (id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT chk_project_images_no_painting CHECK (
        caption IS NULL OR (caption NOT LIKE '%maler%' AND caption NOT LIKE '%streich%')
    )
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------
-- Login-Versuche (Rate Limiting: Sperre nach zu vielen Fehlversuchen)
-- Fehlversuche werden bei erfolgreichem Login für E-Mail + IP gelöscht.
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS login_attempts (
    id              BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    email           VARCHAR(190) NOT NULL,
    ip_address      VARCHAR(45)  NOT NULL,
    created_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    KEY idx_login_attempts_email_ip (email, ip_address, created_at),
    KEY idx_login_attempts_created (created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
