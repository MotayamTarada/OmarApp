-- BROVIAL migration 004: portfolio ("Referenzen" / "Unsere Arbeiten").
-- The admin publishes finished jobs with photos and a description; the public
-- page shows them. Like the catalog, the database refuses Malerarbeiten /
-- Streichen in titles, descriptions and captions.
--
-- Only for databases created before 2026-12-01 (DDL.sql already contains
-- these tables). Run once against the BROVIAL database, e.g.:
--   mysql -u USER -p DATABASE < Backend/DDL/migrations/004_portfolio.sql
-- (phpMyAdmin: select the database, Import this file.)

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
