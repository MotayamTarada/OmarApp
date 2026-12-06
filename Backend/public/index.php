<?php
// BROVIAL API entry point.
//   Apache (XAMPP): http://localhost:8080/OmarApp/Backend/api/...  (rewritten here by Backend/.htaccess)
//   PHP built-in:   php -S localhost:8000 -t Backend/public  ->  http://localhost:8000/api/...

declare(strict_types=1);

use Brovial\Controllers\AdminCatalogController;
use Brovial\Controllers\AdminRequestController;
use Brovial\Controllers\AppointmentController;
use Brovial\Controllers\AuthController;
use Brovial\Controllers\EmployeeController;
use Brovial\Controllers\InvoiceController;
use Brovial\Controllers\MediaController;
use Brovial\Controllers\MessageController;
use Brovial\Controllers\OfferController;
use Brovial\Controllers\ProjectController;
use Brovial\Controllers\RequestController;
use Brovial\Controllers\ReviewController;
use Brovial\Controllers\ServiceController;
use Brovial\Helpers\Config;
use Brovial\Helpers\HttpException;
use Brovial\Helpers\Request;
use Brovial\Helpers\Router;

// PHP notices must never end up inside the JSON output.
ini_set('display_errors', '0');
error_reporting(E_ALL);

require dirname(__DIR__) . '/response.php'; // autoloader, CORS, jsonResponse / errorResponse

// Turn warnings and notices into exceptions so they are handled (and logged) like errors.
set_error_handler(static function (int $severity, string $message, string $file, int $line): bool {
    if (!(error_reporting() & $severity)) {
        return false;
    }
    throw new ErrorException($message, 0, $severity, $file, $line);
});

$router = new Router();

// Auth
$router->post('/api/auth/register', [AuthController::class, 'register']);
$router->post('/api/auth/login', [AuthController::class, 'login']);
$router->get('/api/auth/me', [AuthController::class, 'me']);

// Catalog editor (admin)
$router->get('/api/admin/services', [AdminCatalogController::class, 'services']);
$router->post('/api/admin/services', [AdminCatalogController::class, 'createService']);
$router->put('/api/admin/services/order', [AdminCatalogController::class, 'reorderServices']);
$router->get('/api/admin/services/{id}', [AdminCatalogController::class, 'service']);
$router->put('/api/admin/services/{id}', [AdminCatalogController::class, 'updateService']);
$router->delete('/api/admin/services/{id}', [AdminCatalogController::class, 'deleteService']);
$router->post('/api/admin/services/{id}/activate', [AdminCatalogController::class, 'activateService']);
$router->post('/api/admin/services/{id}/deactivate', [AdminCatalogController::class, 'deactivateService']);
$router->post('/api/admin/services/{id}/questions', [AdminCatalogController::class, 'createQuestion']);
$router->put('/api/admin/services/{id}/questions/order', [AdminCatalogController::class, 'reorderQuestions']);
$router->put('/api/admin/questions/{id}', [AdminCatalogController::class, 'updateQuestion']);
$router->delete('/api/admin/questions/{id}', [AdminCatalogController::class, 'deleteQuestion']);
$router->post('/api/admin/questions/{id}/activate', [AdminCatalogController::class, 'activateQuestion']);
$router->post('/api/admin/questions/{id}/deactivate', [AdminCatalogController::class, 'deactivateQuestion']);
$router->post('/api/admin/questions/{id}/options', [AdminCatalogController::class, 'createOption']);
$router->put('/api/admin/questions/{id}/options/order', [AdminCatalogController::class, 'reorderOptions']);
$router->put('/api/admin/options/{id}', [AdminCatalogController::class, 'updateOption']);
$router->delete('/api/admin/options/{id}', [AdminCatalogController::class, 'deleteOption']);
$router->post('/api/admin/options/{id}/activate', [AdminCatalogController::class, 'activateOption']);
$router->post('/api/admin/options/{id}/deactivate', [AdminCatalogController::class, 'deactivateOption']);

// Portfolio / references (public read, admin write)
$router->get('/api/projects', [ProjectController::class, 'index']);
$router->get('/api/projects/{id}', [ProjectController::class, 'show']);
$router->get('/api/projects/{id}/images/{image_id}', [ProjectController::class, 'image']);
$router->get('/api/admin/projects', [ProjectController::class, 'adminIndex']);
$router->post('/api/admin/projects', [ProjectController::class, 'create']);
$router->put('/api/admin/projects/order', [ProjectController::class, 'reorder']);
$router->get('/api/admin/projects/{id}', [ProjectController::class, 'adminShow']);
$router->put('/api/admin/projects/{id}', [ProjectController::class, 'update']);
$router->delete('/api/admin/projects/{id}', [ProjectController::class, 'delete']);
$router->post('/api/admin/projects/{id}/publish', [ProjectController::class, 'publish']);
$router->post('/api/admin/projects/{id}/unpublish', [ProjectController::class, 'unpublish']);
$router->post('/api/admin/projects/{id}/images', [ProjectController::class, 'uploadImage']);
$router->put('/api/admin/projects/{id}/images/order', [ProjectController::class, 'reorderImages']);
$router->put('/api/admin/projects/{id}/images/{image_id}', [ProjectController::class, 'updateImage']);
$router->delete('/api/admin/projects/{id}/images/{image_id}', [ProjectController::class, 'deleteImage']);

// Service catalog + dynamic questions (public)
$router->get('/api/services', [ServiceController::class, 'index']);
$router->get('/api/services/{id}', [ServiceController::class, 'show']);
$router->get('/api/services/{id}/questions', [ServiceController::class, 'questions']);

