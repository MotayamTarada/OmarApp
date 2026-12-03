<?php

declare(strict_types=1);

namespace Brovial\Helpers;

/**
 * Collects field errors and cleaned values, then throws one 422 with all errors.
 *
 *   $data = (new Validator($input))
 *       ->string('first_name', true, 100)
 *       ->email('email')
 *       ->validate();
 */
final class Validator
{
    /** @var array<string,string> */
    private array $errors = [];
    /** @var array<string,mixed> */
    private array $clean = [];

    /** @param array<string,mixed> $input */
    public function __construct(private array $input)
    {
    }

    /** Single-line text. Empty optional fields become null. */
    public function string(string $field, bool $required, int $max, int $min = 0, ?string $pattern = null, string $patternMessage = 'Ungültiges Format.'): self
    {
        $value = $this->input[$field] ?? null;

        if ($value !== null && !is_string($value)) {
            return $this->fail($field, 'Ungültiger Wert.');
        }
        $value = $value === null ? '' : trim($value);

        if ($value === '') {
            if ($required) {
                return $this->fail($field, 'Dieses Feld ist ein Pflichtfeld.');
            }
            $this->clean[$field] = null;
            return $this;
        }
        if (!mb_check_encoding($value, 'UTF-8') || preg_match('/[\x00-\x1F\x7F]/', $value)) {
            return $this->fail($field, 'Enthält ungültige Zeichen.');
        }
        $length = mb_strlen($value, 'UTF-8');
        if ($length < $min) {
            return $this->fail($field, "Mindestens {$min} Zeichen.");
        }
        if ($length > $max) {
            return $this->fail($field, "Höchstens {$max} Zeichen.");
        }
        if ($pattern !== null && !preg_match($pattern, $value)) {
            return $this->fail($field, $patternMessage);
        }

        $this->clean[$field] = $value;
        return $this;
    }

    /** Multi-line text: like string(), but line breaks and tabs are allowed. */
    public function text(string $field, bool $required, int $max): self
    {
        $value = $this->input[$field] ?? null;
        if ($value !== null && !is_string($value)) {
            return $this->fail($field, 'Ungültiger Wert.');
        }
        $value = $value === null ? '' : trim(str_replace("\r\n", "\n", $value));
        if ($value === '') {
            if ($required) {
                return $this->fail($field, 'Dieses Feld ist ein Pflichtfeld.');
            }
            $this->clean[$field] = null;
            return $this;
        }
        if (!mb_check_encoding($value, 'UTF-8') || preg_match('/[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]/', $value)) {
            return $this->fail($field, 'Enthält ungültige Zeichen.');
        }
        if (mb_strlen($value, 'UTF-8') > $max) {
            return $this->fail($field, "Höchstens {$max} Zeichen.");
        }
        $this->clean[$field] = $value;
        return $this;
    }

    /** Date as YYYY-MM-DD. With $notPast, today or later (server date). */
    public function date(string $field, bool $required, bool $notPast = false): self
    {
        $value = $this->input[$field] ?? null;
        if ($value === null || $value === '') {
            if ($required) {
                return $this->fail($field, 'Dieses Feld ist ein Pflichtfeld.');
            }
            $this->clean[$field] = null;
            return $this;
        }
        $date = is_string($value) ? self::parseDate($value) : null;
        if ($date === null) {
            return $this->fail($field, 'Bitte ein gültiges Datum angeben.');
        }
        if ($notPast && $date < date('Y-m-d')) {
            return $this->fail($field, 'Das Datum darf nicht in der Vergangenheit liegen.');
        }
        $this->clean[$field] = $date;
        return $this;
    }

    /** "2026-12-01" → "2026-12-01"; anything else (incl. 2026-02-30) → null. Years 1900–2100. */
    public static function parseDate(string $value): ?string
    {
        if (!preg_match('/^(\d{4})-(\d{2})-(\d{2})$/', $value, $m)) {
            return null;
        }
        [$all, $y, $mo, $d] = $m;
        if ((int) $y < 1900 || (int) $y > 2100 || !checkdate((int) $mo, (int) $d, (int) $y)) {
            return null;
        }
        return $all;
    }

    /** Required email, normalised to lower case. */
    public function email(string $field): self
    {
        $this->string($field, true, 190);
        if (isset($this->errors[$field])) {
            return $this;
        }
        $email = mb_strtolower((string) $this->clean[$field], 'UTF-8');
        if (filter_var($email, FILTER_VALIDATE_EMAIL) === false) {
            unset($this->clean[$field]);
            return $this->fail($field, 'Bitte eine gültige E-Mail-Adresse eingeben.');
        }
        $this->clean[$field] = $email;
        return $this;
    }

    /**
     * New password: 8–72 bytes (bcrypt ignores everything after 72 bytes),
     * at least one letter and one digit. Not trimmed.
     */
    public function newPassword(string $field): self
    {
        $value = $this->input[$field] ?? null;
        if (!is_string($value) || $value === '') {
            return $this->fail($field, 'Dieses Feld ist ein Pflichtfeld.');
        }
        if (!mb_check_encoding($value, 'UTF-8')) {
            return $this->fail($field, 'Enthält ungültige Zeichen.');
        }
        if (mb_strlen($value, 'UTF-8') < 8) {
            return $this->fail($field, 'Das Passwort muss mindestens 8 Zeichen lang sein.');
        }
        if (strlen($value) > 72) {
            return $this->fail($field, 'Das Passwort darf höchstens 72 Zeichen lang sein.');
        }
        if (!preg_match('/\pL/u', $value) || !preg_match('/\d/', $value)) {
            return $this->fail($field, 'Das Passwort muss mindestens einen Buchstaben und eine Ziffer enthalten.');
        }
        $this->clean[$field] = $value;
        return $this;
    }

    /** Password as typed at login: only presence and a sane size are checked. */
    public function loginPassword(string $field): self
    {
        $value = $this->input[$field] ?? null;
        if (!is_string($value) || $value === '') {
            return $this->fail($field, 'Dieses Feld ist ein Pflichtfeld.');
        }
        if (strlen($value) > 1024) {
            return $this->fail($field, 'Ungültiger Wert.');
        }
        $this->clean[$field] = $value;
        return $this;
    }

    /**
     * @return array<string,mixed> cleaned values (only the validated fields)
     * @throws HttpException 422 with all field errors
     */
    public function validate(): array
    {
        if ($this->errors !== []) {
            throw new HttpException('Bitte überprüfen Sie Ihre Eingaben.', 422, $this->errors);
        }
        return $this->clean;
    }

    /** Adds an error for a field checked outside this class (e.g. nested data). */
    public function addError(string $field, string $message): self
    {
        return $this->fail($field, $message);
    }

    /** @return array<string,string> */
    public function errors(): array
    {
        return $this->errors;
    }

    private function fail(string $field, string $message): self
    {
        $this->errors[$field] ??= $message;
        return $this;
    }
}
