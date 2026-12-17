# WooGym — test plan

The suite protects the behaviour of the Nylo 7 migration. Every test must run
offline, on a laptop, with no device and no emulator: `flutter test` and nothing
else. Target: **under 90 seconds** for the whole suite.

Run it with:

```
dart run nylo_framework:main make:env   # once, and after every .env change
flutter test
```

## What can and cannot be mocked

| Layer | Reachable in a test? | How |
|---|---|---|
| `NyApiService` (`ApiService`, PayPal token call) | yes | `stubHttpJson(...)` — **not** `NyMockApi`. Nothing in nylo_support 7.28.0 ever calls `NyMockApi.matchUrl`, so a registered pattern never intercepts a request. |
| `woosignal` SDK (`WooSignal.instance`) | **no** | own Dio client, not `NyApiService`. Never booted in tests (`test_providers.dart` omits `WoosignalProvider`), so anything calling `appWooSignal(...)` is out of scope for a unit test. Seed `AppHelper.instance.appConfig` instead. |
| `wp_json_api` SDK (`WPJsonAPI.instance.api(...)`) | **no** | same — and its response parsing throws a `TypeError` (an `Error`, which `awaitData` does not catch) when there is no store, so a page that fetches the member in `init` cannot be pumped. The *static* readers (`WPJsonAPI.wpUser()`, `wpUserId()`) do work: they read the mocked `flutter_secure_storage`, which `signInWordPressUser()` seeds. |
| `NyStorage` / `Backpack` | yes | `NyMockChannels` (set up by `NyTest.init()`) backs secure storage in memory |
| Firebase / push notifications | not booted | `test_providers.dart` |

So: seed fixtures, drive pure logic directly, and pump widgets. Do not try to
fake the two commerce SDKs.

## Files

| File | Area | Notes |
|---|---|---|
| `test_providers.dart` | support | existing — the 3 providers a test machine can boot |
| `fixtures.dart` | support | `WooSignalApp`, `Product`, `Order`, `CartLineItem`, `Coupon`, `TaxRate`, `CustomerAddress` builders + `seedAppConfig()` / `clearAppConfig()` / `resetCheckout()` |
| `harness.dart` | support | `bootTestApp()` — env registry, `initializeDateFormatting`, the `package_info_plus` stub, the WooSignal + WordPress SDK init, `setupApplication` **and** `bootFinished`; plus the fake `HttpClient`, `stubHttpJson()`, `overrideEnv()`, `useTallScreen()`, `signInWordPressUser()`, `pumpAppAt()` |
| `example_test.dart` | smoke | existing — env, routes, storage keys, Backpack |
| `helpers_test.dart` | helpers | existing — `strCal`, `isNumeric`; extended with the money/price/date/product-meta helpers |
| `models_test.dart` | 1 | every class in `lib/app/models/` |
| `order_payload_test.dart` | 2 | `buildOrderWC` |
| `cart_test.dart` | 3 | `Cart`, `CheckoutSession`, coupon discounts, tax |
| `booking_test.dart` | 3 | class dates/slots/`booking_date`, `AddToCartEvent` cart shape |
| `env_config_test.dart` | 4 | `Env.get`, `AppConfig`, `StorageKeysConfig`, `LocalizationConfig`, gym keys |
| `routing_test.dart` | 5 | every route resolves, initial/unknown, `AuthRouteGuard`, `AdminRouteGuard`, and the lowercase `user`/`admin` role contract |
| `state_actions_test.dart` | 6 | checkout `stateActions`, `lockRelease` keys, pagination `page: iteration` |
| `pages_test.dart` | 7 | login, register, profile, orders, not-found, dashboard tabs, book-a-class, checkout |
| `widgets_test.dart` | 7 | `Button.*` visuals + async lock, about-tab rows, contact-row env guards |
| `forms_test.dart` | 8 | `LoginController` / `RegisterController` validation rules |
| `events_test.dart` | 9 | registration + `LogoutEvent` |
| `themes_test.dart` | 10 | both theme ids, grouped colours, `_fallback` map |
| `translations_test.dart` | 11 | `lang/*.json` parity, `nylo` block, placeholders |
| `payments_test.dart` | 17 | gateway list, `PaypalServices` create/execute through WooSignal (stubbed on the SDK's Dio adapter), no PayPal keys in the env |
| `landing_page_test.dart` | 7 | existing |

## Coverage by brief item

1. **Models** — `models_test.dart`. `CartLineItem` round trip (both meta shapes:
   the new `{"key":…, "value":…}` and the legacy `{<key>: <value>}` a
   pre-migration `CART_SESSION` still holds); `CustomerAddress` json + WP meta +
   `hasMissingFields` + `addressFull`/`nameFull`; `CustomerCountry` json/default
   shipping/WP meta + `hasState`; `DefaultShippingState`; `ShippingType`
   `getTotal`/`getTitle`/`toShippingLineFee` for all three method ids and the
   unknown one; `BillingDetails.createStripeDetails`/`fromWpMeta`; `User`
   round trip + the `DEFAULT_SP_USER` storage key; `PaymentType`.
2. **Order payload** — `order_payload_test.dart`. Gateway ids
   (`stripe`/`cod`/`paypal`) and the lowercased fallback for an unlisted name;
   `payment_method_title` = `"<Label> (<platform>)"`; `status` = `pending` when
   paid and **`processing`** when not; `set_paid`; ISO state (`US:AL` → `AL`) and
   country codes; `transaction_id` + `_woosignal_payment_ref`; `meta_data` with
   `booking_date` and the cart item's app meta; line items (quantity, name,
   product id, variation id, subtotal × qty); customer id gated on
   `wpLoginEnabled`; currency uppercased; shipping lines gated on
   `disableShipping`; fee line from the tax rate; coupon line; customer note.
3. **Booking & checkout logic** — `cart_test.dart` + `booking_test.dart`.
   Cart add/replace/remove/quantity/persist/clear, totals with and without a
   coupon, `couponDiscountAmount` for `percent`/`fixed_cart`/`fixed_product` and
   every exclusion rule, `taxAmount`; `CheckoutSession` init/clear/total and the
   billing/shipping address persistence; class day/slot helpers and the
   `booking_date` string; price helpers.
   `shouldEncrypt()` does not exist in this template — nothing to test (logged).
4. **Env & config** — `env_config_test.dart`.
5. **Routing & guards** — `routing_test.dart`. Every `router.add` target
   resolves, `LandingPage` is the initial route, `NotFoundPage` is the unknown
   route, and both guards under signed-out / member / admin.
6. **State actions & loading** — `state_actions_test.dart`.
7. **Pages & widgets** — `pages_test.dart`, `widgets_test.dart`.
8. **Forms & controllers** — `forms_test.dart`. The `validate` rule maps are the
   contract; the WP calls behind `onSuccess` are SDK calls and out of reach.
9. **Events** — `events_test.dart`.
10. **Themes** — `themes_test.dart`.
11. **Translations** — `translations_test.dart`.
12. **Payment providers** — `payments_test.dart`.

## Rules for this suite

- No network. `bootTestApp()` installs a fake `HttpClient` that answers every
  request locally; `stubHttpJson(...)` is how a test puts a body behind it.
- No `dart format`. Match the surrounding (old, short) Dart style.
- Deterministic: no `DateTime.now()` in an assertion without pinning it through
  `NyTest.travel` or deriving the expectation from the same clock.
- A real bug found: fix it only if it is clearly low risk; otherwise `skip:` the
  test with the reason and log it.
- Every production edit made for testability is recorded in
  `audits/woogym-tests.md` with its reason.
