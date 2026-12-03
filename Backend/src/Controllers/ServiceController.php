<?php

declare(strict_types=1);

namespace Brovial\Controllers;

use Brovial\Helpers\HttpException;
use Brovial\Models\Question;
use Brovial\Models\Service;

/** Public service catalog and the dynamic request-form questions. No login needed. */
final class ServiceController
{
    /** GET /api/services */
    public function index(array $params): void
    {
        jsonResponse(true, 'OK', ['services' => (new Service())->allActive()]);
    }

    /** GET /api/services/{id} */
    public function show(array $params): void
    {
        jsonResponse(true, 'OK', ['service' => $this->activeService($params['id'])]);
    }

    /** GET /api/services/{id}/questions */
    public function questions(array $params): void
    {
        $service = $this->activeService($params['id']);
        jsonResponse(true, 'OK', [
            'service'   => ['id' => $service['id'], 'name' => $service['name'], 'slug' => $service['slug']],
            'questions' => (new Question())->forService($service['id']),
        ]);
    }

    private function activeService(int $id): array
    {
        $service = (new Service())->findActive($id);
        if ($service === null) {
            throw new HttpException('Dienstleistung nicht gefunden.', 404);
        }
        return $service;
    }
}
