# Orchidia resort management system

A management system for Orchidia, a tourist village on Egypt's North Coast. It handles who gets through the gates, the yearly maintenance fees, and the village's maintenance work, with Arabic as the main language.

It has three parts:

- **Admin portal** (web): for the village office. Units, owners, cars, gate activity, tenants, fees, maintenance and reports.
- **Mobile app** (Android and iOS): residents show a QR pass at the gate, invite guests and pay their fees. Gate guards use the same app to scan passes.
- **API** (Go and PostgreSQL): the server both apps talk to.

## Repositories

This repo holds the shared files. Each part lives in its own repo inside it:

| Folder | Repo | What's in it |
| --- | --- | --- |
| `Backend/` | Global-Backend-Service-for-Orchidia | Go API |
| `DB/` | Global-DataBase-Service-for-Orchidia | PostgreSQL migrations |
| `Web front/` | Global-Web-Frontend-Service-for-Orchidia | React admin portal (plain JavaScript) |
| `Mobile front/` | Global-Mobile-Frontend-Service-for-Orchidia | Expo (React Native) app (plain JavaScript) |

Each folder has its own README with setup details, commands and the API reference.

## Run it on your PC

There are two ways. Both start the database, the API, the admin portal and a browser preview of the mobile app, and load demo data.

**With the tools installed on your PC** (Go, Node.js and PostgreSQL):

1. Double-click `start-local.bat`.
2. The first time, type the password of your `postgres` user when asked. It's used once to create the `orchidia` database and isn't saved.
3. Three windows open (API, admin portal, mobile preview), then your browser.
4. To stop, close the three Orchidia windows.

**With Docker Desktop** (nothing else needed):

1. Double-click `start.bat`. The first run takes a few minutes.
2. To stop, double-click `stop.bat`.

Then open:

- Admin portal: http://localhost:5173
- Mobile app preview: http://localhost:8081
- API health check: http://localhost:8080/api/v1/health

## Demo logins

| Who | Where | Sign in with |
| --- | --- | --- |
| System admin | Admin portal | `admin` / `orchidia-demo-123` |
| Office admin | Admin portal | `office` / `office-demo-123` |
| Accountant | Admin portal | `accountant` / `accountant-demo-123` |
| Gate 1 guard (entry) | Mobile app, "دخول أمن البوابة" | `gate1` / `gate1-demo-123` |
| Gate 2 guard (exit) | Mobile app, "دخول أمن البوابة" | `gate2` / `gate2-demo-123` |
| Residents | Mobile app | `khaled@example.com`, `omar@example.com`, `mona@example.com` |
| Tenant | Mobile app | `sameh@example.com` |

Residents sign in with a 6-digit code sent by email. Locally no email is sent: double-click `show-codes.bat` to see the codes.

These logins are for local previews only. The demo data is never loaded in production.

## What it does

**Gate access**

- Residents and tenants show a QR pass from the app. It renews every minute, so a screenshot stops working quickly.
- Residents invite guests and share a link. The guest shows the QR on that page.
- Guards scan at Gate 1 (entry) or Gate 2 (exit) and see a full green or red screen with the reason.
- If someone can't show a code, the guard looks them up by name, phone or plate and logs them through with a reason.
- The office sees a live gate log and who is inside right now.

**Fees**

- The office issues each year's invoices with one button. Late fines are added from the settings.
- Owners pay in the app through Paymob. The office records cash and bank transfers.
- Every payment gets a numbered receipt that can be printed.
- An optional setting stops owners with overdue fees at the gate.

**Maintenance and reports**

- The office logs maintenance jobs with costs and scanned documents.
- Reports show the year's income and spending by month and category.
- The payments and maintenance registers download as files that open in Excel.

**Settings**

The fee amount, payment deadline, late fine, invitation rules and the gate rule for unpaid owners are all set in the portal's Settings page, not in the code.

## Before going live

- **Email:** set up an SMTP account so sign-in codes are actually sent (see `Backend/.env.example`).
- **Paymob:** add the Paymob keys. Until then, a test checkout page stands in during development and no real money moves.
- **Server:** we host the API and the portal on our own server and domain. The village only uses the apps with the accounts we give them.
- **Mobile app:** build it with Expo (EAS) and publish to the Play Store and App Store. The guard scanner needs a real phone camera.

The full build plan, including what's still open, is in [IMPLEMENTATION_PLAN.md](IMPLEMENTATION_PLAN.md).

## Tests

The backend has integration tests that run against a real PostgreSQL database:

```bash
cd Backend
TEST_DATABASE_URL=postgres://orchidia:orchidia@localhost:5432/orchidia_test?sslmode=disable go test -p 1 ./...
```

Use a database you don't need: the tests wipe it.
