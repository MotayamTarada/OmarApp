-- Contact details for guest inspections, without creating an account.
ALTER TABLE appointments
    ADD COLUMN inspection_name VARCHAR(190) NULL,
    ADD COLUMN inspection_phone VARCHAR(40) NULL,
    ADD COLUMN inspection_email VARCHAR(190) NULL;
