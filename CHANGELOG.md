# Changelog

All notable changes to WooGym are documented here.

## [3.0.0] - 2026-12-18

Upgrades WooGym to [Nylo 7](https://nylo.dev/docs/7.x). This release contains
breaking changes for anyone updating an existing copy of the template.

### Security

- **PayPal now goes through WooSignal; the PayPal secret is no longer in the
  app.** The app used to call PayPal itself with `PAYPAL_SECRET_KEY` from
  `.env`, and anything in `.env` is compiled into the app, where anyone can
  extract it. WooSignal now creates and executes PayPal payments with the
  credentials saved for your store. `PAYPAL_CLIENT_ID`, `PAYPAL_SECRET_KEY`
  and `PAYPAL_LIVE_MODE` are removed from `.env`: add your PayPal client ID and
  secret, and choose sandbox or live, on the
  [WooSignal dashboard](https://woosignal.com/dashboard). Requires `woosignal`
  4.7.0.
- **If you released an app with your PayPal secret in `.env`, rotate the
  secret in your PayPal developer dashboard** and save the new one on
  WooSignal.

### Breaking

- **Store plugins: WooGym 1.1.0+ and WP JSON API 5.0+.** WooSignal now only
  shows a member their own orders, so the app no longer counts bookings by
  reading every order. Class capacity and the admin participant list come from
  the WooGym plugin's REST API (`woogym/v1`) instead, and login uses
  `wp_json_api` 5 (`^5.0.2`), which needs the WP JSON API plugin 5.0+.
  Members sign in once more after updating.
- **Nylo 6 → Nylo 7.** `nylo_framework` is now `^7.1.28`. See the
  [upgrade guide](https://nylo.dev/docs/7.x/upgrade-guide) if you have your own
  pages and widgets on top of the template.
- **`APP_KEY` → `WOOSIGNAL_APP_KEY`.** Nylo reserves `APP_KEY` for encrypting
  the env file, so the WooSignal app key moved to `WOOSIGNAL_APP_KEY` in `.env`,
  `.env-example` and `lib/app/providers/woosignal_provider.dart`.
- **New build step: `dart run nylo_framework:main make:env`.** The app now boots
  from the encrypted `lib/bootstrap/env.g.dart` rather than reading `.env` at
  runtime, so `make:env` must be re-run after **every** `.env` change, and
  before any `flutter build` or `flutter test` on a fresh clone.
  `flutter_dotenv` has been removed. `env.g.dart` is gitignored.
- **`public/` → `assets/`.** The bundled asset directory was renamed to match
  the Nylo 7 layout. `ASSET_PATH` is now `"assets"`, and `pubspec.yaml`, every
  `getAsset()` path and the launcher-icon path follow it.
  `public/postman/` was deleted.
- **`LIGHT_THEME_ID` / `DARK_THEME_ID` removed from `.env`.** Theme ids are
  declared in code (`lib/bootstrap/theme.dart`); the ids themselves are
  unchanged (`default_light_theme` / `default_dark_theme`).
- **Removed screens.** The shipping-type page and widget, the account
  shipping-details page and the no-connection page were unreachable and have
  been deleted. No offline screen replaces the no-connection page; Nylo 7's
  `Connective` widget is the recommended way to add one if you need it.
- **One button system.** `lib/resources/widgets/buttons.dart`
  (`PrimaryButton` / `SecondaryButton` / `AccentButton` / `LinkButton`) is gone.
  Use the `Button` factory — `Button.primary()`, `Button.secondary()`,
  `Button.accent()`, `Button.textOnly()` — from
  `lib/resources/widgets/buttons/buttons.dart`. The visuals are unchanged;
  `title:` is now `text:` and `action:` is now `onPressed:`.
- **Config classes.** Top-level config values are now static members:
  `DesignConfig`, `LocalizationConfig`, `StorageKeysConfig` (was `Keys`),
  `ToastNotificationConfig` and the new `AppConfig`. Stored key *strings* are
  unchanged, so installed apps keep their data.
- **Framework files moved** to the Nylo 7 layout: `lib/config/{decoders,events,
  providers,theme}.dart` → `lib/bootstrap/`, `lib/bootstrap/app.dart` →
  `lib/resources/widgets/main_widget.dart`, themes into
  `lib/resources/themes/{light,dark}/`.
- **Minimum iOS version is now 15.0** (`ios/Podfile`, the Runner deployment
  target and `AppFrameworkInfo.plist`). `firebase_core` 4.x and `stripe_ios`
  14.x require it; iOS 12–14 devices are no longer supported.
- **Dependencies dropped:** `flutter_dotenv`, `pretty_dio_logger`,
  `url_launcher` (now via Nylo's `openUrl()`) and the `rename` dev dependency.

### Added

- Route guards in `lib/routes/guards/` — `AuthRouteGuard` keeps signed-out users
  out of the member dashboard, `AdminRouteGuard` gates the admin dashboard.
- A test suite (`flutter test`) covering the landing page, routing, storage keys
  and the checkout price helpers.
- `assets/images/logo.png` placeholder for the `Logo()` widget.
- The full `nylo` translation block in `lang/en.json`, so framework strings
  ("Cancel", "Pull up load", "No results found"…) render instead of their keys.

### Fixed

- **Overbooking.** A class's capacity is checked by the store, which counts
  every member's bookings. If the store can't be reached the booking isn't
  taken.
- **Admins can only be made on the store.** Admin access comes from the
  WooGym plugin, which checks the member's "App admin" option on every request.
  Members can no longer give themselves that option through the app.
- **Logging out** also ends the session on the store and clears it on the
  device, and an expired session logs the member out.
- **Deleting an account** asks for the member's password.
- **Booking a second class** could leave the first one in the cart.
- `woosignal` `^4.6.0` sends the member's login with WooSignal requests, so
  they see their own bookings. The temporary `device_meta` override is gone.
- Passwords need at least 8 characters, the store's minimum.
- Placing an order threw `Null check operator used on a null value` unless the
  store had shipping disabled, because WooGym never selects a shipping type;
  every gateway then showed "Something went wrong". The order builder now
  tolerates a missing shipping type.
- Login and registration did no client-side validation: the controllers passed
  a rule format that Nylo 7 no longer understands, so blank or malformed forms
  went straight to WordPress. Both now use `FormValidator` rules with the same
  intent (valid email, password required / at least 6 characters, names of at
  least 3 characters, terms accepted).
- `isProductNew` threw on a product without a creation date instead of
  returning `false`.
- The contact row on the About tab read a non-existent `GYM_CONTACT_NUMBER`
  env key, so "Call us" never appeared. It now reads `GYM_PHONE_NUMBER`.
- Updating your profile showed the failure toast on success and the success
  toast on failure.
- Order history stopped at the first page — pull-to-refresh now paginates.
- Newly registered and non-admin users were stored as `USER` but checked
  against `user`, so they failed the dashboard role check.
- The default shipping-country list loaded from a path that did not exist, so
  the country picker was always empty.
- The landing-page background video was never disposed and kept decoding after
  the page was popped.
- The landing page, and every button and app bar, threw if the WooSignal boot
  call failed; they now fall back to local defaults.
- Login, and Logout / Delete Account on the profile page, did nothing because
  the pages were not state managed.
- Toast styles discarded caller-supplied `duration`, `position` and animation.
- Translation placeholders (`Welcome to {{name}}`, the coupon min/max messages)
  rendered as raw text.

### Changed

- **WooCommerce order payload** (`lib/bootstrap/data/order_wc.dart`): `payment_method` is
  now the WooCommerce gateway id (`stripe`, `cod`, `paypal`) and
  `payment_method_title` the human label (previously these were swapped);
  cash-on-delivery orders are created as `processing` instead of `pending`
  (what WooCommerce's own COD gateway does — stock is reduced and the order
  emails go out; switch the status to `on-hold` in `order_wc.dart` if you
  confirm COD bookings by hand first);
  `billing`/`shipping` `state` and `country` are sent as ISO codes (`AL`, `US`)
  instead of names; `transaction_id` carries the Stripe PaymentIntent / PayPal
  sale id; `meta_data` now includes the booking date, the cart item meta and a
  `_woosignal_payment_ref`. Cart line-item meta is persisted as
  `{"key": …, "value": …}` pairs (an installed app with an older cart session
  degrades gracefully).
- **PayPal error copy** (`lib/bootstrap/paypal/paypal_service.dart`): friendlier messages; raw exception text is no longer
  shown to the customer.
- `SHOW_SPLASH_SCREEN` defaults to `false`, so the app boots straight to the
  landing page. Set it to `true` in `.env` to show the splash screen.
- `README.md` rewritten for WooGym.
