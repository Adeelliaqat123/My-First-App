# ANDAZ technical notes (development history)

> Historical notes written during development. Some statements describe earlier stages (for example "orders are session data") and are superseded by the main README.md.

> Current frontend testing: Login and Signup are enabled as local, form-validated entry points. Use a valid email and any nonempty password for Login; Signup requires the displayed validations and agreement. There is no guest access. Remember Me retains only the email during the current app run. Home loads a local catalog, while notifications and account identity are not preseeded. Firebase/Supabase authentication and persistence will be integrated later. Backend-dependent actions do not claim real payment, delivery or verification. The user runs the emulator manually.
# ANDAZ Store frontend

The application contains **exactly 25 screens/interfaces**, including Splash, matching the 25 PNGs in ANDAZ App Screens-png.zip. The existing colors, fonts and global theme are unchanged.

## Screens

Splash, Login, Signup, Home, Products, Product Details, Shopping Cart, Checkout, Order Confirmation, My Orders, QR Scanner, Verification Result, Profile, Settings, Forgot Password, Filter & Sort, Favorites, Order Tracking, Edit Profile, Notifications, Offline & Sync, Admin Dashboard, Admin Products, Add/Edit Product and Admin Orders.

There are 24 screen files under lib/screens plus lib/splash_screen.dart. Filter & Sort is the reference bottom sheet. The eleven extra page files have been removed. Search/categories use Shop; addresses, photo zoom, size guidance, order summaries and verification history use dialogs within the 25 screens. Collections, About, Help and Contact do not have separate pages.

## Run and verify

```powershell
flutter pub get
dart format lib test integration_test
flutter analyze
flutter test
flutter run -d emulator-5554
flutter test integration_test/reference_smoke_test.dart -d emulator-5554
```

`flutter test --dart-define=CAPTURE_UI=true` refreshes comparison images under build/reference-redesign/output. Reference extraction, source backups and test logs are in build/reference-redesign; flutter clean removes these artifacts.

## Theme and architecture

lib/widgets/brand_ui.dart remains unchanged, with SHA-256 E69729B968D0575E8E671E2ECC18C060C44F1F73C552B2A981CEE36CFA6C36DB. Existing AndazColors, ThemeData, ColorScheme, Manrope/Cormorant and input/button styling remain the source of truth. PNG colors were not copied.

Home owns one DemoStore, shared across routes. Cart, favorites, addresses, orders, profile, preferences and verification history share session state. Supporting actions are in lib/widgets/store_dialogs.dart. Product stock is checked; orders preserve immutable item snapshots. Standard demo shipping is Rs 250 below Rs 10,000 and free above it. Express adds Rs 250 to the standard quote. COD collects no payment.

## Frontend scope

No real Firebase, REST, FCM, camera decoding, durable storage, synchronization, trusted authenticity backend or blockchain is connected. Those integrations were absent before the redesign. Admin operations, orders, verification records and offline states are explicit local previews. No credentials, passwords or private keys are persisted. Production admin access requires trusted backend authorization.

[Current screen mapping and implementation notes](docs/REFERENCE_REDESIGN.md) explain all 25 layouts and their links. The earlier Word guide and FRONTEND_GUIDE_SOURCE.md describe the previous larger frontend and are historical. Image/font notes remain in assets/IMAGE_NOTES.md.

## Current admin access integration

Firebase Authentication supplies account identity. After login, AuthGate watches
`admins/{uid}` in Firestore. Only a server-confirmed document with boolean
`enabled: true` routes to the existing admin dashboard. Other users reach Home.
An access lookup error blocks entry and offers retry/logout. Cached admin records
do not grant admin access. Admin permission changes close nested admin routes.
Only trusted Firebase Console operators may create or change admin records;
customers cannot promote themselves. The email field is informational, not an
authorization check. `firestore.rules` mirrors the manually published rules and
has not been deployed by this change.

Product add/edit/delete now use Firestore for signed-in production sessions.
Supabase image upload is the next integration step. Dashboard orders and totals
are still session data. Do not treat these as cloud-connected yet.
No emulator or app was launched for this integration. Unit/widget routing tests
use an explicit fake auth adapter; live Firestore permission tests remain manual.
To verify, fully restart the app, sign in with the authorized account, and check
that Dashboard opens. Sign in with a different account to verify customer Home.


## Product management (Firestore)

`services/product_repository.dart` owns Firestore reads and writes. AuthGate
connects the signed-in session's shared DemoStore to this repository. Customers
subscribe to active products, admins subscribe to all products, including hidden
ones. Home, Shop and admin product screens listen to the same store. An empty
cloud collection stays empty; production never seeds demonstration products.

The editor allocates one Firestore document ID per new form, validates the input,
and awaits server acknowledgement before showing success. Editing uses update,
so a deleted product is not silently recreated. Deletion requires confirmation.
Buttons and back navigation in the editor are blocked while a write is pending.
Product writes now require a connection because they use Firestore transactions.
Offline attempts fail without reporting success; retry when connected. A changed
image detected during a transaction requires refreshing before editing/deleting.
Catalog changes remove cart entries whose prices, stock, availability or sizes
became stale. Existing order snapshots are unchanged.

