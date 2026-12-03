<?php

declare(strict_types=1);

namespace Brovial\Helpers;

use RuntimeException;

/**
 * Thrown anywhere in a request; public/index.php turns it into
 * {"success":false,"message":"...","code":NNN} (plus "errors" for field validation).
 */
final class HttpException extends RuntimeException
{
    /** @param array<string,string> $errors  field => message, only for validation failures
     *  @param array<string,string> $headers extra response headers, e.g. Retry-After */
    public function __construct(
        string $message,
        private int $status,
        private array $errors = [],
        private array $headers = []
    ) {
        parent::__construct($message, $status);
    }

    public function status(): int
    {
        return $this->status;
    }

    /** @return array<string,string> */
    public function errors(): array
    {
        return $this->errors;
    }

    /** @return array<string,string> */
    public function headers(): array
    {
        return $this->headers;
    }
}
