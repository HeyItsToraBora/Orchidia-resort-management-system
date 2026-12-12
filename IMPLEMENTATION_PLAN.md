# Orchidia village app: implementation plan

This is the build plan for the development plan doc. It covers repo layout, conventions, the API, and a ticket list for every phase. Tick items off as they land.

## Repos

| Folder | Repo | Contents |
| --- | --- | --- |
| `DB/` | Global-DataBase-Service-for-Orchidia | PostgreSQL migrations (`migrations/NNNNNN_name.up.sql` / `.down.sql`) and seed scripts |
| `Backend/` | Global-Backend-Service-for-Orchidia | Go API (`/api/v1`), migration runner, admin CLI |
| `Web front/` | Global-Web-Frontend-Service-for-Orchidia | React + Vite admin portal (JavaScript) and the public guest-pass page |
| `Mobile front/` | Global-Mobile-Frontend-Service-for-Orchidia | Expo (React Native) app (JavaScript) for residents, plus a guard mode |

The root repo holds this plan and `docker-compose.yml`, which runs Postgres and the API for local development.

## Local preview

Two launchers in the root folder start the database, the API, the admin portal (http://localhost:5173) and a browser preview of the mobile app (http://localhost:8081), and load demo data:

- `start-local.bat` uses the Go, Node.js and PostgreSQL installed on the PC. On the first run it asks once for the `postgres` password to create the `orchidia` database. Close its three windows to stop.
- `start.bat` runs everything in Docker; Docker Desktop is the only requirement. `stop.bat` stops it.

- Demo logins: `admin` / `orchidia-demo-123` (all others are printed by `start.bat`).
- Residents to try in the app: `khaled@example.com`, `mohamed@example.com`, `laila@example.com`.
- `show-codes.bat` prints email sign-in codes, and `stop.bat` stops everything.

## Conventions

- **Languages:** Go for the backend, PostgreSQL for data, React (plain JavaScript, `.jsx`/`.js`, no TypeScript) for both front ends.
- **Money** is stored as integer piasters (`BIGINT`). EGP 15,000 is `1500000`.
- **Times** are `TIMESTAMPTZ` in UTC. The UI shows Africa/Cairo time.
- **IDs** are UUIDs (`gen_random_uuid()`).
- **Business rules** (fees, deadlines, fine %, invitation price and limits) live in the `settings` table. The code reads them and never hard-codes them.
- **Errors** use the JSON shape `{"error": {"code": "snake_case", "message": "..."}}`.
- **Language:** Arabic first and RTL, with English as an option. Message strings live in the front ends; the API returns codes.
- **Git:** one branch per ticket (`feat/qr-scan`), merged to `main` after review.

## Authentication and roles

| Role | Signs in with | Uses |
| --- | --- | --- |
| `super_admin` | Username + password (created by us through the CLI) | Web portal: everything, including staff accounts and settings |
| `admin` | Username + password | Web portal: registry, passes, payments, maintenance |
| `accountant` | Username + password | Web portal: payments, registers, budget (read-mostly) |
| `guard` | Username + password, one account per gate | Mobile app, guard mode only |
| `owner`, `family`, `tenant` | Email + one-time code | Mobile app, resident mode |

- The access token is a JWT (HS256) that lasts 15 minutes.
- The refresh token is random and lasts 30 days. It's stored hashed and rotated on every refresh, and logout revokes it.
- Sign-in codes are 6 digits, emailed, valid for 5 minutes, with at most 5 attempts. They're stored hashed and rate-limited per address. Email goes through any SMTP server; development builds log the code to the console.
- Passwords are hashed with bcrypt at cost 12.

## API outline (`/api/v1`)

| Phase | Endpoints |
| --- | --- |
| 1 | `GET /health` · `POST /auth/staff/login` · `POST /auth/otp/request` · `POST /auth/otp/verify` · `POST /auth/refresh` · `POST /auth/logout` · `GET /me` · `GET/PUT /settings` · `GET/POST/PATCH /staff` |
| 2 | `/units` · `/units/{id}/members` · `/units/{id}/vehicles` · `/vehicles` · `/residents` · `GET /me/units` |
| 3 | `/passes` · `GET /me/pass` · `POST /scans` · `GET /scans` · `/tenancies` · `/invitations` · `GET /public/guest-pass/{token}` · `GET /gates` |
| 4 | `/invoices` · `POST /invoices/{id}/pay` · `POST /webhooks/paymob` · `/payments` · `GET /payments/{id}/receipt.pdf` |
| 5 | `/ledger` · `GET /reports/registers` · `GET /reports/budget` · `/maintenance` · `POST /uploads` |

## Phase tickets

### Phase 1: Foundation (weeks 1 to 2)

- [x] DB: migration 000001: extensions, `users`, `staff_credentials`, `otp_codes` (by email), `refresh_tokens`, `settings` with default values, `audit_log`
- [x] Backend: config from env, pgx pool, golang-migrate runner (`orchidia migrate up`)
- [x] Backend: chi router, request ID, logging, panic recovery, CORS, JSON helpers, error shape
- [x] Backend: staff login, OTP request and verify, refresh, logout, `/me`
- [x] Backend: role middleware, `/settings` (read for everyone signed in, write for `super_admin`), `/staff` management
- [x] Backend: CLI `orchidia create-admin`, Dockerfile, integration tests against a real Postgres
- [x] Root: `docker-compose.yml` with Postgres 16 and the API
- [x] Web: Vite + React, router, Arabic RTL layout, i18n, staff login, token refresh, dashboard shell, settings page
- [x] Mobile: Expo, navigation, email code login (email, then code), secure token storage, API client, home placeholder
- [x] Resident sign-in switched from SMS to email codes
- **Done when:** an admin signs in on the web and a resident signs in on the phone against the staging API.

### Phase 2: Registry (weeks 3 to 4)

- [x] DB 000002: `units`, `unit_memberships`, `vehicles`
- [x] Backend: CRUD with filtering and pagination; adding a member to a unit creates (or links) the owner/family user by email
- [x] Web: data-entry forms for units, owners, family and cars, plus search and a unit detail page
- [x] Mobile: "My unit" page showing family and cars (add-requests with admin approval come later)
- **Done when:** the administration can enter the whole village by hand.

### Phase 3: QR access (weeks 5 to 7)

- [x] DB 000003: `gates` (Gate 1 entry, Gate 2 exit), `scans`, `tenancies`, `invitations` (resident passes are signed tokens, so they need no table)
- [x] Backend: resident and tenant passes are server-signed tokens that expire after 60 s; the app fetches a fresh one every 45 s. Guest passes carry a random 256-bit token stored hashed.
- [x] Backend: QR payloads `ORK1.R.<user>.<expiry>.<HMAC-SHA256>` (residents, tenants) and `ORK1.G.<token>` (guests)
- [x] Backend: `POST /scans` validates the signature, time window, revocation, holder status and the settings rules (for example, unpaid owners). It returns allow or deny with a reason and logs every scan with its gate direction.
- [x] Backend: tenancies (dates, unit) and invitations (host, guest, dates, price from settings), plus revocation
- [x] Mobile: "My pass" QR on the home screen with auto-refresh; invitation create and share (any app: WhatsApp, SMS...)
- [ ] Mobile: raise screen brightness while the pass is shown; resident photo on the pass
- [x] Mobile: guard mode with gate choice, camera scanner, full-screen green or red result with the reason, and manual lookup with a required note
- [ ] Guest invitations: collect the invitation price (setting exists, payment not wired yet)
- [x] Web: live scan log (polling every 5 s), who is inside now, tenants, invitations, revoke buttons, and the public guest-pass page
- **Done when:** a pilot week runs with real guards at both gates (needs the app on the guards' phones).

### Phase 4: Payments (weeks 8 to 9)

- [x] DB 000003 (same migration): `invoices`, `payments`, receipt number sequence
- [x] Backend: yearly invoice generation from settings, a penalty job after the deadline, and Paymob intention API + webhook (HMAC verified, idempotent)
- [x] Backend: receipts (printable page in the portal), manual entry for cash and bank transfers, optional fine waiver; a development-only test checkout until Paymob keys are set
- [x] Mobile: "My dues" screen, Paymob checkout in a web view, receipts
- [x] Web: invoices, payments, unpaid list, manual entry
- **Done when:** a payment runs end to end in the Paymob sandbox, then live.

### Phase 5: Accounting and maintenance (week 10)

- [x] DB 000003 (same migration): `maintenance_jobs`, `attachments`; reports are computed from payments and jobs, so no separate ledger table
- [x] Backend: yearly budget report (income vs expenses by month and category), payments and maintenance registers as Excel-ready CSV, document uploads (PDF/JPEG/PNG/WebP, 10 MB) stored on disk
- [x] Web: maintenance log with uploads, reports page with chart and register downloads
- **Done when:** the accountant approves the register format.

### Phase 6: Hardening and launch (week 11)

- [ ] Security pass: rate limits, input limits, dependency audit, and an authorization test for every endpoint
- [ ] Load test `POST /scans` (target under 200 ms at p95)
- [ ] Production VPS: Docker Compose, Caddy (HTTPS), nightly `pg_dump` to off-site storage, uptime monitor
- [ ] EAS builds to the Play Store and App Store; guard training sheet; owner guide
