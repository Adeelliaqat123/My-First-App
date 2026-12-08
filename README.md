# ANDAZ: Clothing Store with QR Product Verification

**ANDAZ** is a Flutter mobile app for a Pakistani clothing brand. Customers browse
women's, men's and kids' collections, search and filter, keep a bag and favourites
that work offline, place Cash on Delivery orders, follow their order status live,
and check that a garment is genuine by scanning its ANDAZ QR tag. Store admins manage
the catalogue with photos and printable QR tags, and update order statuses, which
notifies the customer.

| | |
|---|---|
| **Platform** | Android (Flutter, also runs on web) |
| **Backend** | Firebase: Authentication, Cloud Firestore, Cloud Messaging |
| **Photo storage** | Supabase Storage (secured with the user's Firebase login) |
| **REST API** | Live exchange rates (open.er-api.com) |
| **Version** | 1.0.0 |
| **Course** | Mobile App Development, semester project |
| **Developer** | Adeel Liaqat, BS Computer Science, Forman Christian College (A Chartered University), Lahore |

> **Scope note:** QR verification checks a tag against the live ANDAZ catalogue in
> Firestore. It is not a blockchain ledger; signed tags or a ledger are listed under
> future enhancements.

---

## Contents

1. [Features](#1-features)
2. [Screens](#2-screens)
3. [Screenshots](#3-screenshots)
4. [How it works](#4-how-it-works)
5. [Installation](#5-installation)
6. [How to run](#6-how-to-run)
7. [Firebase and Supabase setup](#7-firebase-and-supabase-setup)
8. [Dependencies](#8-dependencies)
9. [Project structure](#9-project-structure)
10. [Testing](#10-testing)
11. [Known issues and limitations](#11-known-issues-and-limitations)
12. [Future enhancements](#12-future-enhancements)
13. [Credits and references](#13-credits-and-references)

---

## 1. Features

### Mandatory features

| # | Feature | What ANDAZ does |
|---|---|---|
| ✅ 1 | **Authentication** | Sign-up (name, email, password, confirm password, validation), login with friendly error messages, "Remember me" on web, forgot-password email, automatic login with a `StreamBuilder` on the auth state, logout, change sign-in email with a confirmation link. |
| ✅ 2 | **Database and CRUD** | Cloud Firestore for products, orders, profiles, bag and favourites, with per-user collections and security rules. **Create:** products (admin), orders, bag items. **Read:** live `snapshots()` streams with empty states. **Update:** product edits, order status, bag quantities, profile. **Delete:** products (with a confirmation dialog), bag items, favourites. |
| ✅ | **Local storage and offline sync** | `shared_preferences` keeps the bag, favourites and a pending-changes outbox on the phone. Changes are saved locally first and synced automatically, with retries every 15 seconds. Firestore's offline cache keeps orders placed offline. An offline banner appears on every screen, and the *Offline & sync* screen shows the live status. |
| ✅ 3 | **REST API** | Live PKR exchange rates with a `GET` request: headers, 10-second timeout, JSON model, 404/429/5xx handling, automatic retry with back-off, a Retry button, a loading indicator and a one-hour cache. Prices are shown in USD, GBP, EUR, AED or SAR next to PKR. |
| ✅ 4 | **UI and navigation** | 25 screens, a customer bottom navigation bar and an admin `NavigationBar`, Material 3, consistent ANDAZ theme (Cormorant + Manrope fonts, cream, ink and gold palette), layouts tested at 320, 390 and 800 px wide. |
| ✅ 5 | **Media handling** | Camera and gallery (`image_picker`), preview before saving, compression and size checks (JPEG/PNG under 2 MB), cloud upload, download URLs stored in Firestore, cached images, full-screen pinch-to-zoom viewer, automatic deletion of replaced photos. |
| ✅ 6 | **Search and filter** | Real-time search, filters by category, price range and size, sort by newest or price, active-filter chips with a count, reset. |
| ✅ 7 | **Error handling and validation** | Required, email, password-length, phone (Pakistani mobile) and postcode checks; Firebase, network and HTTP errors shown as clear messages; retry banners; `try`/`catch` around every cloud call. |
| ✅ 8 | **Settings and profile** | Profile (name, contact email, phone, address, photo) saved in Firestore. Settings saved on the device and applied immediately: **Light / Dark / System theme**, **text size**, **second currency**, **push, order-update and offer notifications**. Also app version and logout. |

### Advanced features

| Feature | What ANDAZ does |
|---|---|
| ✅ **QR / barcode** | Live camera scanning (`mobile_scanner`) with flash, reading a QR from a gallery photo, manual code entry, verification against the Firestore catalogue (*Authentic ANDAZ product* / *No longer listed* / *No match found*), and printable product QR tags generated in the admin editor (`qr_flutter`). |
| ✅ **Push notifications** | Firebase Cloud Messaging: an `offers` topic for promotions, foreground and background messages, and notification taps. Local notifications for order-status changes; tapping one opens the order. Controlled from Settings. |
| ✅ **Data visualisation** (extra) | Admin dashboard with a 7-day order chart and store statistics. |

### Customer and admin roles

| Customer | Admin |
|---|---|
| Sign up and log in | Dashboard: orders, revenue, pending orders, low stock, 7-day chart |
| Browse Home and Shop, search, filter, sort | Add, edit, hide and delete products with photos |
| Product details, size guide, full-screen photos | Print a QR tag for every product |
| Bag, favourites, 3-step checkout (Cash on Delivery) | See all customer orders |
| My Orders and live order tracking | Change order status (the customer is notified; cancelling restocks) |
| Verify garments by scanning their QR tag | |
| Notifications, profile with photo, settings | |

Admins are identified by a Firestore document `admins/{uid}` with `enabled: true`.
It can only be created in the Firebase Console, so customers cannot make themselves
admins.

---

## 2. Screens

| # | Screen | File (`lib/screens/`) |
|---|---|---|
| 01 | Splash | `../splash_screen.dart` |
| 02 | Login | `login_screen.dart` |
| 03 | Sign up | `sign_up_screen.dart` |
| 04 | Home | `home_screen.dart` |
| 05 | Shop (products) | `shop_screen.dart` |
| 06 | Product details | `product_details_screen.dart` |
| 07 | Shopping bag | `cart_screen.dart` |
| 08 | Checkout | `checkout_screen.dart` |
| 09 | Order confirmation | `order_confirmation_screen.dart` |
| 10 | My orders | `order_history_screen.dart` |
| 11 | QR scanner | `qr_scanner_screen.dart` |
| 12 | Verification result | `verification_result_screen.dart` |
| 13 | Profile | `profile_screen.dart` |
| 14 | Settings | `settings_screen.dart` |
| 15 | Forgot password | `forgot_password_screen.dart` |
| 16 | Filter and sort | `filter_sort_screen.dart` |
| 17 | Favourites | `wishlist_screen.dart` |
| 18 | Order tracking | `order_tracking_screen.dart` |
| 19 | Edit profile | `edit_profile_screen.dart` |
| 20 | Notifications | `notifications_screen.dart` |
| 21 | Offline and sync | `offline_sync_screen.dart` |
| 22 | Admin dashboard | `admin_dashboard_screen.dart` |
| 23 | Admin products | `admin_products_screen.dart` |
| 24 | Admin product editor | `admin_product_editor_screen.dart` |
| 25 | Admin orders | `admin_orders_screen.dart` |

`auth_gate.dart` is not a visible screen: it decides whether to show Login, the
customer Home or the admin Dashboard.

---

## 3. Screenshots

Screen designs and screenshots are in [`docs/designs/`](docs/designs/).

<!--
Add screenshots here once they are in docs/designs/, for example:

| Splash | Login | Home | Shop |
|---|---|---|---|
| ![](docs/designs/01-splash.png) | ![](docs/designs/02-login.png) | ![](docs/designs/04-home.png) | ![](docs/designs/05-products.png) |
-->

---

## 4. How it works

```mermaid
flowchart LR
    App["ANDAZ Flutter app"]
    Auth["Firebase Authentication<br/>accounts and login"]
    DB["Cloud Firestore<br/>products, orders, profiles,<br/>bag, favourites"]
    FCM["Firebase Cloud Messaging<br/>push notifications"]
    Store["Supabase Storage<br/>product and profile photos"]
    API["Exchange Rate REST API<br/>live currency rates"]
    Local["Phone storage<br/>shared_preferences"]

    App --> Auth
    App <--> DB
    FCM --> App
    App --> Store
    App --> API
    App <--> Local
    Store -. "checks Firebase login token" .-> Auth
```

### Data model (Cloud Firestore)

| Collection | Contents | Access (security rules) |
|---|---|---|
| `admins/{uid}` | `enabled: true` for admins | Read own document only; created in the Firebase Console |
| `products/{id}` | Name, price, category, sizes, colour, stock, photo URL, active/hidden | Everyone signed in can read; only admins write; a customer may only lower stock as part of their own new order |
| `orders/{id}` | Customer, items, delivery address, fees, total, status, stock reservations | Customer creates and reads their own; admin reads all and changes only the status; nobody deletes |
| `users/{uid}` | Profile: name, contact email, phone, address, photo URL | Owner only |
| `users/{uid}/cart` | Bag items (product, size, quantity) | Owner only; validated against stock and sizes |
| `users/{uid}/wishlist` | Favourite products | Owner only |
| `users/{uid}/devices` | Phone registration for messaging | Owner only |

The full schema is in [`docs/firestore_schema.json`](docs/firestore_schema.json) and
the rules are in [`firestore.rules`](firestore.rules).

### Main flows

**Placing an order:** the customer checks out, and the app saves the order and the
stock reduction together in one batch write. The rules check that the order belongs
to the customer and that stock drops by exactly the ordered quantity at the real
catalogue price. The admin's Orders screen updates live. If the save is refused, a
banner with a Retry button appears.

**Updating an order:** the admin changes the status. The customer's My Orders
updates live, an in-app notice is added, and a phone notification appears; tapping it
opens the order. Cancelling returns the items to stock.

**Verifying a garment:** the admin's product editor shows a QR tag containing
`ANDAZ-VERIFY:<productId>`. The tag is printed and attached to the garment. The
customer scans it in the **Verify** tab, and the app checks it against the live
catalogue.

**Working offline:** an offline bar appears. The bag and favourites keep working and
changes are queued on the phone. Everything syncs automatically when the connection
returns.

---

## 5. Installation

**Requirements**

- Flutter SDK (stable channel, Dart 3.13 or newer)
- Android Studio or VS Code with the Flutter plugin
- Android device or emulator, Android 7.0 or newer (the app compiles against Android SDK 37)
- Firebase CLI for deploying security rules: `npm install -g firebase-tools`

**Get the code**

```bash
git clone https://github.com/Adeelliaqat123/My-First-App.git andaz_store
cd andaz_store
flutter pub get
```

---

## 6. How to run

```bash
flutter devices                 # find your phone or emulator
flutter run                     # debug build on the connected device
flutter run --release           # faster release build on the device
flutter build apk --release     # APK: build/app/outputs/flutter-apk/app-release.apk
```

To use your own Supabase project without editing code:

```bash
flutter run --dart-define=SUPABASE_URL=https://<project>.supabase.co \
            --dart-define=SUPABASE_PUBLISHABLE_KEY=<publishable key>
```

**Accounts:** create a customer account in the app. To make an admin, add the
document `admins/{uid}` with `{ "enabled": true }` in the Firebase Console.

**Windows note:** if the project and the Flutter package cache are on different
drives (for example `E:` and `C:`), Kotlin's incremental build cache fails.
`android/gradle.properties` therefore sets `kotlin.incremental=false`.

---

## 7. Firebase and Supabase setup

1. **Firebase project.** Create a project and add an Android app with package
   `com.example.andaz_store`. Run `flutterfire configure`, which creates
   `lib/firebase_options.dart` and `android/app/google-services.json`.
2. **Authentication.** Enable the *Email/Password* sign-in method.
3. **Cloud Firestore.** Create the database, then deploy the rules with
   `firebase deploy --only firestore:rules` (the project is set in `.firebaserc`).
4. **Admin account.** Add `admins/{your-uid}` with `{ "enabled": true }`.
5. **Cloud Messaging.** No server is needed. To send an offer, go to Firebase
   Console → *Messaging* → *New campaign* → *Notifications* and target the topic
   `offers`.
6. **Supabase Storage.**
   - Add Firebase as a *Third-party auth* provider (project ID `andaz-development`).
   - Create a public bucket called `product-images`. Admin-only access is set by
     [`docs/supabase_image_cleanup.sql`](docs/supabase_image_cleanup.sql).
   - Run [`docs/supabase_avatars.sql`](docs/supabase_avatars.sql) for profile
     photos.

**About the keys in the code:** `google-services.json` and `firebase_options.dart`
contain Firebase *client* keys, and `supabase_service.dart` contains the Supabase
*publishable* key. Both kinds are designed to be inside apps. Data is protected by
the Firestore rules and the Supabase storage policies. No secret or service-role key
is in this repository.

---

## 8. Dependencies

| Package | Purpose |
|---|---|
| `firebase_core`, `firebase_auth` | Firebase setup and email/password accounts |
| `cloud_firestore` | Database with real-time updates and offline cache |
| `firebase_messaging` | Push notifications (FCM) |
| `flutter_local_notifications` | Order-status notifications and foreground pushes |
| `supabase_flutter` | Photo storage |
| `shared_preferences` | Offline bag and favourites, sync outbox, settings |
| `http` | REST API client (exchange rates) |
| `image_picker` | Camera and gallery |
| `cached_network_image` | Image caching |
| `mobile_scanner` | QR scanning with the camera |
| `qr_flutter` | QR tag generation |
| `connectivity_plus` | Offline detection |
| `flutter_lints`, `flutter_test`, `integration_test` | Code quality and testing |

---

## 9. Project structure

```
lib/
├── main.dart                     Entry point
├── splash_screen.dart            Starts Firebase, Supabase, settings and notifications; app theme; splash screen
├── firebase_options.dart         Firebase configuration (FlutterFire)
├── models/
│   └── exchange_rates.dart       REST API data model and JSON parsing
├── data/
│   ├── demo_store.dart           Central app state (ChangeNotifier): catalogue, bag, orders, profile, settings
│   ├── demo_order.dart           Order, order item, delivery address, order status
│   └── demo_extras.dart          Notifications, saved addresses, QR verification results
├── services/
│   ├── auth_service.dart         Login, sign-up, logout, password reset, admin check
│   ├── product_repository.dart   Product CRUD in Firestore
│   ├── order_repository.dart     Orders with stock reservation, live updates, status changes
│   ├── shopping_repository.dart  Bag and favourites in Firestore and the phone cache
│   ├── shopping_state.dart       Offline-first outbox and sync with retry
│   ├── profile_repository.dart   Profile in Firestore, profile photo upload, device settings
│   ├── product_photo_service.dart  Product photo picking, checks and upload
│   ├── product_image_cleanup.dart  Safe deletion of replaced product photos
│   ├── supabase_service.dart     Supabase connection using the Firebase login token
│   ├── currency_service.dart     REST API client: timeout, errors, retry, cache
│   ├── notification_service.dart FCM and local notifications, taps
│   └── app_settings.dart         Theme, text size and currency settings
├── screens/                      25 screens (see section 2) and auth_gate.dart
├── widgets/                      Theme (brand_ui.dart), navigation bars, cards, dialogs,
│                                 offline banner, converted price, order widgets
└── utils/
    ├── qr_codes.dart             QR tag format (ANDAZ-VERIFY:<productId>)
    ├── image_helpers.dart        Web or bundled image selection
    └── app_features.dart         Turns off camera, network and connectivity in tests

test/                             Unit and widget tests (see section 10)
integration_test/                 Opens all 25 screens on a device, portrait and landscape
docs/                             Firestore schema, test report, Supabase SQL, designs
android/                          Android project (permissions, Firebase config, build settings)
firestore.rules                   Firestore security rules
```

**State management:** `ChangeNotifier` with `ListenableBuilder` (`DemoStore`,
`ShoppingState`, `AppSettings`), plus an `InheritedWidget` (`AuthScope`) that
provides the auth service.

---

## 10. Testing

**Automated tests**

```bash
flutter analyze
flutter test
flutter test integration_test   # on a connected device
```

| Test file | Covers |
|---|---|
| `frontend_auth_test.dart` | Login, sign-up, reset, error messages, routing |
| `product_repository_test.dart` | Product schema, live catalogue, admin and customer access |
| `shopping_persistence_test.dart` | Offline outbox, restore after restart, per-account cache |
| `order_repository_test.dart` | Order mapping, ID format, stock reservations, retry, status notifications |
| `currency_service_test.dart` | REST API parsing, cache, 404, 5xx retry, timeout, offline, bad JSON |
| `qr_verification_test.dart` | QR tag format and catalogue verification |
| `dark_mode_test.dart` | Theme switching, dark rendering, text size |
| `widget_test.dart`, `responsive_refinement_test.dart` | Every screen at 320, 390 and 800 px with no overflow |
| `*_flow_test.dart` and others | Shopping, checkout, discovery, extras, dialogs, photos |

**Manual testing:** a checklist of about 40 cases (authentication, CRUD, offline,
API, media, search, QR, notifications, settings and layout) with expected results and
a bug log is in [`docs/TEST_REPORT.md`](docs/TEST_REPORT.md).

---

## 11. Known issues and limitations

- **Order notifications** reach the customer while the app is open or in the
  background. Reaching a fully closed app needs a server function (Firebase Cloud
  Functions on the paid Blaze plan). Device registrations are already stored in
  `users/{uid}/devices` for this.
- **Order totals** are calculated in the app. The rules verify stock and each
  product's price, but not the stored total.
- **Payment** is Cash on Delivery only.
- **Language:** English only.
- **iOS** is not configured for Firebase.
- **Photo storage** uses Supabase instead of Firebase Storage, because new Firebase
  projects need the paid plan for Storage.

---

## 12. Future enhancements

- Cloud Function to price orders on the server and push order updates to closed apps
- Online payments (JazzCash, Easypaisa, cards) with receipts
- Urdu language with right-to-left layout
- Product reviews and size recommendations
- Order-cancellation requests from customers
- Signed QR tags or a blockchain ledger for tamper-proof authenticity

---

## 13. Credits and references

- **Developer:** Adeel Liaqat, BS Computer Science, Forman Christian College
  (A Chartered University), Lahore. Mobile App Development semester project.
- [Flutter documentation](https://docs.flutter.dev)
- [FlutterFire (Firebase for Flutter)](https://firebase.flutter.dev)
- [Supabase Flutter reference](https://supabase.com/docs/reference/dart)
- [ExchangeRate-API open access](https://www.exchangerate-api.com/docs/free): "Rates by Exchange Rate API"
- Fonts: Cormorant Garamond and Manrope, SIL Open Font License (see `assets/fonts/`)
- Packages from [pub.dev](https://pub.dev), listed in section 8