Product documents at `products/{generatedId}` contain:
- name, description, category (Women/Men/Kids), price (integer PKR)
- imagePath (currently a bundled asset path), availableSizes (string array)
- color, tag, stockQuantity (nonnegative integer), isActive (boolean)
- createdAt and updatedAt (server timestamps)

The form now offers gallery uploads only. Existing bundled-image references
remain displayable for older products and promotional imagery.
The earlier Supabase SQL products table is unused.

Manual verification with configured Firebase (not run by the coding agent):
1. Sign in as enabled admin, open Products and Add product.
2. Choose an image, enter details and Save. Check Firestore's products collection.
3. Restart the app; confirm the saved product remains.
4. Edit price/stock, then verify the database and another customer's catalog.
5. Hide the product: admin still sees it, customers do not.
6. Delete with confirmation; verify it disappears from the database and catalog.
7. Verify a customer cannot write product documents with the published rules.
8. Disable the admin record and verify both routing and writes are denied.

Automated tests use a repository double for schema parsing, stream updates,
hidden products, stale cart removal, write failures, customer write rejection,
and retry. These do not replace live Firestore security-rule tests.


## Gallery product images

In Add/Edit Product select Choose from gallery directly, select a JPEG/PNG under
2 MB, preview it and Save product. The image picker scales/compresses where the
platform supports it. Cancellation keeps the existing selection. Save uploads
image bytes to Supabase Storage `product-images/{FirebaseUID}/{uniqueName}` with
`upsert: false`, then writes the HTTPS public URL to Firestore's imagePath field.
Existing bundled images remain supported. FashionImage displays network images
with loading and error fallbacks using the same styling. No theme colors/fonts
were changed.

The service checks the enabled Firestore admin record from the server before
uploading. Supabase separately checks the Firebase issuer, audience, configured
admin UID and folder through its INSERT policy (both anon/authenticated token
roles). The SQL policy is a separate UID allowlist: disabling the Firestore admin
document alone does not revoke direct Storage access. Remove/update the Storage
policy when revoking/changing that admin. Never put server keys in Flutter.

Only product pictures intended for public viewing belong in this public bucket.
Old/replaced images now have guarded cleanup support; apply the SELECT/DELETE policies described below to enable it.
If the database save fails after upload, retrying the same form reuses the URL;
leaving that form can leave an unreferenced file requiring dashboard cleanup.
Image upload and Firestore save are separate services, not an atomic transaction.

Live test (user runs the app): restart Flutter after dependency changes, sign in
as admin, choose a small gallery photo, save and inspect Storage and Firestore.
Refresh, sign in as customer and verify the image on Home, Shop and Details.
Test gallery cancellation, oversized/unsupported files and denied uploads.
Automated tests cover validation, cancellation and failure without cloud access;
actual device picker and the deployed Storage policy still need manual testing.


## Product image cleanup setup

`docs/supabase_image_cleanup.sql` contains the restricted SELECT and DELETE
policies already published by the user. No additional policy changes are needed.
They restrict Storage actions to the configured Firebase project, designated
admin UID and that UID's product-images folder. Keep the INSERT policy too.
Public image viewing is unchanged. The SQL allowlist is separate from the
Firestore enabled-admin document; revoke both when changing admin ownership.

Shared-reference checks use fresh Firestore data including hidden products.
Bundled images, other projects/buckets/uploaders and invalid paths are preserved.
Firestore and Supabase do not share a transaction. Avoid concurrent manual
reattachment of retired image URLs while cleanup runs. Strict coordination of
multiple independent admin writers would require trusted backend orchestration.
Device deletion jobs are scoped by project/UID; clearing device data loses those
local jobs. Previously orphaned files are not scanned or swept automatically.

## Automatic product edits (current behavior)

Editing overwrites the same Firestore document's product fields and image URL.
It does not create a second product. When the photo changes, the old URL is also
recorded in `pendingImageCleanupUrls` in that same transaction. After commit,
cleanup rebuilds its jobs from these server records, checks all current product
references, removes unused managed images and clears only the completed URLs.
Shared images remain available to the other product. Existing bundled images
are preserved and are not offered as new image choices.

There is no manual URL-cleanup dialog/button. Admin sessions resume server tasks
automatically on sign-in and retry pending work every 20 seconds while the app
is open. Device jobs still cover product deletion. Offline or rejected cleanup
remains visible as pending and does not claim full success. When deleting a
product, its previous pending image URLs are staged before removing the document.
An empty Storage response is confirmed against the public object with a cache
nonce and bounded GET request; only explicit object-not-found responses clear
an already-removed task. Permission/network errors never count as confirmation.

No new Firestore rules or Supabase policies are required beyond those already
published. Firestore/Supabase are independent services, so a failed image cleanup
cannot be made atomic with the product edit. Retrying is automatic, not a false
success message or a rollback that would point the product at a deleted image.
Previously orphaned files without any saved cleanup metadata are not swept.
Live replacement still requires user verification; automated tests use explicit
service doubles and do not claim to exercise the deployed clouds.
