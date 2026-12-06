-- Retire the public garden service and keep its historical requests intact.
UPDATE services SET is_active = 0 WHERE slug = 'gartenarbeiten';
