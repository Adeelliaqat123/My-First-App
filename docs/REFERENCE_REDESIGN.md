# ANDAZ reference-layout redesign — 17 November 2026

## Scope and source of truth

The supplied ANDAZ App Screens-png.zip contains **25 PNGs**, not 24: 21 customer layouts and four admin layouts. Every image was inspected and mapped below. PNGs guide layout only; they are not displayed as app backgrounds or shipped as app assets.

The existing `lib/widgets/brand_ui.dart` remains byte-for-byte unchanged. Its SHA-256 is `E69729B968D0575E8E671E2ECC18C060C44F1F73C552B2A981CEE36CFA6C36DB`. Existing AndazColors, ThemeData, ColorScheme, Manrope/Cormorant fonts, input and button theme remain the styling source. No new palette or dark theme was introduced. Semantic colors inherited from Material remain inherited from the existing theme.

A source backup is available in `build/reference-redesign/baseline/`. Extracted references are in `build/reference-redesign/references/`. The project has no Git repository; no commits or unrelated project were created.

## Audit

Before this redesign the project contained 30 customer screens, seven bundled product images, a shared ChangeNotifier DemoStore and local data models. Authentication, checkout, verification and notification experiences were **frontend previews**. No Firebase packages/configuration, REST client, FCM, camera decoder, database, real sync service or admin backend was present. None of those integrations was removed or represented as working.

The redesign keeps the existing architecture: `main.dart` launches `AndazApp` in `splash_screen.dart`; Home owns one DemoStore; routes receive the same instance. MaterialPageRoute navigation and ListenableBuilder remain in use. No competing state manager was added. There are now exactly 25 screen widgets matching the ZIP, including Splash and Filter & Sort. Eleven extra page files were removed as requested. Essential actions are consolidated into existing screens or dialogs.

## Complete mapping

All paths below are relative to `lib/`.

| PNG | Flutter file | Layout and connected behavior |
| --- | --- | --- |
| 01 Splash | splash_screen.dart | Vector shield/logo, centered wordmark, tagline, progress motif and Get Started navigation. |
| 02 Login | screens/login_screen.dart | Plain wordmark/form layout, validation, password visibility, remembered email in memory, reset/signup/guest navigation. No password is retained. |
| 03 Signup | screens/sign_up_screen.dart | Labeled fields, length indicator, confirmation, agreement and local policy dialogs. Creates a preview session only. |
| 04 Home | screens/home_screen.dart | Greeting/brand/actions, search entry, compact campaign banner, category chips, arrivals grid and five-position customer navigation. |
| 05 Products | screens/shop_screen.dart | Search, filter/sort controls, removable chips, result count, interactive grid and bag shortcut. Collection subsets are preserved. |
| 06 Product Details | screens/product_details_screen.dart | Image-led header, floating back/heart, category/status, price, color, size guide, sizes, stock, description and sticky quantity/add-to-bag controls. Gallery remains reachable by tapping the photo. |
| 07 Shopping Cart | screens/cart_screen.dart | Compact product rows, quantity/removal, promo feedback, totals and sticky checkout action. Stock limits and standard shipping threshold remain enforced. |
| 08 Checkout | screens/checkout_screen.dart | Delivery/payment/review steps, validated full address editor, saved-address selection, address summary, standard/express demo delivery, COD and total footer. Saved valid delivery starts at Payment. |
| 09 Order Confirmation | screens/order_confirmation_screen.dart | Check emblem, order summary grid, total, QR explanation, tracking and continue-shopping actions. |
| 10 My Orders | screens/order_history_screen.dart | Active/completed/cancelled/all tabs and order cards with status, item thumbnails, total and tracking/details links. |
| 11 QR Scanner | screens/qr_scanner_screen.dart | Dark existing-ink scanner interface, corner brackets/scan line, flash feedback, sample gallery and manual-code bottom sheets, history link. Camera is not connected. |
| 12 Verification Result | screens/verification_result_screen.dart | Status panel, matching product link, record table, explanation/report link and Scan Another. Handles sample match, unknown, revoked and unavailable states. |
| 13 Profile | screens/profile_screen.dart | Avatar/name/email/edit card, three statistics, grouped account menus, support/admin preview links, logout and customer navigation. |
| 14 Settings | screens/settings_screen.dart | Grouped appearance, notification and data cards. Light remains the only supported theme. Session toggles, search-history clear, addresses and inbox links work. |
| 15 Forgot Password | screens/forgot_password_screen.dart | Lock emblem, heading/instructions, email form, reset preview panel and back/resend controls. No email is sent. |
| 16 Filter & Sort | screens/filter_sort_screen.dart | Modal sheet with reset, sort/category/size chips, price slider/end-point displays and actual result-count Apply action. Closing cancels unapplied selections. |
| 17 Favorites | screens/wishlist_screen.dart | Vertical image/name/variant/price cards, hearts, Move to Cart and Move All. A size-selection sheet is required before moving; stock checks still apply. |
| 18 Order Tracking | screens/order_tracking_screen.dart | Dark status banner, five-stage vertical timeline, delivery card, Help and QR actions. No invented dispatch timestamps or courier connection. |
| 19 Edit Profile | screens/edit_profile_screen.dart | Avatar with photo action, sample-photo picker/camera feedback/remove, profile fields and sticky Save. Uses bundled images rather than claiming an upload. |
| 20 Notifications | screens/notifications_screen.dart | Read-all action, All/Orders/Offers/Unread chips, date labels and icon/text rows. Reads and related-screen navigation update the shared session. |
| 21 Offline & Sync | screens/offline_sync_screen.dart | Connection-state banner, sample queue/retry, session product grid and conflict explanation sheet. Explicit simulation; no network changes, disk cache or automatic uploads. |
| A1 Admin Dashboard | screens/admin_dashboard_screen.dart | Preview badge, four computed metric cards, native-widget weekly order chart, needs-action links and admin navigation. Values come from the session, not invented sales. |
| A2 Admin Products | screens/admin_products_screen.dart | Search by name/ID, All/Low Stock/Hidden filters, thumbnail rows, edit/delete confirmation and floating Add action. |
| A3 Add Edit Product | screens/admin_product_editor_screen.dart | Cover-photo selection, name/category/price/stock/size/color/description fields, visibility switch, demo ID panel and sticky save/delete. Local validation and shared-catalog updates work. |
| A4 Admin Orders | screens/admin_orders_screen.dart | Status chips, expandable order cards, item summary, status selector, optional local customer notice and save. Customer screens have no status mutation controls. |

