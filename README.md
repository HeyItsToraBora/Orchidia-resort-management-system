# Orchidia

A resort management system for a tourist village. It covers gate access with QR passes, residents and their units, yearly fee payments and maintenance records. The interface is Arabic first, with English as an option.

The project has three parts:

- **API**: Go with PostgreSQL
- **Admin portal**: React (Vite), for the village office
- **Mobile app**: React Native (Expo), for residents and gate guards

## Features

- **Units and residents:** units, owners, family members and registered cars, with search by unit number, name, email or plate.
- **QR gate passes:** each pass is signed by the server and expires after 60 seconds. The app fetches a new one automatically, so screenshots stop working.
- **Guest invitations:** a resident creates an invitation for set dates and shares a link. The guest shows the QR on that page.
- **Guard scanner:** guards scan with the phone camera at an entry or exit gate and see a full-screen allowed or refused result with the reason. Manual entry is there for people without a code, and every scan is logged.
- **Live gate log:** the portal shows every scan as it happens and who is inside right now.
- **Tenants:** passes that only work between the rental dates.
- **Fees:** yearly invoices, automatic late fines, online payment through Paymob, manual cash and bank transfer entry, and printable receipts.
- **Maintenance:** jobs with costs and attached documents (PDF or images).
- **Reports:** income and expenses by month and category, with CSV exports that open in Excel.
- **Sign-in:** staff use a username and password. Residents get a 6-digit code by email. Access uses JWTs that rotate with refresh tokens, and permissions are checked per role.
- **Settings:** the fee amount, deadline, fine percentage and invitation rules are all editable in the portal.

## Project structure

Each part is its own repository, included here as a folder:

```
Backend/        Go API: cmd/orchidia, internal/{api,auth,db,mail,paymob,...}
DB/             SQL migrations (golang-migrate)
Web front/      React admin portal
Mobile front/   Expo app
```

Each folder has its own README with setup steps, commands and, for the backend, the full API reference.

## Running locally

### Option 1: tools installed on the machine

You need Go 1.26+, Node.js 22+ and PostgreSQL 16.

Double-click `start-local.bat` on Windows. On the first run it asks for the `postgres` password once, to create an `orchidia` database. It then runs the migrations, loads demo data, and opens three windows: the API, the portal and the mobile preview. Close those windows to stop.

### Option 2: Docker

```bash
docker compose up -d --build
```

On Windows you can use `start.bat` and `stop.bat` instead.

### Addresses

| Service | URL |
| --- | --- |
| Admin portal | http://localhost:5173 |
| Mobile app (browser preview) | http://localhost:8081 |
| API | http://localhost:8080/api/v1/health |

To run the mobile app on a phone, see `Mobile front/README.md`. It uses Expo Go. The camera scanner only works on a real device.

## Demo accounts

The demo data includes:

| Role | Login |
| --- | --- |
| Admin (portal) | `admin` / `orchidia-demo-123` |
| Accountant (portal) | `accountant` / `accountant-demo-123` |
| Guard, entry gate (app) | `gate1` / `gate1-demo-123` |
| Guard, exit gate (app) | `gate2` / `gate2-demo-123` |
| Residents (app) | `khaled@example.com`, `omar@example.com`, `mona@example.com` |
| Tenant (app) | `sameh@example.com` |

Locally, sign-in emails are printed to the API log instead of being sent. Run `show-codes.bat` to see the codes.

## Configuration

The backend reads environment variables; `Backend/.env.example` lists them all. The main ones:

- `DATABASE_URL`, `JWT_SECRET`
- `MAIL_PROVIDER=smtp` with the `SMTP_*` settings, to send real emails
- `PAYMOB_*` keys for online payments. Without them, development mode uses a built-in test checkout page.

## Tests

The backend has integration tests that run against a real PostgreSQL database:

```bash
cd Backend
TEST_DATABASE_URL=postgres://orchidia:orchidia@localhost:5432/orchidia_test?sslmode=disable go test -p 1 ./...
```

Point it at a throwaway database, because the tests reset the schema.

## Tech stack

Go, chi, pgx, golang-migrate, PostgreSQL, React 19, Vite, React Router, React Native, Expo, React Navigation, expo-camera.
