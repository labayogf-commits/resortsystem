# Resort System

Responsive Flutter admin app with a PHP REST API and MySQL database. It manages rooms and guest reservations.

The app opens to the resort homepage. Guests can browse rooms and submit reservation requests; sign-in and account creation are available from the homepage. Admin sign-in opens the management dashboard. New reservation requests remain pending until an admin approves them.

## Features

- Dashboard for active rooms, pending bookings, arrivals, and occupied rooms
- Create and edit rooms; mark rooms available or under maintenance
- Create reservations with guest details, room, date range, and guest count
- Track pending, confirmed, checked-in, checked-out, and cancelled reservations
- Reject overlapping bookings, inactive rooms, and guest counts above room capacity
- Let guests select GCash, cash, or PayMaya; reservations stay pending until admin approval
- Review reservation invoices, payment methods, references, and paid/unpaid status in Billing
- Let signed-in guests submit service requests and let admins track and update their status
- Store records centrally in MySQL through a PHP JSON API

## XAMPP setup

1. Start Apache and MySQL in the XAMPP Control Panel. On Linux, run `sudo /opt/lampp/lampp start`.
2. Import `api/database/schema.sql` using phpMyAdmin. It creates the `resort_system` database, guest/admin account and session tables, reservations with billing fields, service request tracking, guest sign-in activity log, and sample rooms. For an existing installation, run these migrations once in order: `20261022_reservation_payment.sql`, `20261022_billing.sql`, then `20261022_service_requests.sql`.
3. The API defaults to XAMPP's local `root` account with a blank password. Set `RESORT_DB_HOST`, `RESORT_DB_NAME`, `RESORT_DB_USER`, and `RESORT_DB_PASSWORD` in the PHP environment if your MySQL settings differ.
4. Check the API in a browser at `http://localhost/resort%20system/api/v1/rooms.php`. It should return JSON.

## Docker setup (PHP API and MySQL)

Docker Compose starts the PHP API on port 8080 and initializes MySQL from `api/database/schema.sql` on the first run. Set `RESORT_DB_PASSWORD` and `MYSQL_ROOT_PASSWORD` to strong values in a local `.env` file before starting it, then run `docker compose up --build -d`. Check `http://localhost:8080/api/v1/rooms.php`. The Flutter app can use `http://YOUR-SERVER:8080/api/v1` as `API_BASE_URL`.

The database is stored in the `resort_db_data` volume. Schema changes to an existing volume must be applied as migrations; the initialization SQL only runs when the volume is empty. This Compose setup does not configure HTTPS or secure the API for public exposure; put it behind a properly configured HTTPS reverse proxy before using it over the public internet.

## Run Flutter

With Flutter installed and XAMPP running, run these commands from the project folder:

```sh
flutter pub get
flutter run -d chrome
```

The web build uses `http://localhost/resort%20system/api/v1` by default. Android emulator builds use `http://10.0.2.2/resort%20system/api/v1`. A physical phone cannot use either address to reach the computer: use the computer's LAN IPv4 address instead. Connect the phone and computer to the same Wi-Fi, start XAMPP, allow Apache through the computer firewall, and first verify `http://YOUR-PC-IP/resort%20system/api/v1/rooms.php` in the phone browser. Then launch Flutter with that same address:

```sh
flutter run -d <device-id> --dart-define=API_BASE_URL=http://YOUR-PC-IP/resort%20system/api/v1
```

This workspace also includes a VS Code launch profile named **Resort System on phone (LAN API)**, currently set to `192.168.254.141`. Select it in Run and Debug to launch the phone app with the API address. Update the address in `.vscode/launch.json` if the computer's LAN IP changes.

For Flutter web viewed on a phone, build/run with the same `API_BASE_URL` and bind the web server to `0.0.0.0` so the phone can load it through the computer's IP. The Android manifest allows cleartext HTTP for local development only; use HTTPS and proper access control before exposing the API beyond a trusted development network.

## Source layout

- `lib/main.dart`, `lib/app.dart` — app startup and navigation
- `lib/models/` — room and reservation data models
- `lib/services/resort_api.dart` — Flutter HTTP client and API base URL
- `lib/state/resort_controller.dart` — UI state and client-side checks
- `lib/pages/` — dashboard, rooms, and reservation management
- `api/v1/` — PHP JSON endpoints and MySQL connection helpers
- `api/database/schema.sql` — database schema and starter rooms
- `assets/images/rooms/` — local room carousel photography

Room carousel photos are by [Rakib Khan](https://unsplash.com/photos/hotel-bedroom-with-white-bed-PcYxLAvq0Hk), [Sidath Vimukthi](https://unsplash.com/photos/a-bedroom-with-a-view-of-the-mountains-outside-the-window-qSB35JVPe0s), [Marie Dehayes](https://unsplash.com/photos/hotel-bedroom-with-stone-wall-JQPdhYRLR24), [Ludovico di Giorgi](https://unsplash.com/photos/continental-hotel-with-palm-trees-against-blue-sky-bUy0TFyH8CA), [Michael Lock](https://unsplash.com/photos/a-bedroom-with-a-view-of-the-ocean-AMDFVRlTlAU), and [Antonio Araujo](https://unsplash.com/photos/luxurious-hotel-room-with-a-large-bed-and-balcony-view-uZoA9WaygLQ), via the Unsplash License.

## Guest accounts

Guest registration and login use `api/v1/guest_auth.php`. Passwords are stored using PHP's `password_hash`; login creates a random token whose SHA-256 hash is stored in `guest_sessions`. Successful guest registrations and logins are recorded in `auth_activity` with email, timestamp, IP address, and browser/app user agent.

## Admin accounts and analytics

The first admin account can be registered without a key from localhost only. After an admin exists, public admin registration is disabled; sign in with that account to view analytics. Admin sign-in creates an 8-hour session. The analytics endpoint requires that admin bearer token and shows guest totals, registrations and sign-ins over 30 days, a 7-day activity chart, and recent events. Refresh `api/database/schema.sql` in phpMyAdmin after updating the project so the admin and activity tables are created.

This API is intended for local development. Do not expose it to the public internet as-is.
