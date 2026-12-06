# BROVIAL

**Alle Gewerke. Eine App.** A platform for booking trade and craft services (Handwerk). The app is Flutter (Android, iOS, Web) and the backend is a PHP REST API on MySQL.

| Folder | Contents |
|---|---|
| `Backend/` | PHP 8.0+ REST API (no Composer needed) |
| `Backend/DDL/DDL.sql` | Complete schema for a fresh install (all tables, incl. migrations 001–003) |
| `Backend/DDL/migrations/` | Only for upgrading an older existing database |
| `Backend/DML/DML.sql` | Seed data: 16 services, questions, options, demo users |
| `Frontend/` | Flutter app (Android, iOS, Web) |

Status: steps 1–8 of the build plan are done:
- database
- auth API, service catalog and dynamic questions API
- Flutter theme, German and English texts, routing, start page, API client and login
- data models
- request API (`POST`/`GET /api/requests`)
- the dynamic request form
- photo/video upload (`POST`/`GET /api/requests/{id}/media`) with EXIF/GPS removal, connected in the app
- offers, appointments, chat, notifications and invoices with PDF
- the admin area in Flutter:
  - dashboard
  - requests with status workflow, offer builder and customers
  - calendar and employees
  - services, questions and answer options
  - chat inbox
  - invoices with Stornorechnung
  - customer ratings

