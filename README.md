# ANDAZ: Clothing Store with QR Product Verification

ANDAZ is a Flutter shopping app for a Pakistani clothing brand. Customers browse
women's, men's and kids' collections, search and filter, keep a bag and favourites
that work offline, place Cash on Delivery orders, follow order status live, and
check a garment's authenticity by scanning its ANDAZ QR tag. Store admins manage
products (with photos and printable QR tags) and update order statuses.

Built with **Flutter** and **Firebase** (Authentication, Cloud Firestore, Cloud
Messaging). Product and profile photos are stored in **Supabase Storage**,
authorised with the user's Firebase sign-in.

> Scope note: QR verification checks a tag against the live ANDAZ catalog in
> Firestore. It is not a blockchain ledger.

---

## 1. Features

### Mandatory features
- [x] **Authentication**: sign-up with confirm password and validation, login,
  "Remember me" (web), forgot password e-mail, auto-login via `StreamBuilder` on
  auth state, logout, friendly Firebase error messages.
- [x] **Database and CRUD**: Cloud Firestore for products, orders, bag, favourites
  and profiles, with per-user collections and security rules (`firestore.rules`).
  Local storage with `shared_preferences`: the bag and favourites are written on
  the phone first and synced through an outbox that survives restarts.
  - Create: products (admin), orders, bag items
  - Read: live `snapshots()` streams with empty states
  - Update: product edits, order status, bag quantities, profile
  - Delete: products with a confirmation dialog, bag items, favourites
- [x] **Offline-first sync**: the bag, favourites and new orders work offline and
  sync automatically. There's an app-wide offline banner (`connectivity_plus`) and
  an *Offline & sync* status screen with retry.
- [x] **REST API**: live exchange rates from `open.er-api.com` (GET, headers,
  10 s timeout, JSON model, 404/429/5xx handling, retry with back-off, one-hour
  cache). Prices are shown in USD, GBP, EUR, AED or SAR next to PKR.
- [x] **UI and navigation**: 25 screens, a customer bottom navigation bar and an
  admin `NavigationBar`, Material 3, consistent ANDAZ theme, responsive layouts
  tested at 320/390/800 px.
- [x] **Media**: camera and gallery (`image_picker`), preview before saving,
  compression and size checks, upload to cloud storage, download URLs saved in
  Firestore, cached images (`cached_network_image`), full-screen pinch-to-zoom
  viewer, image deletion and cleanup.
- [x] **Search and filter**: real-time search, filters by category, price range
  and size, sort by newest or price, active filter chips with count, reset.
- [x] **Error handling and validation**: required, e-mail, password, phone and
  postcode checks; Firebase, network and HTTP errors shown as clear messages;
  retry banners; `try`/`catch` around every cloud call.
- [x] **Settings and profile**: profile (name, e-mail with verification link,
  phone, address, photo) saved to Firestore. Settings saved on the device:
  **Light/Dark/System theme**, **text size**, **second currency**, **push,
  order-update and offer notifications**. Also version and logout.

### Advanced features
- [x] **QR/barcode**: live camera scanning (`mobile_scanner`) with flash, reading
  a QR code from a gallery photo, manual code entry, verification against the
  Firestore catalog (authentic / no longer listed / unknown), and printable
  product QR tags generated in the admin editor (`qr_flutter`).
- [x] **Push notifications**: Firebase Cloud Messaging (offers topic, foreground
  and background messages, taps), local notifications for order-status changes,
  tap to open the order, notification settings.
- [x] **Data visualisation (extra)**: the admin dashboard shows a 7-day order chart
  and store statistics.

## 2. Installation

Requirements: Flutter SDK (stable, Dart 3.13 or newer), Android Studio or VS
Code, an Android device or emulator (Android 7.0+), and the Firebase CLI
(`npm install -g firebase-tools`).

```bash
git clone <your-repository-url> andaz_store
cd andaz_store
flutter pub get
```

## 3. How to run

```bash
flutter run                        # debug on a connected device or emulator
flutter test                       # unit and widget tests
flutter analyze                    # static analysis
flutter build apk --release        # APK: build/app/outputs/flutter-apk/app-release.apk
```

Optional: use your own Supabase project without editing code:

```bash
flutter run --dart-define=SUPABASE_URL=https://<project>.supabase.co \
            --dart-define=SUPABASE_PUBLISHABLE_KEY=<publishable key>
```

**Demo accounts:** create a customer account in the app. To make an admin, add
a document `admins/{uid}` with `enabled: true` in the Firebase Console. Only
console operators can do this; the rules block it from the app.

## 4. Dependencies

