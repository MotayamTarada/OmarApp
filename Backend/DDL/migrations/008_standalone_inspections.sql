-- Address fields for inspections that are not tied to an offer request.
ALTER TABLE appointments
    ADD COLUMN inspection_street VARCHAR(190) NULL,
    ADD COLUMN inspection_zip CHAR(5) NULL,
    ADD COLUMN inspection_city VARCHAR(100) NULL;
