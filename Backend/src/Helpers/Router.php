<?php

declare(strict_types=1);

namespace Brovial\Helpers;

/**
 * Tiny router. Patterns use {name} for numeric ids: '/api/services/{id}/questions'.
 * Handlers are [ControllerClass::class, 'method'] and receive array<string,int> $params.
 */
final class Router
{
    /** @var array<int,array{method:string,regex:string,handler:array{0:class-string,1:string}}> */
    private array $routes = [];

    public function get(string $pattern, array $handler): void
    {
        $this->add('GET', $pattern, $handler);
    }

    public function post(string $pattern, array $handler): void
    {
        $this->add('POST', $pattern, $handler);
    }

    public function put(string $pattern, array $handler): void
    {
        $this->add('PUT', $pattern, $handler);
    }

    public function delete(string $pattern, array $handler): void
    {
        $this->add('DELETE', $pattern, $handler);
    }

    public function add(string $method, string $pattern, array $handler): void
    {
        $regex = '#^' . preg_replace('#\{([a-z_]+)\}#', '(?P<$1>[1-9][0-9]{0,9})', $pattern) . '$#';
        $this->routes[] = ['method' => $method, 'regex' => $regex, 'handler' => $handler];
    }

    /** Runs the matching handler, or throws 404 / 405. */
    public function dispatch(string $method, string $path): void
    {
        $allowed = [];
        foreach ($this->routes as $route) {
            if (!preg_match($route['regex'], $path, $m)) {
                continue;
            }
            if ($route['method'] !== $method) {
                $allowed[] = $route['method'];
                continue;
            }

            $params = [];
            foreach ($m as $key => $value) {
                if (is_string($key)) {
                    $id = (int) $value;
                    if ($id > 4294967295) { // INT UNSIGNED max
                        throw new HttpException('Nicht gefunden.', 404);
                    }
                    $params[$key] = $id;
                }
            }

            [$class, $action] = $route['handler'];
            (new $class())->$action($params);
            return;
        }

        if ($allowed !== []) {
            throw new HttpException('Methode nicht erlaubt.', 405, [], ['Allow' => implode(', ', array_unique($allowed))]);
        }
        throw new HttpException('Endpunkt nicht gefunden.', 404);
    }
}
