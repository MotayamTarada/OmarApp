<?php

declare(strict_types=1);

namespace Brovial\Controllers;

use Brovial\Helpers\HttpException;
use Brovial\Helpers\Params;
use Brovial\Helpers\Request;
use Brovial\Helpers\Validator;
use Brovial\Middleware\Auth;
use Brovial\Models\Message;
use Brovial\Models\Notification;
use Brovial\Models\ServiceRequest;

/**
 * Chat per request and notifications.
 *   GET/POST /api/requests/{id}/messages     owner (customer) or admin
 *   GET  /api/notifications, POST /api/notifications/{id}/read, POST /api/notifications/read-all
 */
final class MessageController
{
    private const RATE_LIMIT = 20;          // messages …
    private const RATE_WINDOW = 60;         // … per 60 seconds and user
    private const MAX_LENGTH = 2000;

    /** GET /api/requests/{id}/messages?after_id=0: oldest first; marks the other side's messages as read. */
    public function index(array $params): void
    {
        $user = self::participant($params['id']);
        $afterId = isset($_GET['after_id']) && $_GET['after_id'] !== '0' ? Params::positiveInt('after_id', 0, PHP_INT_MAX >> 1) : 0;
        $messages = new Message();
        $list = $messages->listForRequest($params['id'], $afterId, 200);
        $messages->markRead($params['id'], $user['role']);
        jsonResponse(true, 'OK', ['messages' => array_map(static fn(array $m) => self::forViewer($m, $user), $list)]);
    }

    /** POST /api/requests/{id}/messages  { "body": "…" } */
    public function create(array $params): void
    {
        $user = self::participant($params['id']);
        $data = (new Validator(Request::json()))->text('body', true, self::MAX_LENGTH)->validate();
        $messages = new Message();
        if ($messages->countRecent((int) $user['id'], self::RATE_WINDOW) >= self::RATE_LIMIT) {
            throw new HttpException('Sie haben zu viele Nachrichten in kurzer Zeit gesendet. Bitte warten Sie einen Moment.', 429, [], ['Retry-After' => (string) self::RATE_WINDOW]);
        }
        $message = $messages->create($params['id'], (int) $user['id'], $data['body']);
        jsonResponse(true, 'Nachricht gesendet.', ['message' => self::forViewer($message, $user)], 201);
    }

    /** GET /api/admin/conversations?filter=unread : admin inbox (newest first, at most 100). */
    public function conversations(array $params): void
    {
        Auth::requireRole(['admin']);
        $unreadOnly = (Params::oneOf('filter', ['all', 'unread']) ?? 'all') === 'unread';
        jsonResponse(true, 'OK', (new Message())->conversations($unreadOnly, 100));
    }

    /** GET /api/notifications */
    public function notifications(array $params): void
    {
        $user = Auth::user();
        $result = (new Notification())->listForUser((int) $user['id']);
        jsonResponse(true, 'OK', ['notifications' => $result['items'], 'unread' => $result['unread']]);
    }

    /** POST /api/notifications/{id}/read */
    public function markRead(array $params): void
    {
        $user = Auth::user();
        if (!(new Notification())->markRead((int) $user['id'], $params['id'])) {
            throw new HttpException('Benachrichtigung nicht gefunden.', 404);
        }
        jsonResponse(true, 'OK', ['unread' => (new Notification())->listForUser((int) $user['id'], 1)['unread']]);
    }

    /** POST /api/notifications/read-all */
    public function markAllRead(array $params): void
    {
        $user = Auth::user();
        $count = (new Notification())->markAllRead((int) $user['id']);
        jsonResponse(true, 'OK', ['marked' => $count, 'unread' => 0]);
    }

    /** The request's customer or an admin. Others: 404 (customer) / 403 (other roles). */
    private static function participant(int $requestId): array
    {
        $user = Auth::user();
        $request = (new ServiceRequest())->ownerAndStatus($requestId);
        if ($user['role'] === 'admin') {
            if ($request === null) {
                throw new HttpException('Anfrage nicht gefunden.', 404);
            }
            return $user;
        }
        if ($user['role'] !== 'customer') {
            throw new HttpException('Keine Berechtigung für diese Aktion.', 403);
        }
        if ($request === null || (int) $request['customer_id'] !== (int) $user['id']) {
            throw new HttpException('Anfrage nicht gefunden.', 404);
        }
        return $user;
    }

    /** Adds "is_own" for the viewer and hides internal sender ids from customers. */
    private static function forViewer(array $message, array $viewer): array
    {
        $message['is_own'] = (int) $message['sender_id'] === (int) $viewer['id'];
        if ($viewer['role'] === 'customer') {
            unset($message['sender_id']);
        }
        return $message;
    }
}
