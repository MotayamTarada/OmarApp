<?php

declare(strict_types=1);

namespace Brovial\Controllers;

use Brovial\Helpers\HttpException;
use Brovial\Helpers\Params;
use Brovial\Helpers\Request;
use Brovial\Helpers\Validator;
use Brovial\Middleware\Auth;
use Brovial\Models\Review;

/**
 * Ratings.
 *   Customer: POST /api/requests/{id}/review  { rating: 1–5, comment? }
 *   Admin:    GET  /api/admin/reviews?rating=&page=&per_page=
 */
final class ReviewController
{
    public function create(array $params): void
    {
        $user = Auth::requireRole(['customer']);
        $input = Request::json();
        $v = (new Validator($input))->text('comment', false, 2000);
        $rating = $input['rating'] ?? null;
        if (!is_int($rating) || $rating < 1 || $rating > 5) {
            $v->addError('rating', 'Bitte 1 bis 5 Sterne vergeben.');
        }
        $clean = $v->validate();
        $review = (new Review())->create($params['id'], (int) $user['id'], $rating, $clean['comment']);
        jsonResponse(true, 'Vielen Dank für Ihre Bewertung!', ['review' => $review], 201);
    }

    public function adminIndex(array $params): void
    {
        Auth::requireRole(['admin']);
        $rating = isset($_GET['rating']) ? Params::positiveInt('rating', 0, 5) : null;
        $page = Params::positiveInt('page', 1, 100000);
        $perPage = Params::positiveInt('per_page', 20, 50);
        $result = (new Review())->listAll($rating, $page, $perPage);
        jsonResponse(true, 'OK', [
            'reviews' => $result['items'],
            'summary' => $result['summary'],
            'meta'    => ['page' => $page, 'per_page' => $perPage, 'total' => $result['total'], 'total_pages' => (int) ceil($result['total'] / $perPage)],
        ]);
    }
}