## Shared components and state

- `widgets/reference_ui.dart`: theme-based app bars, labels, Material panels, safe-area action footers and feedback. Material panels preserve ListTile ink surfaces.
- `widgets/customer_navigation.dart`: Home, Shop, centered QR, Orders and Profile. Home is a named route so returning to it retains its store and cart.
- `widgets/admin_navigation.dart`: dashboard/products/orders/account. Admin is an explicitly labelled local frontend demonstration, not an authorization mechanism.
- `widgets/product_card.dart` and `shopping_ui.dart`: reusable asset-backed cards, product grids, quantity picker and scrollable/constrained bodies.
- `data/demo_store.dart`: existing shopping state plus local admin catalog mutations, editable stock/sizes, hidden products, sample profile photo, preferences and offline preview state. Products are exposed through unmodifiable lists.
- `data/demo_order.dart`: existing immutable order/item/address snapshots. Changes to products or cart never rewrite past order item names/prices.

Cart additions resolve the current catalog product, so a stale detail screen cannot bypass an admin-edited stock limit or add a hidden/deleted product. Editing a product removes its stale cart quote; deleting also removes its favorite entry. This is a conservative local conflict behavior. Historical orders remain unchanged.

Standard delivery remains Rs 250 below Rs 10,000 and free at/above the threshold. Express is an explicit **demo** option adding Rs 250 to that standard quote. Checkout totals and the saved order shipping fee use the same choice. No payment is collected and no order is transmitted.

## Deliberate adaptations

- Reference colors are substituted with existing theme tokens. All previous brand fonts and global styling remain intact.
- Existing seven products and asset photos replace the reference image placeholders. Only the represented color and available sample image are offered per product. Admin uses a bundled sample-image picker; real camera, gallery uploads and multiple-image storage remain future integrations.
- Categories come from the actual Women/Men/Kids sample catalog. Newest groups products tagged NEW; it is not a server-createdAt sort. A fully open upper price bound includes future higher-priced preview products.
- Reference claims such as QR verified, real shipments, saved-on-device and automatic sync are replaced with truthful frontend-preview labels.
- The latest request explicitly supplies the Filter & Sort design; this restores a full filter sheet despite an earlier request to remove the old Price Range control.
- Dark/System appearance choices are shown disabled to preserve the existing light-only theme. No unrequested global theme correction was necessary.
- Buttons for unavailable external actions provide clear feedback. Promo Apply never invents a discount; card payment never reports a charge; QR ID copy does not mint a trusted token.
- Search and categories use Shop. Photo zoom, size guidance, address management, order summaries and verification history use widgets/store_dialogs.dart. Dedicated Collections, Help, Contact and About pages were removed. There are no extra page routes for these actions.

## Tests and visual review

`test/widget_test.dart` covers all 25 layouts at widths 390, 320 (1.3 text scale) and 800, including scrolling and layout-exception checks. Fonts and bundled images are loaded before captures. Captures are written to `build/reference-redesign/output/` when CAPTURE_UI is enabled. These images were visually reviewed against the supplied layouts, including banner proportions, forms, cards, navigation, timeline, scanner and admin forms. They are comparison artifacts, not golden assertions or a claim of exact pixel equality.

The six test suites also cover form validation, signup agreement/confirmation, profile editing, filter/search results, variant stock, cart arithmetic, checkout steps, COD order snapshots, order navigation, fixture-only QR verification, history limits, inbox read/navigation, saved addresses, simulation queue behavior and local admin mutations. `integration_test/reference_smoke_test.dart` opens and scrolls each reference layout on Android; it does not test Firebase/network services.

Commands:

```powershell
flutter pub get
dart format lib test integration_test
flutter analyze
flutter test
flutter test --dart-define=CAPTURE_UI=true
flutter test integration_test/reference_smoke_test.dart -d emulator-5554
flutter run -d emulator-5554
```

Verification results and any Android limitations are recorded in README.md after checks complete. Desktop test logs/captures are under `build/reference-redesign/` and may be removed by flutter clean.

## Demonstration path

Get Started → Login with sample details or Continue as Guest → Shop → Filters → product → choose size → Add to Bag → checkout → enter/save delivery → select demo delivery → Review → Place Demo Order → track/history. From Profile, explore favorites, saved addresses, settings/inbox, QR history and Admin Frontend Preview. In admin, edit a sample product or update a demo order; return through Account to see the same session.

## Backend boundary

Real authentication, Firestore/Storage security, server-validated orders/stock, FCM, REST, durable storage/synchronization, camera scanning, trusted QR records and blockchain remain a separate integration phase. Admin production access must use backend-controlled authorization (for example Firebase custom claims), not a frontend role field. Orders/payments must not be blindly replayed after reconnecting. No credentials, private keys, Firebase project IDs or blockchain contracts were invented.

The earlier Word guide documents the previous frontend. This file is the current supplement for the PNG redesign and new screens.