Going live: see [Deployment (production)](#deployment-production).

### Web access

Everything under `OmarApp/` sits in XAMPP's `htdocs`. Only the API is meant to be reachable:

- `OmarApp/.htaccess` turns off directory listings, blocks `Claude/` and `Frontend/`, and denies `.md`, `.txt`, `.sql`, `.env`, `.log`, `.ini`, `.yml`, `.lock`, `.bak` and `.dart` files everywhere.
- `Backend/.htaccess` routes `/api/...` and blocks `config/`, `src/`, `DDL/`, `DML/`, `tests/` and `uploads/`.
- Apache listens on `127.0.0.1` and `[::1]` only (`C:\xampp\apache\conf\httpd.conf` and `extra\httpd-ssl.conf`; the originals are saved as `*.bak-brovial`), so other devices on the network can't reach it. Restart Apache after editing those files (see below).

---

## Setup

### 1. Database

The database runs on the **MySQL 8.0 Windows service** (`MySQL80`, port 3306). Use that server's own client. XAMPP's `mysql.exe` can't log in to it (`caching_sha2_password could not be loaded`).

The SQL files contain no `CREATE DATABASE` / `USE`; they go into the database named on the command line:

```bash
MYSQL="/c/Program Files/MySQL/MySQL Server 8.0/bin/mysql.exe"
"$MYSQL" -u root -p0000 -e "CREATE DATABASE IF NOT EXISTS brovial_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci"
"$MYSQL" -u root -p0000 --default-character-set=utf8mb4 brovial_db < Backend/DDL/DDL.sql
"$MYSQL" -u root -p0000 --default-character-set=utf8mb4 brovial_db < Backend/DML/DML.sql
```

You can run both files again safely. `DDL.sql` only creates missing tables, and `DML.sql` skips rows that already exist.

**Migrations.** Only an **older existing** database needs them, once and in order (001: created before 27.11.2026, 002 and 003: before 28.11.2026). A fresh `DDL.sql` already contains all of them:

```bash
"$MYSQL" -u root -p0000 --default-character-set=utf8mb4 brovial_db < Backend/DDL/migrations/001_invoice_details.sql    # invoices: service_date, discount_percent, notes
"$MYSQL" -u root -p0000 --default-character-set=utf8mb4 brovial_db < Backend/DDL/migrations/002_catalog_no_painting.sql # catalog: more "no painting" CHECKs
"$MYSQL" -u root -p0000 --default-character-set=utf8mb4 brovial_db < Backend/DDL/migrations/003_storno_invoices.sql     # Stornorechnung: status storno, cancels_invoice_id, cancel_reason
```

### 2. Configuration

All settings are in [`Backend/config/config.php`](Backend/config/config.php):

| Key | Default | Notes |
|---|---|---|
| `db.*` | `localhost:3306`, `brovial_db`, `root` / `0000` | |
| `jwt.secret` | random 256-bit dev key | **Set `JWT_SECRET` on any real server.** Changing it logs everyone out. |
| `jwt.ttl` | 28800 (8 h) | Access token lifetime |
| `login_limit.*` | 5 failures per email + IP, 20 per email, 15 min window | |
| `cors.allowed_origins` | any `localhost` / `127.0.0.1` port | Add the production web origin here |
| `app.env` | `development` | `APP_ENV=production` turns on the start check (see [Deployment](#2-configuration)) |
| `app.debug` | off | `APP_DEBUG=1` adds exception details to 500 errors |

Each value can be overridden by an environment variable with the same name in upper case (`DB_PASS`, `JWT_SECRET`, `LOGIN_MAX_ATTEMPTS`, …). For a server, use [`config.production.example.php`](Backend/config/config.production.example.php) instead (see [Deployment](#deployment-production)).

### 3. Run the backend

**XAMPP Apache** (port 8080; port 80 is IIS on this machine):

```
http://localhost:8080/OmarApp/Backend/api
```

Apache runs as the Windows service `Apache2.4`. After changing its config, restart it from an **administrator** PowerShell, or with Stop/Start in the XAMPP Control Panel (run as administrator):

```powershell
Restart-Service Apache2.4
```

`Backend/.htaccess` routes `/api/...` to `Backend/public/index.php`. It also blocks web access to `config/`, `src/`, `DDL/`, `DML/`, `tests/` and `uploads/`.

**Or the PHP built-in server:**

```bash
/c/xampp/php/php.exe -S localhost:8000 -t Backend/public
# API: http://localhost:8000/api
```

### Demo logins

| Role | Email | Password |
|---|---|---|
| Admin | `admin@brovial.de` | `Admin!2026` |
| Customer | `kunde@brovial.de` | `Kunde!2026` |
| Employee | `mitarbeiter@brovial.de` | `Mitarbeiter!2026` |

They come from `DML.sql`. On a real server, delete or change them right after the import ([Deployment, step 1](#1-database-works-on-shared-hosts)).

---

## API

### Response format

Success:

```json
{ "success": true, "message": "OK", "data": { } }
```

Error. `code` repeats the HTTP status:

```json
{ "success": false, "message": "E-Mail oder Passwort ist falsch.", "code": 401 }
```

Validation errors (`422`) and an already registered email (`409`) also return `errors` with one German message per field:

```json
{
  "success": false,
  "message": "Bitte überprüfen Sie Ihre Eingaben.",
  "code": 422,
  "errors": { "email": "Bitte eine gültige E-Mail-Adresse eingeben." }
}
```

| Status | Meaning |
|---|---|
| 400 | Body is not a JSON object |
| 401 | Not logged in, wrong login, or token invalid/expired (with `WWW-Authenticate: Bearer`) |
| 403 | Account deactivated / no permission |
| 404 | Endpoint or record not found |
| 405 | Wrong HTTP method (with `Allow` header) |
| 409 | Email already registered; file limit reached; request closed |
| 413 | JSON body larger than 1 MB, or upload over the size limit |
| 415 | Upload of a file type that is not allowed, or not sent as multipart |
| 416 | Invalid `Range` header on a file download |
| 422 | Validation failed (`errors`) |
| 429 | Too many failed logins (with `Retry-After` in seconds) |
| 500 / 503 | Server error / database unreachable |

### Authentication

Login and registration return a JWT (HS256). Send it on protected endpoints:

```
Authorization: Bearer <token>
```

The token is valid for 8 hours. Role and active status are re-read from the database on every request, so deactivating a user locks them out immediately. Logout happens on the client: delete the token.

**Login rate limiting:** after **5 failed logins** for the same email from the same IP, that email is locked for that IP for 15 minutes (`429` with `Retry-After`). After **20 failures** from any mix of IPs, the email is locked everywhere. While locked, the password isn't checked and attempts aren't counted, so hammering the endpoint doesn't extend the lock. A successful login resets the counter.

### curl examples

The examples use Git Bash. In PowerShell, call `curl.exe` (not `curl`, which is an alias for `Invoke-WebRequest` there), and pass JSON from a file with `--data @body.json`.

```bash
BASE=http://localhost:8080/OmarApp/Backend/api   # or http://localhost:8000/api
```

#### `POST /api/auth/register`: create a customer account

Required: `first_name`, `last_name`, `email`, `password` (8–72 characters, at least one letter and one digit).
Optional: `phone`, `company`, `street`, `zip` (5 digits), `city`. A `role` field is ignored: registration always creates a customer.

```bash
curl -s -X POST "$BASE/auth/register" \
  -H "Content-Type: application/json" \
  -d '{"first_name":"Erika","last_name":"Musterfrau","email":"erika@example.de","password":"Sicher123","zip":"10115","city":"Berlin"}'
```

`201`:

```json
{
  "success": true,
  "message": "Registrierung erfolgreich.",
  "data": {
    "user": { "id": 4, "role": "customer", "first_name": "Erika", "last_name": "Musterfrau",
              "email": "erika@example.de", "phone": null, "company": null, "street": null,
              "zip": "10115", "city": "Berlin", "created_at": "2026-11-26 23:30:00" },
    "token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
    "token_type": "Bearer",
    "expires_in": 28800,
    "expires_at": 1795739400
  }
}
```

#### `POST /api/auth/login`: log in

```bash
curl -s -X POST "$BASE/auth/login" \
  -H "Content-Type: application/json" \
  -d '{"email":"kunde@brovial.de","password":"Kunde!2026"}'
```

`200`: same `data` shape as registration (`user`, `token`, …). Wrong password or unknown email both give `401` with the same message.

Save the token for the next calls:

```bash
TOKEN=$(curl -s -X POST "$BASE/auth/login" -H "Content-Type: application/json" \
  -d '{"email":"kunde@brovial.de","password":"Kunde!2026"}' \
  | sed -E 's/.*"token":"([^"]+)".*/\1/')
```

#### `GET /api/auth/me`: current user

```bash
curl -s "$BASE/auth/me" -H "Authorization: Bearer $TOKEN"
```

`200`: `{"success":true,"message":"OK","data":{"user":{...}}}`. Without a valid token: `401`.

#### `GET /api/services`: service catalog (public)

```bash
curl -s "$BASE/services"
```

`200`: active services in catalog order:

```json
{ "success": true, "message": "OK", "data": { "services": [
  { "id": 1, "name": "Elektroinstallation", "slug": "elektroinstallation", "icon": "electrical_services",
    "short_description": "Neuinstallation, Erweiterung und Prüfung elektrischer Anlagen.",
    "description": "…", "sort_order": 10, "question_count": 6 }
] } }
```

`icon` is a [Material icon](https://fonts.google.com/icons) name. Malerarbeiten and Streichen are never offered, and the database rejects them as services or answer options.

#### `GET /api/services/{id}`: one service (public)

```bash
curl -s "$BASE/services/5"
```

`200`: `{"data":{"service":{...}}}`. An unknown or deactivated service returns `404`.

#### `GET /api/services/{id}/questions`: dynamic request form (public)

```bash
curl -s "$BASE/services/5/questions"
```

`200`: the service's active questions in display order, each with its active options:

```json
{ "success": true, "message": "OK", "data": {
  "service": { "id": 5, "name": "Spachtelarbeiten Q1–Q4", "slug": "spachtelarbeiten" },
  "questions": [
    { "id": 25, "service_id": 5, "label": "Qualitätsstufe",
      "help_text": "Je höher die Stufe, desto glatter die Oberfläche.", "placeholder": null,
      "field_type": "single_choice", "category": "allgemein",
      "unit": null, "unit_label": null, "min_value": null, "max_value": null,
      "is_required": true, "sort_order": 10,
      "options": [ { "id": 51, "label": "Q1 – Grundverspachtelung", "value": "q1_grundverspachtelung" } ] },
    { "id": 26, "service_id": 5, "label": "Fläche", "field_type": "number", "category": "menge",
      "unit": "m2", "unit_label": "m²", "min_value": 0, "max_value": null,
      "is_required": true, "sort_order": 20, "options": [] }
  ] } }
```

| Field | Values |
|---|---|
| `field_type` | `single_choice`, `multi_choice`, `number`, `text`, `textarea`, `boolean`, `date` |
| `category` | `allgemein`, `menge` (quantity), `material` (used to group the form) |
| `unit` / `unit_label` | `m2` / `m²`, `m` / `m`, `stueck` / `Stück` (only on `number` fields) |
| `options` | Only filled for choice fields; `[]` otherwise |

Choice questions with no active options are left out.

#### `POST /api/requests`: send a request (customer)

Requires a token for a user with role `customer`. Admins and employees get `403`.

| Field | Rules |
|---|---|
| `services` | **Required.** List of 1–16 services, each at most once: `{ "service_id": int, "note": "optional, ≤ 500", "answers": [...] }` |
| `street`, `zip`, `city` | **Required.** `zip` = 5 digits |
| `title` | Optional, ≤ 200. Default: the service names, e.g. `"Spachtelarbeiten Q1–Q4, Trockenbau"` |
| `description` | Optional, multi-line, ≤ 5000 |
| `preferred_date` | Optional, `YYYY-MM-DD`, today or later |

The answer format depends on the question's `field_type`:

| `field_type` | Answer |
|---|---|
| `single_choice` | `{"question_id": 25, "option_ids": [51]}`, exactly one option of that question |
| `multi_choice` | `{"question_id": 27, "option_ids": [55, 56]}`, one or more, no duplicates |
| `number` | `{"question_id": 26, "value": 24.5}`, a JSON number within the question's `min_value`/`max_value`, rounded to 2 decimals; the question's unit is stored with it |
| `text` | `{"question_id": 50, "value": "3. OG, kein Aufzug"}`, single line, ≤ 255 |
| `textarea` | `{"question_id": 99, "value": "Zeile 1\nZeile 2"}`, ≤ 5000 |
| `boolean` | `{"question_id": 30, "value": true}`, `true` or `false` |
| `date` | `{"question_id": 87, "value": "2027-01-15"}`, a real calendar date |

Every required question of each chosen service must be answered. An empty answer (`null`, `""` or `[]`) counts as not answered. Answers to questions of another service, or to the same question twice, are rejected. Everything is saved in one transaction, and all admins get a notification.

```bash
curl -s -X POST "$BASE/requests" \
  -H "Authorization: Bearer $TOKEN" -H "Content-Type: application/json" \
  -d '{
    "street": "Musterweg 5", "zip": "10437", "city": "Berlin",
    "description": "Altbau, 3. OG.",
    "preferred_date": "2027-01-10",
    "services": [
      { "service_id": 5, "note": "Wohnzimmer",
        "answers": [
          { "question_id": 25, "option_ids": [52] },
          { "question_id": 26, "value": 42.5 },
          { "question_id": 27, "option_ids": [55, 56] },
          { "question_id": 30, "value": true }
        ] }
    ]
  }'
```

`201`: `{"success":true,"message":"Anfrage erfolgreich gesendet.","data":{"request":{...}}}`. The request has the same shape as `GET /api/requests/{id}` below, with a number like `BR-2026-000001` and status `neu`.

A validation failure returns `422`. Error keys point at the exact field, independent of order:

```json
{ "success": false, "message": "Bitte überprüfen Sie Ihre Eingaben.", "code": 422,
  "errors": {
    "zip": "Die Postleitzahl muss aus 5 Ziffern bestehen.",
    "service.5.question.26": "Bitte beantworten Sie diese Frage.",
    "service.5.question.25": "Bitte nur eine Option auswählen.",
    "service.999": "Diese Leistung ist nicht verfügbar."
  } }
```

| Key | Refers to |
|---|---|
| `services` / `services.<index>` | Service list missing or empty, or a malformed entry |
| `service.<id>` | Service unknown, inactive or chosen twice |
| `service.<id>.answers` / `service.<id>.note` | Answer list or note of that service |
| `service.<id>.question.<question_id>` | One question |

#### `GET /api/requests`: own requests (customer)

```bash
curl -s "$BASE/requests?page=1&per_page=20" -H "Authorization: Bearer $TOKEN"
```

`200`: newest first. `per_page` is 1–50 (default 20); invalid values return `422`.

```json
{ "success": true, "message": "OK", "data": {
  "requests": [
    { "id": 1, "request_number": "BR-2026-000001", "title": "Spachtelarbeiten Q1–Q4",
      "status": "neu", "city": "Berlin", "preferred_date": "2027-01-10",
      "created_at": "2026-11-27 10:15:00", "updated_at": "2026-11-27 10:15:00",
      "services": [ { "id": 5, "name": "Spachtelarbeiten Q1–Q4", "icon": "construction", "note": "Wohnzimmer" } ] }
  ],
  "meta": { "page": 1, "per_page": 20, "total": 1, "total_pages": 1 } } }
```

Status values: `neu`, `angebot_erstellt`, `angenommen`, `geplant`, `in_arbeit`, `abgeschlossen`, `storniert`.

#### `GET /api/requests/{id}`: one request with all answers (customer)

```bash
curl -s "$BASE/requests/1" -H "Authorization: Bearer $TOKEN"
```

`200`: the list fields plus `description`, `street`, `zip`, `media` (see below), and per service its `answers` in question order:

```json
"answers": [
  { "question_id": 25, "label": "Qualitätsstufe", "field_type": "single_choice",
    "unit": null, "unit_label": null, "value": null,
    "options": [ { "id": 52, "label": "Q2 – Standardverspachtelung" } ] },
  { "question_id": 26, "label": "Fläche", "field_type": "number",
    "unit": "m2", "unit_label": "m²", "value": 42.5, "options": [] },
  { "question_id": 30, "label": "Schleifarbeiten gewünscht?", "field_type": "boolean",
    "unit": null, "unit_label": null, "value": true, "options": [] }
]
```

`value` is typed: a number, `true`/`false`, `"YYYY-MM-DD"` or text. It is `null` for choice questions, whose selection is in `options`. Someone else's request, or one that doesn't exist, returns the same `404`.

`media` lists the request's files:

```json
"media": [ { "id": 7, "media_type": "image", "original_name": "wand.jpg", "mime_type": "image/jpeg",
             "size_bytes": 2483112, "created_at": "2026-11-27 10:16:02", "url": "/requests/1/media/7" } ]
```

#### `POST /api/requests/{id}/media`: upload one photo or video (customer, own request)

One file per call, as `multipart/form-data` in the field **`file`**.

| Rule | |
|---|---|
| Who | Role `customer`, and the request must be theirs. Someone else's request or an unknown id returns `404`; admins and employees get `403`. Completed (`abgeschlossen`) or cancelled (`storniert`) requests return `409`. |
| Allowed types | Photos **JPG, PNG, WebP** ≤ **10 MB**; videos **MP4, MOV** ≤ **100 MB** |
| Type check | The file name must end in `.jpg`/`.jpeg`/`.png`/`.webp`/`.mp4`/`.mov`, **and** the real content (PHP `finfo`) must be one of those types and match the extension. Photos must also open as a valid image (`getimagesize`). The client's `Content-Type` is ignored. A PHP script renamed to `.jpg` is rejected with `415`. |
| Files per request | At most **10**. The request row is locked while counting, so parallel uploads can't exceed it. The 11th returns `409`. |
| Storage | Random names like `r12/9f86d081884c7d659a2feaa0c55ad015.jpg` under `C:\xampp\brovial_storage\uploads` (config `uploads.path` / env `UPLOAD_PATH`), **outside the web root**. The original name is only stored as display text (path parts and control characters removed). The folder also gets a deny-all `.htaccess` with the PHP engine off, in case it is ever moved under `htdocs`. |

**Location and other metadata are removed before a file is stored:**

- **Photos**:
  - The EXIF orientation is applied to the pixels first, so photos still appear the right way up.
  - Then GD decodes the photo and re-encodes it: JPEG and WebP at quality 90, PNG lossless.
  - This leaves no metadata at all: EXIF incl. **GPS**, XMP, IPTC, comments, PNG `eXIf`/text chunks and WebP `EXIF`/`XMP` chunks are all gone, along with anything hidden or appended in the file.
  - Photos over 40 megapixels are refused with `413`, which protects the server's memory.
  - **Needs PHP's GD extension** (`extension=gd` in `php.ini`, enabled). If GD isn't loaded, photo uploads are refused with `503 Fotos können derzeit nicht verarbeitet werden.`; a photo is never stored with its metadata.
- **Videos (MP4/MOV)**: there's no re-encoding (that would need ffmpeg). Instead, every container metadata box is renamed to `free` and filled with zeros, at the same size:
  - `moov/udta` (Android `©xyz` location)
  - `moov/meta` (iPhone `com.apple.quicktime.location.ISO6709`)
  - `udta`/`meta` inside tracks
  - Adobe XMP `uuid` boxes
  - timed metadata tracks (`hdlr` = `meta`)

  File length and all internal offsets stay identical, so the video plays unchanged.
- **Not covered for videos**: the *samples* of a timed metadata track lie in `mdat` between the video data. The track itself is removed, so players and tools no longer see it, but those sample bytes aren't overwritten. Phones rarely write such tracks; iPhones store the location in `moov/meta` and `udta`, which are removed.
- The database stores no location: `request_media` holds only type, original name, MIME type, size and the random path. The API returns no EXIF or GPS fields. The app requests no location permission on any platform.

```bash
curl -s -X POST "$BASE/requests/1/media" \
  -H "Authorization: Bearer $TOKEN" \
  -F "file=@/c/Users/User/Pictures/wand.jpg"
```

`201`: `{"success":true,"message":"Datei hochgeladen.","data":{"media":{ ...same fields as in "media" above... }}}`

Errors (always `{"success":false,"message":"…","code":NNN}`):

| Code | Message |
|---|---|
| `413` | `Fotos dürfen höchstens 10 MB groß sein.` / `Videos dürfen höchstens 100 MB groß sein.` |
| `415` | `Dieser Dateityp wird nicht unterstützt. Erlaubt sind Fotos (JPG, PNG, WebP) und Videos (MP4, MOV).`, `Dateiendung und Inhalt passen nicht zusammen.`, `Die Bilddatei ist beschädigt oder ungültig.` |
| `409` | `Pro Anfrage sind höchstens 10 Dateien möglich.` |
| `422` | `Bitte eine Datei auswählen.` / `Die Datei ist leer.` (with `errors.file`) |

#### `GET /api/requests/{id}/media/{mediaId}`: download a file (owner or admin)

```bash
curl -s "$BASE/requests/1/media/7" -H "Authorization: Bearer $TOKEN" -o wand.jpg
curl -s "$BASE/requests/1/media/8" -H "Authorization: Bearer $TOKEN" -H "Range: bytes=0-1048575" -o anfang.mp4
```

Only the customer who owns the request, and admins, can download. Other customers get `404`; employees get `403` for now.

The response is the file itself, not JSON, with these headers:
- `Content-Type`: the type detected at upload
- `X-Content-Type-Options: nosniff`
- `Content-Security-Policy: default-src 'none'; sandbox`
- `Content-Disposition: inline`

`Range` requests return `206 Partial Content`, which video players need for seeking. An invalid range returns `416`.

#### PHP upload limits

The largest allowed file is a 100 MB video, so PHP must accept at least that. A multipart body is slightly larger than the file it carries.

| Setting | Value | Where |
|---|---|---|
| `upload_max_filesize` | `100M` | `Backend/.htaccess` (Apache, applies immediately) and `C:\xampp\php\php.ini` (CLI / `php -S`) |
| `post_max_size` | `110M` | same |
| `max_input_time` | `300` (s) | same: slow mobile uploads of large videos |
| `max_file_uploads` | `1` | `Backend/.htaccess`: the API takes one file per call |
| `display_errors` | `off` | `Backend/.htaccess`: PHP warnings never end up inside JSON |
| `extension=gd` | enabled | `php.ini` only (extensions can't be loaded per directory): **restart Apache** after enabling it |

The original `php.ini` is saved as `C:\xampp\php\php.ini.bak-brovial`. If you change the app limits in `config.php` (`uploads.*`), change these too: `upload_max_filesize` must be at least `max_video_bytes`. An upload over `post_max_size` is answered with `413` before PHP reads it.

### Step 7: offers, appointments, chat, notifications, invoices

All endpoints need the JWT. Errors use the usual `{"success":false,"message":"…","code":NNN}` format.

- **Money** is returned as decimal strings (`"1043.70"`) and computed on the server in whole cents with commercial rounding. Clients never send totals.
- **Times** are local Berlin time (`"2026-12-03 08:00:00"`); input as `"2026-12-03T08:00"`.

```bash
ADMIN=$(curl -s -X POST "$BASE/auth/login" -H "Content-Type: application/json" \
  -d '{"email":"admin@brovial.de","password":"Admin!2026"}' | sed -E 's/.*"token":"([^"]+)".*/\1/')
```

#### Offers

| Endpoint | Who | What |
|---|---|---|
| `GET /api/admin/requests?status=neu&page=1` | admin | All requests with customer name, offer count and unread customer messages |
| `GET /api/admin/requests/{id}` | admin | Request with answers, media, customer contact and its offers |
| `POST /api/admin/requests/{id}/offer` | admin | New **draft** (`entwurf`), invisible to the customer |
| `GET` / `PUT /api/admin/offers/{id}` | admin | Read / replace items, discount, validity of a draft |
| `POST /api/admin/offers/{id}/send` | admin | Draft → `gesendet`. The request goes `neu` → `angebot_erstellt`. Older sent offers of the request expire. The customer is notified. |
| `GET /api/offers`, `GET /api/offers/{id}` | customer | Own offers, never drafts. Someone else's returns `404`. |
| `POST /api/offers/{id}/accept` | customer | → `angenommen`, request → `angenommen`, admins notified |
| `POST /api/offers/{id}/decline` `{"reason":"…"}` | customer | → `abgelehnt`. The optional reason (≤ 1000) is posted into the request chat. |

Sent offers past `valid_until` become `abgelaufen`, and answering them returns `409`. VAT is 19 % (`config.php` → `billing.vat_rate`), and validity defaults to 30 days.

```bash
curl -s -X POST "$BASE/admin/requests/1/offer" -H "Authorization: Bearer $ADMIN" -H "Content-Type: application/json" -d '{
  "items": [
    {"description": "Spachtelarbeiten Q3, Wände", "quantity": 42.5, "unit": "m2", "unit_price": 18.90, "service_id": 5},
    {"description": "Spachtelmasse", "quantity": 3, "unit": "stueck", "unit_price": 24.99, "item_type": "material"},
    {"description": "Anfahrt", "quantity": 1, "unit": "pauschal", "unit_price": 45, "item_type": "sonstiges"}
  ],
  "discount_percent": 5, "valid_until": "2026-12-31", "notes": "Preise inkl. Abdeckarbeiten."
}'
# → items 803.25 / 74.97 / 45.00, subtotal 923.22, discount 46.16, net 877.06, VAT 166.64, gross 1043.70
curl -s -X POST "$BASE/admin/offers/1/send" -H "Authorization: Bearer $ADMIN"
curl -s "$BASE/offers/1" -H "Authorization: Bearer $TOKEN"
curl -s -X POST "$BASE/offers/1/accept" -H "Authorization: Bearer $TOKEN"
curl -s -X POST "$BASE/offers/1/decline" -H "Authorization: Bearer $TOKEN" -H "Content-Type: application/json" -d '{"reason":"Zu teuer"}'
```

Item fields:
- `quantity` > 0 and `unit_price` ≥ 0 are JSON numbers with at most 2 decimals
- `unit` is `m2|m|stueck|std|pauschal`; `item_type` is `leistung|material|sonstiges`
- `service_id` must be one of the request's services
- `discount_percent` is 0–100
- at most 100 items, and the total must fit `DECIMAL(12,2)`

Errors point at the field, e.g. `items.0.quantity`.

#### Appointments

| Endpoint | Who | What |
|---|---|---|
| `GET /api/appointments` | customer | Own appointments with employee first name and initial |
| `POST /api/appointments` | customer | Slot request (`angefragt`), only after an accepted offer (request `angenommen`/`geplant`/`in_arbeit`, else `409`): Mon–Sat, from tomorrow, 07:00–19:00, quarter hours, 1–10 h, at most 3 open requests per request. Admins notified. |
| `POST /api/appointments/{id}/cancel` | customer | → `abgesagt`, only ≥ 24 h ahead (else `409`) |
| `GET /api/admin/appointments?from=YYYY-MM-DD&to=YYYY-MM-DD` | admin | Calendar (default: this week, max 3 months) |
| `POST /api/admin/appointments` | admin | Create (default `bestaetigt`), optionally with `employee_id` |
| `PUT /api/admin/appointments/{id}` | admin | Change `starts_at`+`ends_at`, `employee_id`, `status`, `notes`. Allowed: `angefragt → bestaetigt/abgesagt`, `bestaetigt → erledigt/abgesagt`. Confirming moves the request to `geplant`. Rules and customer notifications: see step 8, calendar. |

```bash
curl -s -X POST "$BASE/appointments" -H "Authorization: Bearer $TOKEN" -H "Content-Type: application/json" \
  -d '{"request_id": 1, "starts_at": "2026-12-03T08:00", "ends_at": "2026-12-03T12:00", "notes": "Bitte bei Müller klingeln."}'
curl -s -X PUT "$BASE/admin/appointments/1" -H "Authorization: Bearer $ADMIN" -H "Content-Type: application/json" \
  -d '{"status": "bestaetigt", "employee_id": 1}'
curl -s -X POST "$BASE/appointments/1/cancel" -H "Authorization: Bearer $TOKEN"
```

#### Chat and notifications

| Endpoint | Who | What |
|---|---|---|
| `GET /api/requests/{id}/messages?after_id=0` | customer (own) / admin | Oldest first. `after_id` returns only newer messages, for polling. Reading marks the other side's messages as read. Staff appear as `"BROVIAL"`. |
| `POST /api/requests/{id}/messages` `{"body":"…"}` | customer (own) / admin | 1–2000 characters; at most 20 messages per minute and user (`429` with `Retry-After`). Notifies the other side. |
| `GET /api/notifications` | everyone | Newest 50 plus `unread` |
| `POST /api/notifications/{id}/read`, `POST /api/notifications/read-all` | everyone | Mark as read |

`GET /api/requests` also returns `unread_messages` per request. Notification `link`s are in-app paths (`/angebote/5`, `/anfragen/3/chat`, `/termine`, `/rechnungen/7`).

```bash
curl -s -X POST "$BASE/requests/1/messages" -H "Authorization: Bearer $TOKEN" -H "Content-Type: application/json" -d '{"body":"Passt 9 Uhr?"}'
curl -s "$BASE/requests/1/messages?after_id=12" -H "Authorization: Bearer $TOKEN"
curl -s "$BASE/notifications" -H "Authorization: Bearer $TOKEN"
```

#### Invoices

| Endpoint | Who | What |
|---|---|---|
| `POST /api/admin/invoices` | admin | From an **accepted** offer (`{"request_id":1,"offer_id":1}`; at most one valid invoice per offer), or from own `items` like an offer. Optional: `issue_date` (≤ today), `service_date` (Leistungsdatum, ≤ issue date, default = issue date), `due_date` (default + 14 days), `notes`. Status `offen`; the customer is notified. |
| `GET /api/admin/invoices?status=offen`, `GET /api/admin/invoices/{id}` | admin | List / detail |
| `POST /api/admin/invoices/{id}/paid`, `POST /api/admin/invoices/{id}/cancel` | admin | `offen`/`ueberfaellig` → `bezahlt` / `storniert` |
| `GET /api/invoices`, `GET /api/invoices/{id}` | customer | Own invoices. Open ones past `due_date` show as `ueberfaellig`. |
| `GET /api/invoices/{id}/pdf` | owner / admin | PDF download (`Content-Disposition: attachment`) |
| `POST /api/invoices/{id}/pdf-link` | owner / admin | `{"url":"/invoices/7/pdf?token=…","expires_in":300}`: a 5-minute link that works **without** the Authorization header, for browsers and PDF viewers. The token is only valid for that invoice and can't be used as a login token. |

- **Numbering:** invoice numbers are sequential per year (`RE-2026-00001`), allocated under a row lock.
- **PDF:**
  - rendered once at creation and stored outside the web root in `C:\xampp\brovial_storage\invoices`, so an issued invoice never changes
  - contains everything § 14 UStG requires: seller and customer, number, invoice and service date, items, net amounts, VAT rate and amount, gross total, VAT ID and bank details
  - generated without a PDF library (`SimplePdf`)
- **Company details:** set the real company data in `config.php` → `company` (or the `COMPANY_*` environment variables). The current values are placeholders.

```bash
curl -s -X POST "$BASE/admin/invoices" -H "Authorization: Bearer $ADMIN" -H "Content-Type: application/json" -d '{"request_id": 1, "offer_id": 1}'
curl -s "$BASE/invoices/1/pdf" -H "Authorization: Bearer $TOKEN" -o Rechnung.pdf
curl -s -X POST "$BASE/invoices/1/pdf-link" -H "Authorization: Bearer $TOKEN"
curl -s -X POST "$BASE/admin/invoices/1/paid" -H "Authorization: Bearer $ADMIN"
```

Cancelling issues a proper Stornorechnung with its own number and negative amounts (see [step 8, part 3b](#step-8-part-3b-invoices-stornorechnung-ratings)).

### Step 8: admin dashboard, requests, customers

Every endpoint below calls `Auth::requireRole('admin')`: no token gives `401`, a customer or employee token gives `403`.

| Endpoint | Purpose |
|---|---|
| `GET /api/admin/dashboard` | Key figures: requests per status, open (`neu`) and in progress (`angenommen`, `geplant`, `in_arbeit`), offers awaiting an answer and drafts, net revenue this month and year (paid invoices), open and overdue invoices (count + gross sum), appointments in the next 7 days, open appointment requests, the next 5 appointments, unread customer messages, the 5 newest requests |
| `PUT /api/admin/requests/{id}/status` | Manual status change; body `{"status": "..."}` |
| `GET /api/admin/customers?search=&page=` | Customers with request count; `search` (≤ 100 characters) matches name, email, city and company |
| `GET /api/admin/customers/{id}` | Contact data, all requests, invoice totals `paid` / `outstanding` |
| `GET /api/admin/offers/{id}`, `PUT /api/admin/offers/{id}` | Read an offer; replace a **draft's** items, discount, validity and notes (`409` once sent) |

The status workflow is `neu → angebot_erstellt → angenommen → geplant → in_arbeit → abgeschlossen` (or `storniert`). Some steps happen automatically: sending an offer sets `angebot_erstellt`, accepting one sets `angenommen`, and confirming an appointment sets `geplant`. The admin can set these by hand:

| From | Allowed manually |
|---|---|
| `neu`, `angebot_erstellt` | `storniert` |
| `angenommen` | `geplant`, `in_arbeit`, `storniert` |
| `geplant` | `in_arbeit`, `storniert` |
| `in_arbeit` | `abgeschlossen`, `storniert` |
| `abgeschlossen`, `storniert` | – (final) |

Any other change returns `409` with `errors.status`, and an unknown status returns `422`. Cancelling also expires the request's draft and sent offers and cancels its requested and confirmed appointments, in one transaction. The customer gets a notification for each manual change.

```bash
curl -s "$BASE/admin/dashboard" -H "Authorization: Bearer $ADMIN"
# → {"success":true,"message":"OK","data":{"dashboard":{"requests":{"by_status":{"neu":1,...},"open":1,"in_progress":0},
#    "offers":{"awaiting_answer":0,"drafts":0},"revenue":{"month_net":"0.00","month_gross":"0.00","year_net":"0.00"},
#    "invoices":{"open_count":0,"open_sum":"0.00","overdue_count":0,"overdue_sum":"0.00"},
#    "appointments":{"next_7_days":0,"requested":0,"upcoming":[]},"unread_messages":0,"recent_requests":[...]}}}

curl -s -X PUT "$BASE/admin/requests/1/status" -H "Authorization: Bearer $ADMIN" -H "Content-Type: application/json" \
  -d '{"status": "in_arbeit"}'
# angebot_erstellt → abgeschlossen:
# → 409 {"success":false,"message":"...","code":409,"errors":{"status":"..."}}
# {"status": "fertig"}:
# → 422 {"success":false,"message":"Bitte überprüfen Sie Ihre Eingaben.","code":422,"errors":{"status":"Ungültiger Status."}}

curl -s "$BASE/admin/customers?search=kunde" -H "Authorization: Bearer $ADMIN"
# → {"success":true,"message":"OK","data":{"customers":[{"id":2,"first_name":"Max","last_name":"Mustermann",
#    "email":"kunde@brovial.de",...,"is_active":true,"request_count":0}],"meta":{"page":1,"per_page":20,"total":1,"total_pages":1}}}
curl -s "$BASE/admin/customers/2" -H "Authorization: Bearer $ADMIN"

curl -s -X PUT "$BASE/admin/offers/1" -H "Authorization: Bearer $ADMIN" -H "Content-Type: application/json" -d '{
  "items": [{"description": "Anfahrt", "quantity": 1, "unit": "pauschal", "unit_price": 45, "item_type": "sonstiges"}],
  "discount_percent": 0, "valid_until": "2027-01-31"
}'

curl -s "$BASE/admin/dashboard" -H "Authorization: Bearer $TOKEN"   # customer token → 403
```

### Step 8, part 2: calendar and employees

**Calendar endpoints** (admin only: `401` without token, `403` for customers and employees):

| Endpoint | Purpose |
|---|---|
| `GET /api/admin/appointments?from=&to=&employee_id=&cancelled=0` | Appointments overlapping the dates (inclusive, max 3 months). Each comes with the employee colour, customer name and phone, job address and request status. `employee_id` shows one employee only; `cancelled=0` leaves out cancelled appointments |
| `GET /api/admin/appointments/{id}` | One appointment, same fields |
| `POST /api/admin/appointments` | `{request_id, starts_at, ends_at, employee_id?, status?: bestaetigt\|angefragt, title?, notes?}`. Requests that are `storniert` or `abgeschlossen` return `409` |
| `PUT /api/admin/appointments/{id}` | Confirm, reschedule, assign, complete or cancel |

**Rules:**
- **No double booking.** An employee can't have two *open* appointments (`angefragt` or `bestaetigt`) that overlap. Back-to-back slots like 08–12 and 12–14 are allowed, and cancelled or done appointments free the slot. A clash returns `409` with `errors.employee_id` and a message naming the clash, e.g. *„Sabine Krüger ist zu dieser Zeit bereits eingeplant: Mi., 09.12.2026, 08:00–12:00 Uhr (Anfrage BR-2026-000012). Bitte eine andere Zeit oder einen anderen Mitarbeiter wählen."* The check runs in the transaction after `SELECT … FOR UPDATE` on the employee row, so two admins booking at the same moment can't both get through. The backend test sends two parallel requests to check this.
- **Done only after the start.** `erledigt` is accepted once the appointment has begun (otherwise `409`).
- **Final appointments.** `abgesagt` and `erledigt` appointments can't be moved or reassigned (`409`); only their notes can still change.
- **Inactive employees** can't be assigned (`422`).

**Customer notifications** (all link to `/termine`):

| Event | Type | Title | Body |
|---|---|---|---|
| Confirm (or create as `bestaetigt`) | `appointment_confirmed` | Termin bestätigt | time + employee |
| Reschedule (time changed) | `appointment_rescheduled` | Termin verschoben | new time, employee, „(bisher …)“ |
| Complete | `appointment_completed` | Termin erledigt | |
| Cancel | `appointment_cancelled` | Termin abgesagt | |

**Employee endpoints:**

| Endpoint | Purpose |
|---|---|
| `GET /api/admin/employees?status=active\|inactive\|all` | Default `active`. Each employee has `appointment_count`, `upcoming_count` and `has_login` (the linked user id is not exposed) |
| `GET /api/admin/employees/{id}` | Employee plus the next 20 open appointments |
| `POST /api/admin/employees`, `PUT /api/admin/employees/{id}` | `first_name`, `last_name` (required, ≤ 100). Optional: `email` (valid, unique among employees, else `409`), `phone` (digits, space, `+ ( ) / -`), `position`, `hourly_rate` (number, 0–9999.99, max. 2 decimals), `calendar_color` (`#RRGGBB`, default `#FFC400`) |
| `POST /api/admin/employees/{id}/deactivate` | Refused with `409` while open appointments lie ahead (*„Der Mitarbeiter hat noch 2 anstehende Termine …"*). Also locks the employee's own login (`users.is_active = 0`; the API then answers `401`) |
| `POST /api/admin/employees/{id}/activate` | Reactivates the employee and the login |
| `DELETE /api/admin/employees/{id}` | Only for employees who never had an appointment and have no login (`409` otherwise: deactivate instead, so the appointment history stays) |

```bash
curl -s -X POST "$BASE/admin/employees" -H "Authorization: Bearer $ADMIN" -H "Content-Type: application/json" -d '{"first_name": "Mia", "last_name": "Schulz", "position": "Malerin", "hourly_rate": 45.5, "calendar_color": "#1565C0"}'
# → 201 {"success":true,"message":"Mitarbeiter angelegt.","data":{"employee":{"id":5,...,"hourly_rate":"45.50","calendar_color":"#1565C0","is_active":true,"has_login":false,"appointment_count":0,"upcoming_count":0}}}

curl -s -X POST "$BASE/admin/appointments" -H "Authorization: Bearer $ADMIN" -H "Content-Type: application/json" -d '{"request_id": 1, "starts_at": "2026-12-09T08:00", "ends_at": "2026-12-09T12:00", "employee_id": 2}'
# same employee 10:00–14:00 again:
# → 409 {"success":false,"message":"Sabine Krüger ist zu dieser Zeit bereits eingeplant: ...","code":409,
#        "errors":{"employee_id":"Zeitüberschneidung mit einem anderen Termin."}}

curl -s -X PUT "$BASE/admin/appointments/1" -H "Authorization: Bearer $ADMIN" -H "Content-Type: application/json" -d '{"starts_at": "2026-12-09T13:00", "ends_at": "2026-12-09T16:00"}'          # reschedule
curl -s -X PUT "$BASE/admin/appointments/1" -H "Authorization: Bearer $ADMIN" -H "Content-Type: application/json" -d '{"status": "erledigt"}'                                                    # complete (after the start)
curl -s "$BASE/admin/appointments?from=2026-12-07&to=2026-12-13&employee_id=2&cancelled=0" -H "Authorization: Bearer $ADMIN"

curl -s -X POST "$BASE/admin/employees/2/deactivate" -H "Authorization: Bearer $ADMIN"
curl -s -X DELETE "$BASE/admin/employees/5" -H "Authorization: Bearer $ADMIN"
```

### Step 8, part 3a: catalog editor and admin chat

**Catalog endpoints** (admin only: `401` without token, `403` for customers and employees):

| Endpoint | Purpose |
|---|---|
| `GET /api/admin/services` | All services (active and inactive) in catalog order. Each has `question_count`, `active_question_count` and `request_count` (requests using it). Also returns `icons`, the symbol names the app can show |
| `POST /api/admin/services` | `name` (2–120), `icon` (from `icons`), `short_description?` (≤ 255), `description?` (≤ 5000), `slug?` (otherwise made from the name: „Türen und Fenster“ → `tueren-und-fenster`; unique, else `409`), `is_active?` (default `true`) |
| `GET /api/admin/services/{id}` | Service with **all** questions and options (incl. inactive), each with `answer_count` |
| `PUT /api/admin/services/{id}` | Same fields; the slug stays unless one is given |
| `PUT /api/admin/services/order` | `{"ids": [...]}`: every service id exactly once (else `422`); sets `sort_order` 10, 20, … |
| `POST /api/admin/services/{id}/activate`, `…/deactivate` | Show in / hide from the public catalog. New requests for an inactive service are refused (`422`) |
| `DELETE /api/admin/services/{id}` | Only if no request uses it (`409` otherwise, „… bitte stattdessen deaktivieren“); its questions and options go with it |
| `POST /api/admin/services/{id}/questions` | `label` (≤ 255), `field_type` (`single_choice`, `multi_choice`, `number`, `text`, `textarea`, `boolean`, `date`), `category?` (`allgemein`, `menge`, `material`), `unit?` (`m2`, `m`, `stueck`; number fields only), `min_value?`/`max_value?` (number fields only, ≥ 0, max. 2 decimals, min ≤ max), `is_required?` (boolean), `help_text?`, `placeholder?` |
| `PUT /api/admin/questions/{id}` | Same fields. The **field type** of an answered question can't change (`409`): old answers would no longer fit |
| `PUT /api/admin/services/{id}/questions/order` | `{"ids": [...]}` (all questions of the service) |
| `POST /api/admin/questions/{id}/activate`, `…/deactivate`, `DELETE /api/admin/questions/{id}` | Delete only if never answered |
| `POST /api/admin/questions/{id}/options` | `label`, `value?` (key `[a-z0-9_]`, otherwise made from the label: „Silikon (Bad & Küche)“ → `silikon_bad_kueche`, with `_2`, `_3` … if taken). Choice questions only (`409`) |
| `PUT /api/admin/options/{id}` | `label` only; the `value` stays, so stored answers keep their meaning |
| `PUT /api/admin/questions/{id}/options/order`, `POST /api/admin/options/{id}/activate`, `…/deactivate`, `DELETE /api/admin/options/{id}` | Delete only if never chosen |

**Rules:**
- **Used items are kept.** A service in a request, an answered question or a chosen option can only be deactivated, never deleted. The foreign keys (`ON DELETE RESTRICT`) enforce the same. Old requests keep showing their answers.
- **Hidden choice questions.** A choice question without active options disappears from the customer form. The admin page warns about it.

**Malerarbeiten / Streichen** are refused at two levels:
1. **API:** a German `422` on the field (*„Malerarbeiten und Streichen bietet BROVIAL nicht an.“*) for service name, slug, descriptions, question label / help text / placeholder, and option label / value.
2. **Database:** CHECK constraints refuse the same words even for direct SQL, case-insensitive through the table collation (so „MALER“ and „Anstreicher“ are caught). Migration `002_catalog_no_painting.sql` adds the new ones. If a violation ever slips past the validation, MySQL error 3819 becomes a `422` too.

**Chat:**

| Endpoint | Purpose |
|---|---|
| `GET /api/admin/conversations?filter=all\|unread` | Inbox: every request with messages, newest first, with `customer_name`, `last_body` (≤ 140 characters + „…“), `last_from_customer`, `unread` (customer messages not yet read), and `unread_total` |
| `GET/POST /api/requests/{id}/messages` | Same endpoints as the customer's (step 7). For an admin, reading marks the customer's messages as read; replies appear to the customer as „BROVIAL“ and trigger a notification |

```bash
curl -s -X POST "$BASE/admin/services" -H "Authorization: Bearer $ADMIN" -H "Content-Type: application/json" -d '{"name": "Malerarbeiten", "icon": "construction"}'
# → 422 {"success":false,"message":"Bitte überprüfen Sie Ihre Eingaben.","code":422,"errors":{"name":"Malerarbeiten und Streichen bietet BROVIAL nicht an."}}

curl -s -X POST "$BASE/admin/services" -H "Authorization: Bearer $ADMIN" -H "Content-Type: application/json" -d '{"name": "Fugenarbeiten", "icon": "bathtub", "is_active": false}'
# → 201 {"success":true,"message":"Dienstleistung angelegt.","data":{"service":{"id":17,"slug":"fugenarbeiten","is_active":false,"questions":[],...}}}
curl -s -X POST "$BASE/admin/services/17/questions" -H "Authorization: Bearer $ADMIN" -H "Content-Type: application/json" -d '{"label": "Fugenlänge", "field_type": "number", "unit": "m", "min_value": 1, "is_required": true}'
curl -s -X POST "$BASE/admin/services/17/questions" -H "Authorization: Bearer $ADMIN" -H "Content-Type: application/json" -d '{"label": "Welche Fugen?", "field_type": "single_choice"}'
curl -s -X POST "$BASE/admin/questions/101/options" -H "Authorization: Bearer $ADMIN" -H "Content-Type: application/json" -d '{"label": "Silikon"}'
curl -s -X PUT "$BASE/admin/services/17/questions/order" -H "Authorization: Bearer $ADMIN" -H "Content-Type: application/json" -d '{"ids": [101, 100]}'
curl -s -X POST "$BASE/admin/services/17/activate" -H "Authorization: Bearer $ADMIN"
curl -s -X DELETE "$BASE/admin/services/5" -H "Authorization: Bearer $ADMIN"
# → 409 {"success":false,"message":"Diese Dienstleistung wird in 3 Anfragen verwendet und kann deshalb nicht gelöscht werden. Bitte stattdessen deaktivieren.","code":409}

curl -s "$BASE/admin/conversations?filter=unread" -H "Authorization: Bearer $ADMIN"
curl -s -X POST "$BASE/requests/1/messages" -H "Authorization: Bearer $ADMIN" -H "Content-Type: application/json" -d '{"body": "Am Dienstag ab 8 Uhr."}'
```

### Step 8, part 3b: invoices, Stornorechnung, ratings

**Invoices (admin).** Creating, listing and marking paid are unchanged from step 7. The list filter `status` also accepts `storno`, and list rows include `cancels_number` and `cancelled_by_number`.

| Endpoint | Purpose |
|---|---|
| `POST /api/admin/invoices/{id}/cancel` | `{"reason?": "…"}` (≤ 500). Cancels an `offen`, `ueberfaellig` **or `bezahlt`** invoice and issues its **Stornorechnung** (`201`, returns `invoice` and `storno`) |

**The Stornorechnung** is its own invoice:
- **Number:** the next number of the same sequence (`RE-2026-00042`), so there are no gaps.
- **Status:** `storno`. It points to the original with `cancels_invoice_id` (at most one per invoice, enforced by a unique key).
- **Dates:** issued today, with the original's service date.
- **Lines and totals:** every line has a negative quantity (unit price unchanged, line total negative), and all totals are negated, e.g. gross `-1043.70`, discount `-46.16`.
- **The original** keeps its number and PDF unchanged, becomes `storniert`, and shows `cancelled_by_number`.
- **PDF:**
  - Title *Stornorechnung RE-…*, *Storno zu Rechnung RE-… vom …*, and the reason.
  - The discount line reads `+46,16 €` (added back).
  - For a paid original: a refund note; otherwise: *„… ist damit aufgehoben. Bitte zahlen Sie diese Rechnung nicht mehr.“*
  - Download name `Stornorechnung-RE-….pdf`.
- **Customer:** notified (`invoice_cancelled`, link to the storno) and sees both documents.
- **Revenue:** the cancelled invoice no longer counts; a storno never counts.
- **Locked:** a Stornorechnung can't be paid or cancelled (`409`).
- **Database:** `invoice_items.quantity` must be `≠ 0`; negative values only appear on Stornorechnungen. Migration `003_storno_invoices.sql` adds the status value, the reference column and the reason.

**Ratings.**

| Endpoint | Who | Purpose |
|---|---|---|
| `POST /api/requests/{id}/review` | customer (own request) | `{"rating": 1–5, "comment?": "…"}` (≤ 2000). Only when the request is `abgeschlossen` (`409` otherwise), once per request (`409`). Admins get a `review_created` notification |
| `GET /api/requests/{id}` | customer | now includes `review` (or `null`) and `can_review` |
| `GET /api/admin/reviews?rating=1–5&page=` | admin | Ratings with customer and request, newest first, plus `summary` (`count`, `average`, `distribution`) |
| `GET /api/admin/requests/{id}`, `GET /api/admin/dashboard` | admin | include the request's `review` / the rating `summary`; the request detail also lists its `invoices` |

```bash
curl -s -X POST "$BASE/admin/invoices/12/cancel" -H "Authorization: Bearer $ADMIN" -H "Content-Type: application/json" -d '{"reason": "Doppelt berechnet."}'
# → 201 {"success":true,"message":"Rechnung storniert. Stornorechnung RE-2026-00013 erstellt.",
#        "data":{"invoice":{"id":12,"status":"storniert","cancelled_by_number":"RE-2026-00013",...},
#                "storno":{"id":13,"status":"storno","cancels_number":"RE-2026-00012","gross_total":"-1043.70",
#                          "items":[{"quantity":-42.5,"unit_price":"18.90","total":"-803.25",...}],...}}}
curl -s -X POST "$BASE/admin/invoices/13/paid" -H "Authorization: Bearer $ADMIN"
# → 409 {"success":false,"message":"Eine Stornorechnung kann weder bezahlt noch storniert werden.","code":409}
curl -s "$BASE/admin/invoices?status=storno" -H "Authorization: Bearer $ADMIN"

curl -s -X POST "$BASE/requests/1/review" -H "Authorization: Bearer $TOKEN" -H "Content-Type: application/json" -d '{"rating": 4, "comment": "Pünktlich und sauber."}'
# → 201 {"success":true,"message":"Vielen Dank für Ihre Bewertung!","data":{"review":{"id":1,"request_id":1,"rating":4,...}}}
# before completion → 409 "Eine Bewertung ist erst nach Abschluss des Auftrags möglich."
curl -s "$BASE/admin/reviews?rating=5" -H "Authorization: Bearer $ADMIN"
```

### References (portfolio): „Unsere Arbeiten“

The admin shows finished jobs as references: a title, a description, optionally the service, city and completion month, and up to **20 photos** with captions. Only **published** references are public; drafts are visible to admins only.

| Endpoint | Who | Purpose |
|---|---|---|
| `GET /api/projects?service_id=` | public | Published references, in the admin's order, each with `cover` and `images` |
| `GET /api/projects/{id}` | public | One published reference (`404` for drafts) |
| `GET /api/projects/{id}/images/{imageId}?size=thumb` | public / admin | The photo (max. 1920 px) or its preview (max. 640 px). Published: `Cache-Control: public, max-age=604800, immutable`; drafts: admins only, `private, no-store` |
| `GET /api/admin/projects` | admin | All references incl. drafts, plus `max_images` |
| `POST /api/admin/projects` | admin | `{"title", "description?", "service_id?", "city?", "completed_on?"}`. Title 2–150, description ≤ 5000, city ≤ 100, date not in the future. Created as a draft, shown first (`201`) |
| `GET` / `PUT` / `DELETE /api/admin/projects/{id}` | admin | Read, edit (same fields), delete with all photo files |
| `POST /api/admin/projects/{id}/publish` / `unpublish` | admin | Publishing needs at least one photo (`409` with `errors.images`) |
| `PUT /api/admin/projects/order` | admin | `{"ids": [3, 1, 2]}`: every reference exactly once |
| `POST /api/admin/projects/{id}/images` | admin | multipart field `file`: JPG, PNG or WebP, ≤ `uploads.max_image_bytes` (`201`). 21st photo → `409` |
| `PUT /api/admin/projects/{id}/images/{imageId}` | admin | `{"caption": "…"}` (≤ 255, `null` removes it) |
| `DELETE /api/admin/projects/{id}/images/{imageId}` | admin | Deletes the photo and its files. Deleting the last photo also unpublishes the reference |
| `PUT /api/admin/projects/{id}/images/order` | admin | `{"ids": [...]}`: the first photo is the cover |

**Uploaded photos:**
- **Type:** the real type is checked with `finfo` and `getimagesize` (both must agree with the extension); otherwise `415`.
- **Clean copy:** every photo is re-encoded with GD, which drops all EXIF/GPS metadata (the EXIF orientation is applied first, so photos stay upright). Without GD the upload returns `503`.
- **Sizes:** stored at max. 1920 px plus a 640 px preview.
- **Storage:** random file names under `uploads/portfolio/p{id}/`, never the original name, behind a deny-all `.htaccess`. Photos are only served through the API.
- **No painting:** title, description and captions mentioning Maler/Streich are refused (`422`), by the API and by `CHECK` constraints in the database.

**In the app:** `/referenzen` (menu „Referenzen“) shows the references as cards with a service filter; `/referenzen/:id` shows a gallery (arrows, thumbnails, tap for a zoomable full-screen view), the description and „Ähnlichen Auftrag anfragen“. The start page shows the newest ones under „Aus unserer Arbeit“ (hidden while there are none). The admin works in `/admin/referenzen`.

```bash
curl -s -X POST "$BASE/admin/projects" -H "Authorization: Bearer $ADMIN" -H "Content-Type: application/json" \
  -d '{"title": "Bad komplett saniert", "description": "Fliesen bis zur Decke, neue Dusche.", "service_id": 7, "city": "Berlin", "completed_on": "2026-05-12"}'
# → 201 {"success":true,"message":"Referenz angelegt.","data":{"project":{"id":1,"is_published":false,"images":[],"cover":null,...}}}
curl -s -X POST "$BASE/admin/projects" -H "Authorization: Bearer $ADMIN" -H "Content-Type: application/json" -d '{"title": "Fassade streichen"}'
# → 422 {"success":false,"message":"Bitte überprüfen Sie Ihre Eingaben.","code":422,"errors":{"title":"Malerarbeiten und Streichen bietet BROVIAL nicht an."}}
curl -s -X POST "$BASE/admin/projects/1/publish" -H "Authorization: Bearer $ADMIN"
# without photos → 409 {"success":false,"message":"Bitte zuerst mindestens ein Foto hochladen.","code":409,"errors":{"images":"Mindestens ein Foto nötig."}}
curl -s -X POST "$BASE/admin/projects/1/images" -H "Authorization: Bearer $ADMIN" -F "file=@bad-vorher.jpg"
# → 201 {"success":true,"message":"Foto hochgeladen.","data":{"image":{"id":1,"width":1920,"height":1280,
#        "url":"/projects/1/images/1","thumb_url":"/projects/1/images/1?size=thumb","caption":null,...}}}
curl -s -X PUT "$BASE/admin/projects/1/images/1" -H "Authorization: Bearer $ADMIN" -H "Content-Type: application/json" -d '{"caption": "Vorher"}'
curl -s -X POST "$BASE/admin/projects/1/publish" -H "Authorization: Bearer $ADMIN"
# → {"success":true,"message":"Referenz veröffentlicht.",...}
curl -s "$BASE/projects?service_id=7"
curl -s "$BASE/projects/1/images/1?size=thumb" -o vorschau.jpg
```

Migration `004_portfolio.sql` adds the tables `projects` and `project_images`.

### Tests

Integration tests send real HTTP requests to the running server. They create `apitest+…@example.test` accounts and delete them, including their requests and notifications, before and after the run.

```bash
/c/xampp/php/php.exe Backend/tests/api_test.php                                                  # Apache, port 8080
/c/xampp/php/php.exe Backend/tests/api_test.php http://localhost:8000/api --skip-large-upload    # php -S
```

**Fresh-install check** (DDL.sql + DML.sql into an empty database, all tests against it, then drop it). `DB_NAME` overrides the database for both the server and the test script:

```bash
"$MYSQL" -u root -p0000 -e "CREATE DATABASE brovial_fresh CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci"
"$MYSQL" -u root -p0000 --default-character-set=utf8mb4 brovial_fresh < Backend/DDL/DDL.sql
"$MYSQL" -u root -p0000 --default-character-set=utf8mb4 brovial_fresh < Backend/DML/DML.sql
DB_NAME=brovial_fresh /c/xampp/php/php.exe -S 127.0.0.1:8010 -t Backend/public &
DB_NAME=brovial_fresh /c/xampp/php/php.exe Backend/tests/api_test.php http://127.0.0.1:8010/api --skip-large-upload
"$MYSQL" -u root -p0000 -e "DROP DATABASE brovial_fresh"
```

`--skip-large-upload` skips the 100 MB upload check. PHP's single-threaded built-in server on Windows can hang on a body that size; run that check against Apache.

The 640 checks cover:
- step 8:
  - **Stornorechnung:** next number of the same sequence, reference both ways, every line and total negated, PDF title / reference / reason / refund note, paid invoices can be cancelled, no paying or cancelling of a storno or a cancelled invoice, revenue drops by the cancelled net amount, customer notification and list, the DB refuses quantity 0
  - **ratings:** only own and completed requests, once per request, 1–5 as integer, comment length, admin list / filter / summary, notification, the DB refuses 6 stars
  - **production start check:** development JWT key, short key, debug and every template placeholder refused; a filled-in template passes; a second server started with `APP_ENV=production` answers `503` with the development key and `200` with its own key
  - **catalog editor:** role checks on all endpoints; Maler/Streich refused by the API in every text field **and by the database for direct SQL**; slugs and option values generated and unique; unit/range only for numbers; reorder with missing, duplicate or foreign ids refused; used service / answered question / chosen option can't be deleted, only deactivated; no type change for answered questions; inactive items disappear from the public form and new requests; old requests keep their answers; catalog order restored after the test
  - **admin inbox:** newest first, unread counts, 140-character preview, `filter=unread`, reading marks read, reply notifies the customer
  - **admin dashboard, status workflow, customers:** figures match the database, allowed and refused status changes, cancelling expires offers and appointments, search with literal `%`
  - **employees:** every endpoint without token / as customer / as employee (`401`/`403`), validation (names, email, phone, colour, rate), unique email, deactivate refused with open appointments, inactive employees can't be booked, delete only without appointments or login, deactivation locks the employee's login
  - **calendar:** overlap inside / around / partly, proposals also blocked, back-to-back allowed, cancelled appointments free the slot, refused changes save nothing, **two parallel bookings → exactly one `201`**, reschedule and completion notifications with old and new time, no completion before the start, final appointments can't be moved, filters by employee and without cancelled ones
- step 7:
  - **offers:** totals to the cent, every validation rule, overflow guard, drafts hidden, send/supersede, accept/decline (reason into the chat), expiry, role and ownership checks
  - **appointments:** slot rules (tomorrow, no Sundays, 07–19 h, quarter hours, 1–10 h), 3 open requests, 24 h cancellation, employee overlap, status transitions, notifications
  - **chat:** both directions, read markers, `after_id` polling, unread counts, rate limit
  - **notifications:** list, read, read-all, other users' ids
  - **invoices:** from an offer and from own items, consecutive numbers, date rules, PDF content incl. WinAnsi umlauts and €, download link (expired, tampered, other invoice, login token rejected), paid/cancelled/overdue
- location data:
  - a JPEG with GPS and orientation 6, a PNG with `eXIf`/text and orientation 8, and a WebP with an `EXIF` chunk: stored without any EXIF/GPS, with rotation applied to the pixels (checked by pixel colour)
  - an MP4 with location in `udta`, Apple `meta`, a timed metadata track and XMP: no coordinates left, same length, video data intact
  - no location columns in the database and no location fields in the API
  - without GD, photo uploads return `503` instead of storing GPS
- media:
  - role and ownership
  - all 5 allowed types, with the client's `Content-Type` ignored
  - rejects a **PHP script renamed to .jpg**, a JPEG header followed by PHP code, GIF, SVG, HTML, a `.php` name, and extension/content mismatches
  - empty files, 10 MB / 100 MB limits, and the 10-file limit
  - random storage names outside the web root, and path stripping of the original name
  - download permissions and headers, and `Range`/`206`/`416`
  - the test cleanup also deletes uploaded files from disk
- all endpoints and the exact error format
- input validation, and quotes and SQL in input
- JWT tampering, `alg=none`, expiry and wrong-key tokens
- deactivated accounts and both login lock rules
- CORS
- requests:
  - role checks
  - every field type round-trip
  - every rejection rule
  - other customers' requests hidden
  - pagination
  - nothing stored on `422`

---

## Flutter app (`Frontend/`)

Flutter 3.44 / Dart 3.12 at `C:\src\flutter`. Run `flutter` from **PowerShell**; it fails in Git Bash.

### Run

```powershell
cd Frontend
flutter pub get
flutter run -d chrome                                   # web, uses http://localhost:8080/OmarApp/Backend/api
flutter run -d emulator-5554 --dart-define=API_BASE_URL=http://10.0.2.2:8080/OmarApp/Backend/api   # Android emulator
```

The API base URL is defined in one place only, [`lib/core/config/app_config.dart`](Frontend/lib/core/config/app_config.dart). Use `--dart-define=API_BASE_URL=...` to point a build somewhere else without code changes. The app never talks to the database directly.

Platform notes:
- **Android:** minSdk 24 (needed by `flutter_secure_storage`), auto-backup off (restored backups break the stored token), plain `http` allowed in **debug builds only**.
- **iOS:** plain `http` allowed to local addresses only (`NSAllowsLocalNetworking`). German permission texts for photos, camera and microphone (`image_picker`).
- **Web:** the JWT is kept in WebCrypto-encrypted localStorage, which only works on `https` or `localhost`. The package marks its web support as experimental.

### Structure

```
lib/
├── main.dart                 # creates API client, token storage, restores the session
├── app.dart                  # MaterialApp.router, theme, German localization, providers
├── core/
│   ├── api/                  # ApiClient (JSON, JWT header, errors → ApiException)
│   ├── config/app_config.dart
│   ├── l10n/app_de.arb       # all UI texts, German (template; generated: app_localizations*.dart)
│   ├── l10n/app_en.arb       # the same texts in English
│   ├── layout/breakpoints.dart
│   ├── router/               # go_router routes + login redirect rules
│   ├── storage/token_storage.dart   # JWT in flutter_secure_storage
│   ├── theme/                # black #111111 / yellow #FFC400 / white, Material 3
│   └── widgets/              # logo, footer, page header, "Noch nicht angebunden" badge
├── models/
│   ├── service.dart, question.dart     # catalog + dynamic questions (7 field types, units m²/m/Stück)
│   ├── form_answer.dart                # answers while filling in (choice, number, text, bool, date)
│   ├── request_draft.dart              # everything entered → POST /requests JSON
│   ├── service_request.dart            # stored requests: status, services, typed answers, media
│   ├── media_attachment.dart           # picked files + MediaLimits (types, sizes, count)
│   └── user.dart
├── services/                 # AuthApi, CatalogApi, RequestsApi
├── providers/                # AuthProvider, CatalogProvider (Provider / ChangeNotifier)
└── features/
    ├── request_form/
    │   ├── engine/           # QuestionField (renders any API question), validateAnswer, DateField
    │   ├── steps/            # 1 Leistungen · 2 Angaben · 3 Details & Fotos
    │   ├── media/            # picker (image_picker behind an interface) + media section
    │   ├── request_form_controller.dart   # state, step validation, server-error mapping
    │   └── request_form_page.dart
    ├── requests/             # "Meine Anfragen" list + detail
    └── home, catalog, auth, account, placeholders, shell, errors
```

### Request form

The form is built entirely from `GET /api/services/{id}/questions`, so new questions added in the database appear without app changes:

1. **Leistungen:** pick one or more services. Each selection loads its questions in the background.
2. **Angaben:** one section per service, with its questions grouped into *Allgemein*, *Mengen* and *Material*, plus an optional note.

   | `field_type` | Input |
   |---|---|
   | `single_choice` | Choice chips, one at a time |
   | `multi_choice` | Filter chips, several |
   | `number` | Number field with unit suffix (m², m, Stück); accepts `12,5` or `12.5`, at most 2 decimals, within the question's min/max |
   | `text` | Single line, ≤ 255 |
   | `textarea` | Multi-line, ≤ 5000 |
   | `boolean` | "Ja" / "Nein" chips (unanswered ≠ "Nein") |
   | `date` | German calendar, shown as `dd.MM.yyyy` |

   Required questions are marked with `*`.
3. **Details & Fotos:**
   - address (prefilled from the profile), optional preferred date (not in the past) and description
   - photos and videos: the same rules as the server, at most 10 files, photos JPG/PNG/WebP ≤ 10 MB, videos MP4/MOV ≤ 100 MB. Other types (HEIC, GIF, WebM, PDF, …) and oversized files are rejected with a German message before anything is sent. Picked photos show a ≈200 px thumbnail; only the small preview is kept in memory, not the full image. The picker asks the platform to re-encode photos as JPEG (quality 90, at most 4000 px).

After "Anfrage senden" creates the request, the confirmation screen uploads the files one by one (`POST /api/requests/{id}/media`), each with a progress bar. Each file ends as "Hochgeladen" or with the server's German error and an "Erneut versuchen" button. The request itself is already saved, so a failed upload never loses it. In "Meine Anfragen", the detail page loads photo previews through the authenticated download, and tapping a preview opens the full image. Videos show name and size.

"Weiter" and "Anfrage senden" check each step first, using the same rules as the server. Every message appears under its field, and the page scrolls to the first one. Server `422` field errors (`service.5.question.26`, `zip`, …) land on the same fields, and the form jumps back to the step that holds them. Answers are kept when going back, or when a service is deselected and selected again. Only the services selected at the end are sent.

### Languages

The app is German by default and also available in **English**. The **DE / EN** switch in the app bar (all screen sizes) changes the language at once. The choice is remembered on the device (`brovial_language` in the platform's secure storage) and restored at the next start.

| What | German | English |
|---|---|---|
| All app texts (588) | `lib/core/l10n/app_de.arb` | `lib/core/l10n/app_en.arb` |
| Weekday and month names, time suffix | „Mi., 03.12.2026, 08:00–12:00 Uhr“, „Dezember 2026“ | „Wed, 03.12.2026, 08:00–12:00“, „December 2026“ |
| Date picker, Material dialogs | German | English |
| Numbers, amounts, numeric dates | `1.043,70 €`, `03.12.2026` | same (they match the German invoices) |
| **Messages from the server** (errors, field errors, notifications), PDFs, service catalog | German | **German** (not translated) |

**Adding a text:**
1. Add it to `app_de.arb` (with `@key` placeholder metadata) and to `app_en.arb`.
2. Run `flutter gen-l10n`.
3. Run `flutter test`. `test/localization_test.dart` fails if a key or placeholder is missing in English, and checks many customer and admin screens in English at phone, tablet and desktop sizes for layout overflow.

### Routes

| Path | Page | Login |
|---|---|---|
| `/` | Start page: hero, "So funktioniert's", service grid, call to action | – |
| `/leistungen`, `/leistungen/:id` | Catalog, service detail with form questions | – |
| `/login`, `/registrieren` | Login, registration | – |
| `/konto` | Profile + logout | ✔ |
| `/anfrage?leistung=:id` | Dynamic request form (`leistung` preselects a service) | ✔ customer |
| `/anfragen`, `/anfragen/:id` | "Meine Anfragen": list with status, detail with all answers; once completed, a rating card (1–5 stars + comment, once) | ✔ customer |
| `/anfragen/:id/chat` | Chat with BROVIAL (polls every 10 s while open) | ✔ customer |
| `/angebote`, `/angebote/:id` | Offers; detail with items, totals, accept (with confirmation) / decline (optional reason) | ✔ customer |
| `/termine`, `/termine/neu?anfrage=:id` | Upcoming and past appointments, cancel ≥ 24 h ahead; request a slot (Mon–Sat from tomorrow, morning / midday / afternoon window) | ✔ customer |
| `/nachrichten` | Requests with unread message counts, each opening its chat | ✔ customer |
| `/rechnungen`, `/rechnungen/:id` | Invoices with status (Stornorechnungen with negative amounts and a link to the cancelled invoice); detail with items, totals, PDF download (5-minute link, opened in the browser / PDF viewer via `url_launcher`) | ✔ customer |
| `/benachrichtigungen` | Notifications; tapping one opens its page; "Alle als gelesen markieren" | ✔ |
| `/admin` | Dashboard: KPI tiles (tap to open the filtered list), requests per status, next appointments, newest requests | ✔ admin |
| `/admin/anfragen?status=…`, `/admin/anfragen/:id` | All requests with status filter; detail with customer, answers, media, offers and the allowed status buttons (with confirmation; cancelling warns about offers and appointments) | ✔ admin |
| `/admin/anfragen/:id/angebot`, `/admin/angebote/:id` | Offer builder: lines prefilled from the request (service name, first quantity answer), quantity / unit / unit price / type / service, discount, validity, notes, live totals; "Als Entwurf speichern" or "Speichern & senden" (with confirmation). Sent offers open read-only | ✔ admin |
| `/admin/kunden`, `/admin/kunden/:id` | Customer search; detail with contact, paid / outstanding totals and requests | ✔ admin |
| `/admin/termine?ansicht=monat\|woche\|liste&datum=YYYY-MM-DD` | Calendar. From tablet width: month, week (time grid; overlapping appointments side by side) and list. Phones always get the agenda list. Colour = employee; filled = confirmed, outlined = requested. Filters for one employee and „Abgesagte anzeigen“ | ✔ admin |
| `/admin/termine/:id` | Appointment: customer, job address, request link. Planning (date, quarter-hour start/end, employee, notes) with „Termin bestätigen“, „Änderungen speichern“, „Als erledigt markieren“ (from the start time) and „Termin absagen“, each confirmed in a dialog. A double-booking error appears as a banner and on the employee field | ✔ admin |
| `/admin/termine/neu?anfrage=:id` | New appointment for a request (from the request page), confirmed or as a proposal | ✔ admin |
| `/admin/mitarbeiter`, `/admin/mitarbeiter/neu`, `/admin/mitarbeiter/:id` | Employees (filter active / inactive / all), create and edit with a colour palette, activate / deactivate, delete (only without appointments and login), upcoming appointments | ✔ admin |
| `/admin/nachrichten?filter=unread` | Inbox: conversations, newest first, with unread badges, „Alle“ / „Ungelesen“ | ✔ admin |
| `/admin/anfragen/:id/chat` | Chat of a request: read (marks the customer's messages read) and reply; „gelesen“ under own messages the other side has read; link back to the request | ✔ admin |
| `/admin/leistungen`, `/admin/leistungen/neu`, `/admin/leistungen/:id` | Catalog editor: services with usage counts, reorder (up/down), create (inactive unless „Sofort im Katalog anzeigen“), edit, activate / deactivate, delete (unused only). Questions (dialog: type, unit, range, required; type locked once answered) and options (add, rename, reorder, activate / deactivate, delete unused). Maler/Streich refused right away with the server's message | ✔ admin |
| `/admin/rechnungen?status=…`, `/admin/rechnungen/:id` | Invoices with filters (incl. Stornorechnungen); detail with lines, totals, references both ways, „Als bezahlt markieren“, „Stornieren“ (reason, warning for paid invoices; opens the new Stornorechnung), PDF | ✔ admin |
| `/admin/rechnungen/neu?anfrage=:id` | New invoice from the request page: from the accepted offer or own lines (shared line editor of the offer builder), invoice / service / due date, notes, live totals, confirmation | ✔ admin |
| `/admin/bewertungen?sterne=1–5` | Average, distribution, filter by stars, all ratings with customer and request | ✔ admin |
| `/referenzen?leistung=:id`, `/referenzen/:id` | References: cards with service filter; detail with gallery (full-screen zoom), description and „Ähnlichen Auftrag anfragen“ | – |
| `/admin/referenzen`, `/admin/referenzen/neu`, `/admin/referenzen/:id` | References: list with drafts, reorder; create; edit details, add several photos at once (type, size and count checked before upload), captions, photo order (first = cover), publish / hide, delete | ✔ admin |

The bell in the app bar shows the unread notification count, refreshed every 60 s while logged in. Detail pages are sibling routes of their lists, not nested, so going back always loads fresh data (e.g. an accepted offer no longer shows as "Offen").

Admins and employees opening a customer-only page are sent to the start page, matching the API's `403`.

A protected page opened while logged out goes to `/login?from=…` and returns there after login. `from` only accepts in-app paths, so it can't redirect to another site. Every screen without a backend shows the **Noch nicht angebunden** badge and has a `// TODO(backend): …` comment naming the missing endpoint.

Cards that contain form fields or buttons set `semanticContainer: false`, so screen readers announce each field and button separately instead of one merged label for the whole card.

### Checks

```powershell
flutter analyze
flutter test                                   # 220 tests, offline (fake backend)
flutter test test/live_api_test.dart --dart-define=LIVE_API_URL=http://localhost:8080/OmarApp/Backend/api
# also send a real request (creates an apitest+… user; the backend test script deletes it):
flutter test test/live_api_test.dart --dart-define=LIVE_API_URL=http://localhost:8080/OmarApp/Backend/api --dart-define=LIVE_API_WRITE=true
```

The offline tests start the real app against an in-memory fake of the API on phone (390 px), tablet (820 px) and desktop (1440 px) sizes. They cover:
- layout overflow at all three sizes
- all 16 services shown, with no painting services
- German Material texts
- the error/retry and offline states
- the service detail page
- the login redirect and return
- client and server validation messages, including 409 and 429
- session restore and logout
- the admin role guard
- the "Noch nicht angebunden" badges
- the API client: JWT header, error parsing, timeout, network errors
- models, the open-redirect guard and theme contrast
- **form engine** (`test/request_form_test.dart`):
  - all 7 field types rendered on phone and desktop without layout errors
  - selecting, clearing and entering values for each type, including the German date picker
  - validation messages
  - the full 3-step flow on phone and desktop, including the exact JSON sent
  - server `422` errors mapped back to their field
  - deselected services left out
  - file type, size and count limits (HEIC, WebM, 101 MB video rejected)
  - thumbnails for picked photos
  - uploads after sending, failed upload with server message and retry
  - "Meine Anfragen" list and detail, including authenticated photo previews and the full-size view
  - admins kept out of the form
- API client multipart upload: JWT, file name, progress, server error message, and authenticated byte download
- **step 7** (`test/step7_test.dart`):
  - offers: list, detail on phone and desktop (all amounts in German format), accept with confirmation, cancel, decline with reason, no actions on expired offers, 404
  - appointments: upcoming, too-late and past, cancel, booking from the request page with validation, window and exact JSON, server field errors, no booking before acceptance
  - chat: send, polling with `after_id` on phone and desktop, rate limit, empty input, overview with unread badge
  - notifications: bell count, open linked page, mark all read, admin view
  - invoices: status pills, detail on phone and desktop, PDF link opened through `ExternalLinks`, paid date
  - admins kept out of all customer pages

The live test checks the same API client against the running PHP backend. With `LIVE_API_WRITE=true` it also:
- sends a form draft with every field type to the real validator
- uploads a real PNG and MP4; the PNG comes back re-encoded without metadata
- confirms that the real server refuses a PHP script renamed to `.jpg` with `415`
- runs the whole step-7 flow:
  1. the admin builds and sends an offer; the customer accepts it
  2. the customer requests an appointment, and both sides chat
  3. the admin invoices the offer; the customer reads the invoice and fetches the PDF through the short-lived link without the Authorization header
  4. the customer's notifications show the offer, the message and the invoice

---

## Deployment (production)

### Requirements

- **PHP:** 8.0 or newer, with `pdo_mysql`, `mbstring`, `fileinfo`, `gd` (needed to remove photo metadata; without it photo uploads answer `503`), `curl` (tests only) and `openssl`.
- **Database:** MySQL 8.0.19 or newer, or MariaDB 10.4 or newer (e.g. InfinityFree). CHECK constraints must be enforced; a violated one (MySQL `3819`, MariaDB `4025`) is answered with `422`.
- **Web server:** Apache with `mod_rewrite` (the `.htaccess` files), or any server that sends every request below `/api/` to `Backend/public/index.php` and passes the `Authorization` header through.
- **HTTPS** for both the API and the web app.

### 1. Database (works on shared hosts)

`DDL.sql` and `DML.sql` contain **no `CREATE DATABASE` and no `USE`**. They are imported into whichever database is selected, so you can use the one your hosting panel created.

- **phpMyAdmin:**
  1. Create the database in the hosting panel, collation `utf8mb4_unicode_ci`.
  2. Select it in phpMyAdmin, then **Importieren** `Backend/DDL/DDL.sql`.
  3. Then import `Backend/DML/DML.sql`, with character set utf-8.
- **Command line:**
  ```bash
  mysql -h HOST -u USER -p --default-character-set=utf8mb4 DATABASE < Backend/DDL/DDL.sql
  mysql -h HOST -u USER -p --default-character-set=utf8mb4 DATABASE < Backend/DML/DML.sql
  ```
- **Upgrading an existing BROVIAL database** instead of a fresh install: run the migrations it doesn't have yet, in order. A fresh `DDL.sql` already contains all of them.
  ```bash
  mysql -u USER -p DATABASE < Backend/DDL/migrations/001_invoice_details.sql
  mysql -u USER -p DATABASE < Backend/DDL/migrations/002_catalog_no_painting.sql
  mysql -u USER -p DATABASE < Backend/DDL/migrations/003_storno_invoices.sql
  mysql -u USER -p DATABASE < Backend/DDL/migrations/004_portfolio.sql
  mysql -u USER -p DATABASE < Backend/DDL/migrations/005_fliesen_questions.sql   # catalog data: Fliesensockel yes/no, Fliesenformat „Sonstiges“
  mysql -u USER -p DATABASE < Backend/DDL/migrations/007_disable_garden_service.sql # hides garden work and retains historical orders
  mysql -u USER -p DATABASE < Backend/DDL/migrations/008_standalone_inspections.sql # address for standalone inspection bookings
  mysql -u USER -p DATABASE < Backend/DDL/migrations/009_guest_inspection_contact.sql # contact details for guest inspections
  ```

**Demo accounts.** `DML.sql` also creates three demo logins with **published passwords** (see [Demo logins](#demo-logins)). Right after the import, delete the demo customer and employee login, and give the admin your own email and a new password:

```bash
php -r "echo password_hash('YOUR-NEW-PASSWORD', PASSWORD_DEFAULT), PHP_EOL;"   # prints $2y$...
```
```sql
UPDATE users SET email = 'you@example.de', password_hash = '$2y$...' WHERE email = 'admin@brovial.de';
DELETE FROM users WHERE email IN ('kunde@brovial.de', 'mitarbeiter@brovial.de');
-- Employee rows stay as calendar resources; edit or deactivate them under /admin/mitarbeiter.
```

### 2. Configuration

1. Copy [`Backend/config/config.production.example.php`](Backend/config/config.production.example.php) to `Backend/config/config.php` **on the server**. Don't upload the development `config.php`.
2. Replace every `CHANGE_ME…` value:
   - database host, name, user and password
   - JWT secret: `php -r "echo bin2hex(random_bytes(32));"`
   - upload path: absolute, **outside the web root**, writable by PHP. Invoice PDFs go into its sibling folder `invoices/`.
   - CORS origin: the HTTPS address of the web app, as a regex
   - company details for the invoices
3. Each value can come from an environment variable instead (`DB_PASS`, `JWT_SECRET`, `CORS_ORIGIN`, `COMPANY_IBAN`, …), e.g. `SetEnv JWT_SECRET …` in the vhost or the hosting panel. Then no secret has to be written into the file.

**Start check.** With `APP_ENV=production` (the template's default) the API **refuses every request with `503`** and logs the reason to the PHP error log, as long as any of these is true:
- the JWT key is the development key from the repository, or shorter than 32 bytes
- any `CHANGE_ME` placeholder is left
- `app.debug` is on

The client only gets *„Der Server ist nicht vollständig konfiguriert. Bitte die Produktionskonfiguration prüfen.“*

### 3. Build the web app

```powershell
cd Frontend
flutter build web --release --dart-define=API_BASE_URL=https://api.example.de/api
```

The result is `Frontend/build/web/`. Android/iOS builds take the same `--dart-define`.

**After adding or removing a plugin, build with `flutter clean` first.** Flutter caches the web plugin registration per build configuration and may keep an old one. The app then compiles fine, but the missing plugins fail only in the browser, e.g. `MissingPluginException(No implementation found for method pickMultiImage …)` and „Fotos hinzufügen“ does nothing. Quick check after a build: `build/web/main.dart.js` must contain `flt-image-picker` (photo picker) and `url_launcher` (PDF links).

```powershell
flutter clean; flutter pub get; flutter build web --release
Select-String -Path build\web\main.dart.js -Pattern flt-image-picker -SimpleMatch -Quiet   # True
```

**Changing addresses after hosting (no new build).** The web app reads `config.json` from the folder of its `index.html` at every start:

```json
{ "apiBaseUrl": "https://api.new-host.de/api" }
```

- **Where:** edit `config.json` on the server, next to `index.html`.
- **When it applies:** on the next page load; the app adds a timestamp to the request, so no cache gets in the way.
- **Empty value:** the shipped file has `""`, which keeps the address from `--dart-define`. So one build works on any host.
- **Invalid values:** a missing or unreadable file, broken JSON, or anything that isn't an absolute `http(s)` URL without query or fragment also falls back to the build value. The browser console then says why.
- **Android/iOS** have no file next to the app; they always use the build-time `--dart-define`.

The server side is configured in files too, so moving hosts needs no code change:

| Moving … | Change |
|---|---|
| the **API** to another address | `apiBaseUrl` in the web app's `config.json` |
| the **web app** to another address | `cors.allowed_origins` (or `CORS_ORIGIN`) in `Backend/config/config.php`, so the browser may call the API |
| the **database** | `db.*` (or `DB_HOST`, `DB_NAME`, …) in `config.php` |
| the **storage folder** | `uploads.path` (or `UPLOAD_PATH`); move `uploads/` and `invoices/` along |

The API itself builds no absolute URLs. PDF links, media and notification links are relative to `apiBaseUrl`.

### 4. What to upload

| Upload | Notes |
|---|---|
| `Backend/public/` (`index.php`, `.htaccess`) | The only folder that must be reachable from the web |
| `Backend/src/` | API code |
| `Backend/response.php` | Shared response / CORS / start check |
| `Backend/config/config.php` | **The filled-in copy of the production template**, not the development file |
| `Backend/.htaccess` | Only for layout B below (blocks `config/`, `src/`, … and routes `/api`) |
| `Frontend/build/web/` (its contents, incl. `config.json`) | To the web root of the app domain; set `apiBaseUrl` in `config.json` |
| empty storage folder, e.g. `brovial_storage/uploads/` | Outside the web root; PHP creates `invoices/` next to it |

| Leave out | Why |
|---|---|
| `Backend/tests/` | Test script with test-only DB access, not part of the app |
| `Backend/DDL/`, `Backend/DML/` | Imported once (phpMyAdmin / CLI); `DML.sql` contains password hashes |
| `Backend/config/config.php` (development) and `config.production.example.php` | Development key and placeholders |
| `Backend/conectionDB.php` | Legacy helper; only needed by old scripts that `require` it |
| `README.md`, `Claude/` (build prompt), every `*.md`, `*.txt`, `*.bak`, `*.bak-brovial`, `*.log` | Documentation, notes and backups |
| `Frontend/` except `build/web/` (`lib/`, `test/`, `android/`, `ios/`, `web/`, `pubspec.*`, `.dart_tool/`, `build/` intermediates) | Source code and build cache |
| `.htaccess` in the project root | Only for this local XAMPP layout |
| local `brovial_storage/` contents | Local test uploads and invoice PDFs |

**Layout A (recommended).** The API domain's document root points to `Backend/public/`. `src/`, `config/` and `response.php` then sit one level above it, outside the web root. `Backend/public/.htaccess` sends `/api/...` to `index.php`.

**Layout B (shared host without a configurable document root).** Upload the folder as `…/htdocs/Backend/` with `Backend/.htaccess`. The API is then `https://example.de/Backend/api`, and `config/`, `src/`, `DDL/`, `DML/`, `tests/` and `uploads/` answer `403`.

### 5. After the upload

- **Start check:** open `https://api.example.de/api/services`. It should return 16 services. A `503` means the start check: look in the PHP error log.
- **CORS:** log in from the web app. A CORS error in the browser console means `cors.allowed_origins` doesn't match the app's address exactly.
- **Upload limits:** `upload_max_filesize ≥ 100M` and `post_max_size ≥ 110M`, from the `.htaccess` (mod_php) or the host's PHP settings.
- **Backups:** the database and the storage folder (uploads and invoice PDFs). Invoices must be kept for 10 years (§ 147 AO).