// Customer requests (JWT, role customer)
$router->post('/api/requests', [RequestController::class, 'create']);
$router->post('/api/requests/guest', [RequestController::class, 'createGuest']); // no login: sent without an account
$router->get('/api/requests', [RequestController::class, 'index']);
$router->get('/api/requests/{id}', [RequestController::class, 'show']);
$router->post('/api/requests/{id}/media', [MediaController::class, 'upload']);
$router->get('/api/requests/{id}/media/{media_id}', [MediaController::class, 'download']);

// Offers (customer)
$router->get('/api/offers', [OfferController::class, 'index']);
$router->get('/api/offers/{id}', [OfferController::class, 'show']);
$router->post('/api/offers/{id}/accept', [OfferController::class, 'accept']);
$router->post('/api/offers/{id}/decline', [OfferController::class, 'decline']);

// Admin: requests and offers
$router->get('/api/admin/requests', [AdminRequestController::class, 'index']);
$router->get('/api/admin/requests/{id}', [AdminRequestController::class, 'show']);
$router->put('/api/admin/requests/{id}/status', [AdminRequestController::class, 'setStatus']);
$router->get('/api/admin/dashboard', [AdminRequestController::class, 'dashboard']);
$router->get('/api/admin/customers', [AdminRequestController::class, 'customers']);
$router->get('/api/admin/customers/{id}', [AdminRequestController::class, 'customer']);
$router->post('/api/admin/requests/{id}/offer', [OfferController::class, 'create']);
$router->get('/api/admin/offers/{id}', [OfferController::class, 'adminShow']);
$router->put('/api/admin/offers/{id}', [OfferController::class, 'update']);
$router->post('/api/admin/offers/{id}/send', [OfferController::class, 'send']);

// Appointments
$router->get('/api/appointments', [AppointmentController::class, 'index']);
$router->post('/api/appointments', [AppointmentController::class, 'create']);
$router->post('/api/appointments/guest-inspection', [AppointmentController::class, 'createGuestInspection']);
$router->post('/api/appointments/{id}/cancel', [AppointmentController::class, 'cancel']);
$router->get('/api/admin/appointments', [AppointmentController::class, 'adminIndex']);
$router->post('/api/admin/appointments', [AppointmentController::class, 'adminCreate']);
$router->get('/api/admin/appointments/{id}', [AppointmentController::class, 'adminShow']);
$router->put('/api/admin/appointments/{id}', [AppointmentController::class, 'adminUpdate']);
$router->get('/api/admin/employees', [EmployeeController::class, 'index']);
$router->post('/api/admin/employees', [EmployeeController::class, 'create']);
$router->get('/api/admin/employees/{id}', [EmployeeController::class, 'show']);
$router->put('/api/admin/employees/{id}', [EmployeeController::class, 'update']);
$router->delete('/api/admin/employees/{id}', [EmployeeController::class, 'delete']);
$router->post('/api/admin/employees/{id}/activate', [EmployeeController::class, 'activate']);
$router->post('/api/admin/employees/{id}/deactivate', [EmployeeController::class, 'deactivate']);

// Chat and notifications
$router->get('/api/admin/conversations', [MessageController::class, 'conversations']);
$router->post('/api/requests/{id}/review', [ReviewController::class, 'create']);
$router->get('/api/admin/reviews', [ReviewController::class, 'adminIndex']);
$router->get('/api/requests/{id}/messages', [MessageController::class, 'index']);
$router->post('/api/requests/{id}/messages', [MessageController::class, 'create']);
$router->get('/api/notifications', [MessageController::class, 'notifications']);
$router->post('/api/notifications/read-all', [MessageController::class, 'markAllRead']);
$router->post('/api/notifications/{id}/read', [MessageController::class, 'markRead']);

// Invoices
$router->get('/api/invoices', [InvoiceController::class, 'index']);
$router->get('/api/invoices/{id}', [InvoiceController::class, 'show']);
$router->get('/api/invoices/{id}/pdf', [InvoiceController::class, 'pdf']);
$router->post('/api/invoices/{id}/pdf-link', [InvoiceController::class, 'pdfLink']);
$router->post('/api/admin/invoices', [InvoiceController::class, 'create']);
$router->get('/api/admin/invoices', [InvoiceController::class, 'adminIndex']);
$router->get('/api/admin/invoices/{id}', [InvoiceController::class, 'adminShow']);
$router->post('/api/admin/invoices/{id}/paid', [InvoiceController::class, 'markPaid']);
$router->post('/api/admin/invoices/{id}/cancel', [InvoiceController::class, 'cancel']);

try {
    $router->dispatch(Request::method(), Request::path());
} catch (HttpException $e) {
    errorResponse($e->getMessage(), $e->status(), $e->errors(), $e->headers());
} catch (Throwable $e) {
    error_log('BROVIAL API error: ' . get_class($e) . ': ' . $e->getMessage() . ' in ' . $e->getFile() . ':' . $e->getLine());

    $debug = false;
    try {
        $debug = (bool) Config::get('app.debug');
    } catch (Throwable $ignored) {
    }

    // 1044: no access to that database (shared hosts answer a wrong database name with this),
    // 1045: wrong user/password, 1049: unknown database, 2002: server unreachable.
    $isDbDown = $e instanceof PDOException && in_array((int) $e->getCode(), [1044, 1045, 1049, 2002], true);
    $message = $isDbDown ? 'Datenbankverbindung fehlgeschlagen.' : 'Interner Serverfehler.';
    errorResponse($debug ? $message . ' ' . $e->getMessage() : $message, $isDbDown ? 503 : 500);
}
