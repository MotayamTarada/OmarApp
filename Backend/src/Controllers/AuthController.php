<?php

declare(strict_types=1);

namespace Brovial\Controllers;

use Brovial\Helpers\Config;
use Brovial\Helpers\HttpException;
use Brovial\Helpers\Request;
use Brovial\Helpers\Validator;
use Brovial\Middleware\Auth;
use Brovial\Models\LoginAttempt;
use Brovial\Models\User;
use PDOException;

final class AuthController
{
    /**
     * Hash used when the email does not exist, so a login for an unknown email
     * costs the same time as one for a real account (no user enumeration by timing).
     */
    private const DUMMY_HASH = '$2y$12$2RjG9fG2ZitNel2lmef7y.zarX54Hny6rD3tetbYRSfcoXYmFUnzq';

    /** POST /api/auth/register */
    public function register(array $params): void
    {
        $data = (new Validator(Request::json()))
            ->string('first_name', true, 100)
            ->string('last_name', true, 100)
            ->email('email')
            ->newPassword('password')
            ->string('phone', false, 40, 0, '/^\+?[0-9 ()\/-]{5,}$/', 'Bitte eine gültige Telefonnummer eingeben.')
            ->string('company', false, 150)
            ->string('street', false, 150)
            ->string('zip', false, 5, 0, '/^\d{5}$/', 'Die Postleitzahl muss aus 5 Ziffern bestehen.')
            ->string('city', false, 100)
            ->validate();

        $users = new User();
        if ($users->findByEmail($data['email']) !== null) {
            throw $this->emailTaken();
        }

        $hash = password_hash($data['password'], PASSWORD_BCRYPT, ['cost' => 12]);
        try {
            $id = $users->createCustomer($data, $hash);
        } catch (PDOException $e) {
            // Unique key race: another request registered the same email in between.
            if ((string) $e->getCode() === '23000') {
                throw $this->emailTaken();
            }
            throw $e;
        }

        $user = $users->findById($id);
        jsonResponse(true, 'Registrierung erfolgreich.', [
            'user' => User::toPublic($user),
        ] + Auth::issueToken($user), 201);
    }

    /** POST /api/auth/login */
    public function login(array $params): void
    {
        $data = (new Validator(Request::json()))
            ->email('email')
            ->loginPassword('password')
            ->validate();

        $email = $data['email'];
        $ip = Request::clientIp();
        $limit = Config::get('login_limit');
        $attempts = new LoginAttempt();

        // While locked, the password is not even checked and nothing is recorded,
        // so the lock cannot be extended by hammering the endpoint.
        $lockedFor = $attempts->lockedForSeconds(
            $email,
            $ip,
            (int) $limit['max_attempts'],
            (int) $limit['max_attempts_email'],
            (int) $limit['window_seconds']
        );
        if ($lockedFor > 0) {
            $minutes = (int) ceil($lockedFor / 60);
            throw new HttpException(
                "Zu viele fehlgeschlagene Anmeldeversuche. Bitte versuchen Sie es in {$minutes} Minute(n) erneut.",
                429,
                [],
                ['Retry-After' => (string) $lockedFor]
            );
        }

        $users = new User();
        $user = $users->findByEmail($email);
        $valid = password_verify($data['password'], $user['password_hash'] ?? self::DUMMY_HASH);

        if ($user === null || !$valid) {
            $attempts->recordFailure($email, $ip);
            throw new HttpException('E-Mail oder Passwort ist falsch.', 401);
        }

        $attempts->clear($email, $ip);

        if ((int) $user['is_active'] !== 1) {
            throw new HttpException('Dieses Konto ist deaktiviert. Bitte wenden Sie sich an BROVIAL.', 403);
        }

        $newHash = password_needs_rehash($user['password_hash'], PASSWORD_BCRYPT, ['cost' => 12])
            ? password_hash($data['password'], PASSWORD_BCRYPT, ['cost' => 12])
            : null;
        $users->recordLogin((int) $user['id'], $newHash);

        jsonResponse(true, 'Anmeldung erfolgreich.', [
            'user' => User::toPublic($user),
        ] + Auth::issueToken($user));
    }

    /** GET /api/auth/me */
    public function me(array $params): void
    {
        jsonResponse(true, 'OK', ['user' => User::toPublic(Auth::user())]);
    }

    private function emailTaken(): HttpException
    {
        return new HttpException('Bitte überprüfen Sie Ihre Eingaben.', 409, [
            'email' => 'Diese E-Mail-Adresse ist bereits registriert.',
        ]);
    }
}
