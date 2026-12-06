# ANDAZ: Test Report

Device / emulator: ____________________  Android version: ______  Build: `app-release.apk` v1.0.0
Tester: ____________________  Date: ____________

How to use: run each case on a real phone (camera and notifications need one), tick **Pass** or
**Fail**, and write what happened in *Notes*. Record the results of the automated tests at the end.

## 1. Manual test cases

| # | Feature | Steps | Expected result | Pass / Fail | Notes |
|---|---|---|---|---|---|
| A1 | Sign up | Sign up with a new e-mail, password of 8+ characters, matching confirmation | Account created, Home opens | ☐ / ☐ | |
| A2 | Sign-up validation | Bad e-mail, short password, mismatched confirmation | Field errors shown, nothing submitted | ☐ / ☐ | |
| A3 | Duplicate e-mail | Sign up again with the same e-mail | "An account already exists…" | ☐ / ☐ | |
| A4 | Login errors | Wrong password | "Email or password is incorrect." | ☐ / ☐ | |
| A5 | Forgot password | Enter a registered e-mail | Confirmation shown, reset e-mail received | ☐ / ☐ | |
| A6 | Session | Close the app completely and reopen it | Still signed in (auto-login) | ☐ / ☐ | |
| A7 | Logout | Profile, then Logout | Login screen shown | ☐ / ☐ | |
| D1 | Catalog (read) | Open Shop | Products from Firestore shown in a grid | ☐ / ☐ | |
| D2 | Add product (admin) | Admin: Products, Add, choose a photo, fill in, Save | Product in Firestore, image in Supabase, shown to customers | ☐ / ☐ | |
| D3 | Edit product (admin) | Change price and stock | Updated immediately for admin and customer | ☐ / ☐ | |
| D4 | Delete product (admin) | Delete, then confirm in the dialog | Removed; image cleaned up | ☐ / ☐ | |
| D5 | Bag | Add an item, change quantity, remove it | Totals update; bag kept after restart | ☐ / ☐ | |
| D6 | Checkout | Check out with valid delivery details | Order Placed screen; order in Firestore `orders`; stock reduced | ☐ / ☐ | |
| D7 | Admin sees order | Admin: Orders | Customer's order listed | ☐ / ☐ | |
| D8 | Status update | Admin sets Shipped | Customer's My Orders shows Shipped; phone notification shown | ☐ / ☐ | |
| D9 | Cancel restock | Admin sets Cancelled | Product stock goes back up | ☐ / ☐ | |
| O1 | Offline banner | Turn on airplane mode | "You're offline…" bar on every screen | ☐ / ☐ | |
| O2 | Offline bag | Offline: add to bag and favourites, then reconnect | Changes synced to Firestore | ☐ / ☐ | |
| O3 | Sync screen | Settings, then Offline & sync, then Retry sync | Status shows Online / Up to date | ☐ / ☐ | |
| R1 | REST API | Open a product | "≈ $… · live rate" appears after a short loading indicator | ☐ / ☐ | |
| R2 | API error | Airplane mode, open a product that hasn't been viewed yet | "USD rate unavailable" with Retry; no crash | ☐ / ☐ | |
| R3 | Currency setting | Settings, then *Show prices also in*, then GBP | Prices show in £ | ☐ / ☐ | |
| M1 | Profile photo (camera) | Edit profile, Camera, take a photo, Save | Photo uploaded and shown after restart | ☐ / ☐ | |
| M2 | Profile photo (gallery) | Edit profile, Gallery | Photo shown and saved | ☐ / ☐ | |
| M3 | Full-screen photo | Product, tap the photo | Full-screen viewer, pinch to zoom | ☐ / ☐ | |
| S1 | Search | Type part of a product name | Results update as you type; clear button works | ☐ / ☐ | |
| S2 | Filters and sort | Category + price range + sort by price | Correct results, filter count shown, reset works | ☐ / ☐ | |
| Q1 | QR tag | Admin: open a product | QR tag shown | ☐ / ☐ | |
| Q2 | Scan genuine tag | Customer: Verify tab, scan the tag | "Authentic ANDAZ product" with product details | ☐ / ☐ | |
| Q3 | Scan other QR | Scan any non-ANDAZ QR code | "No match found" | ☐ / ☐ | |
| Q4 | Hidden product | Admin hides the product, then scan its tag again | "No longer listed" | ☐ / ☐ | |
| Q5 | Gallery QR | Verify, From gallery, pick a screenshot of a tag | Result shown | ☐ / ☐ | |
| N1 | Permission | Turn on Push notifications in Settings | Android asks for permission | ☐ / ☐ | |
| N2 | Offer push | Firebase Console, Messaging, topic `offers` | Notification received; tapping it opens the app | ☐ / ☐ | |
| N3 | Notification tap | Tap an order-status notification | That order's tracking screen opens | ☐ / ☐ | |
| T1 | Theme | Settings, then Dark | Whole app turns dark; still dark after restart | ☐ / ☐ | |
| T2 | Text size | Settings, then Large | Text larger everywhere, no overflow; kept after restart | ☐ / ☐ | |
| T3 | Notification switches | Turn Offers off and restart | Still off | ☐ / ☐ | |
| U1 | Rotation | Rotate on Home, Shop, Product and Checkout | No overflow errors | ☐ / ☐ | |
| U2 | Back button | Android back on nested screens | Returns to the previous screen | ☐ / ☐ | |

## 2. Automated tests

Run: `flutter test` → result: ______ passed / ______ failed

| Test file | What it covers |
|---|---|
| frontend_auth_test.dart | Login, sign-up, reset, error messages, routing |
| product_repository_test.dart | Product schema, live catalog, admin/customer access |
| shopping_persistence_test.dart | Offline outbox, restart restore, per-account cache |
| order_repository_test.dart | Order mapping, ID format, stock reservations, retry, status notices |
| currency_service_test.dart | REST API: parsing, cache, 404, 5xx retry, timeout, offline, bad JSON |
| qr_verification_test.dart | QR tag format, verification against the catalog |
| dark_mode_test.dart | Theme switching, dark rendering, text size |
| widget_test.dart, responsive_refinement_test.dart | Every screen at 320/390/800 px with no overflow |
| other *_flow_test.dart | Shopping, checkout, discovery, extras, dialogs |

## 3. Bugs found and fixed

| Bug | Cause | Fix |
|---|---|---|
| Customer orders never reached the admin | Orders were held in memory only, and refused writes were silent | Orders saved in Firestore with rules; refused saves show a Retry banner |
| Release APK could not connect | INTERNET permission only in debug manifest | Added to the main manifest |
| Garbled "Ã‚Â·" characters in 6 places | Double-encoded text | Replaced with the correct characters |
| Full-screen photo blank for uploaded products | Viewer loaded only bundled assets | Viewer uses cached network or asset image |
| Profile and settings lost on restart | Kept in memory only | Firestore profile + shared_preferences settings |
| Stock not reduced by orders | No stock update | Atomic order + stock write, checked by rules |