| Package | Purpose |
|---|---|
| firebase_core, firebase_auth | Firebase setup, e-mail/password accounts |
| cloud_firestore | Products, orders, bag, favourites, profiles (offline cache) |
| firebase_messaging | Push notifications (FCM) |
| flutter_local_notifications | Order-status notifications, foreground pushes |
| supabase_flutter | Photo storage (product images, profile photos) |
| shared_preferences | Bag/favourites outbox, settings |
| http | REST API client (exchange rates) |
| image_picker | Camera and gallery |
| cached_network_image | Image caching |
| mobile_scanner | QR scanning with the camera |
| qr_flutter | QR tag generation |
| connectivity_plus | Offline detection |
| flutter_lints, flutter_test, integration_test | Code quality and tests |

## 5. Screenshots

Screenshots are in `docs/screenshots/` (one per main screen):

| Splash | Login | Home | Shop and filters |
|---|---|---|---|
| ![](docs/screenshots/01_splash.png) | ![](docs/screenshots/02_login.png) | ![](docs/screenshots/04_home.png) | ![](docs/screenshots/05_shop.png) |

| Product details | Bag and checkout | QR verification | Settings (dark) |
|---|---|---|---|
| ![](docs/screenshots/06_product.png) | ![](docs/screenshots/08_checkout.png) | ![](docs/screenshots/11_verify.png) | ![](docs/screenshots/12_settings_dark.png) |

## 6. Firebase and Supabase setup

1. **Firebase project.** Create a project, add an Android app with package
   `com.example.andaz_store`, then run `flutterfire configure` (this produces
   `lib/firebase_options.dart` and `android/app/google-services.json`).
2. **Authentication.** Enable *Email/Password*.
3. **Cloud Firestore.** Create the database, then deploy the rules:
   `firebase deploy --only firestore:rules` (the project is set in `.firebaserc`).
   The data model is in `docs/firestore_schema.json`.
4. **Admin.** Add `admins/{your-uid}` with `{ "enabled": true }` in the console.
5. **Cloud Messaging.** It works without a server. To send an offer, go to
   Firebase Console, then *Messaging*, then *New campaign*, choose
   *Notifications*, and target the topic `offers`.
6. **Supabase.** Add Firebase as a *Third-party auth* provider (project ID
   `andaz-development`). Then, in the SQL Editor, run
   `docs/supabase_image_cleanup.sql` (product images) and
   `docs/supabase_avatars.sql` (profile photos). Create a public bucket called
   `product-images` that only the admin can upload to.

## 7. Project structure

```
lib/
  main.dart, splash_screen.dart   app entry, theme, startup services
  models/      exchange_rates.dart (REST API model)
  data/        store state, products, orders, extras (in-app models)
  screens/     25 screens (customer, auth, admin)
  services/    auth, products, orders, bag, profile, photos, currency API,
               notifications, app settings, Supabase
  widgets/     theme, navigation, cards, dialogs, banners
  utils/       QR codes, image helpers, feature switches
test/          unit and widget tests (repositories, flows, layouts, dark mode)
docs/          schema, test report, SQL, technical notes
```

State management: `ChangeNotifier` and `ListenableBuilder` (`DemoStore`,
`ShoppingState`, `AppSettings`), with an `InheritedWidget` for the auth service.

## 8. Known issues and limitations

- Order-status notifications show while the customer's app is open or in the
  background. Pushing them to a closed app needs a server (Firebase Cloud
  Functions on the paid Blaze plan). Device tokens are already stored in
  `users/{uid}/devices` for this.
- Order totals are calculated in the app. The security rules check stock and the
  price of each product, but not the stored total.
- Payment is Cash on Delivery only.
- The app is English only. iOS is not configured for Firebase.
- Product and profile photos use Supabase Storage instead of Firebase Storage
  (Firebase Storage needs the paid plan for new projects).

## 9. Future enhancements

- Cloud Function to price orders and send order-status pushes to closed apps
- Online payments (JazzCash, Easypaisa, cards) with receipts
- Urdu language with right-to-left layout
- Product reviews, size recommendations, and an order-cancellation request
- Signed QR tags or a blockchain ledger for tamper-proof authenticity

## 10. Credits and references

- Developer: Adeel Liaqat, BS Computer Science, Forman Christian College (A
  Chartered University), Lahore. Mobile App Development course project.
- [Flutter](https://docs.flutter.dev), [FlutterFire](https://firebase.flutter.dev),
  [Supabase Flutter](https://supabase.com/docs/reference/dart),
  [ExchangeRate-API open access](https://www.exchangerate-api.com/docs/free)
  ("Rates by Exchange Rate API").
- Fonts: Cormorant Garamond and Manrope (SIL Open Font License, see `assets/fonts`).
- Packages listed in section 4, from pub.dev.
