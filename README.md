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

## Render deployment

The Render Docker service serves the PHP API. Configure these variables in the Render service environment using the values from your managed MySQL provider: `RESORT_DB_HOST`, `RESORT_DB_PORT`, `RESORT_DB_NAME`, `RESORT_DB_USER`, and `RESORT_DB_PASSWORD`. For a TLS-required MySQL service, set `RESORT_DB_SSL=true`; preferably provide its CA file in the container and set `RESORT_DB_SSL_CA` to that file path so the server certificate is verified. Never commit database credentials. Apply `api/database/schema.sql` to a new database, or apply the required SQL migrations to an existing database. The schema and migration files use the database selected by your SQL connection; in phpMyAdmin, select the same database configured as `RESORT_DB_NAME` before importing them. This matters for hosted databases whose database is named `defaultdb` rather than `resort_system`.

Create a Render Web Service from this repository using the Docker runtime. The included Dockerfile listens on port 10000. Once deployed, verify `https://resortsystem.onrender.com/api/v1/rooms.php` returns JSON. Set Flutter's `API_BASE_URL` compile-time define to `https://resortsystem.onrender.com/api/v1` when building the app. The `.env` file is local-only; Render does not read it, so configure variables in the Render dashboard.

For local Docker development, Compose starts the API at `http://localhost:8080/api/v1` and a MySQL container initialized from `api/database/schema.sql` on first run. Its database is stored in the `resort_db_data` volume.

## Run Flutter

With Flutter installed, run these commands from the project folder:

```sh
flutter pub get
flutter run -d chrome
```

To point a build to the Render API, pass its URL at compile time:

```sh
flutter run -d <device-id> --dart-define=API_BASE_URL=https://resortsystem.onrender.com/api/v1
```

The API base URL defaults to the Render endpoint. An explicit `--dart-define=API_BASE_URL=...` overrides it. A Flutter web build can be deployed as a separate static site if the Render Docker service only hosts the PHP API.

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
