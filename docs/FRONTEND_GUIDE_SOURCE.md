# ANDAZ Frontend Working Guide
Complete frontend reference for the ANDAZ university Flutter project. This guide explains what the customer sees, how each screen works, how the files are linked, how shared session state moves through the app, and what changed from the original three-screen project.

Prepared on 16 November 2026 for project demonstration, maintenance and viva preparation. The working directory is E:/andaz_store.

What is complete

The frontend contains 30 customer screens, seven bundled sample products, consistent styling and connected demo shopping, address, notification and QR journeys. Forms, local validation, navigation and calculations run in Flutter.

What the word demo means

The application is not a live store. There is no Firebase authentication, database, local database, REST service, FCM delivery, camera scanning, real payment or blockchain contract. Demo state lives only in memory and is reset when Home is removed or the app restarts. Sample images and sample size measurements must not be represented as actual inventory specifications.

How to use this guide

Read the architecture and state chapters first, then the individual screen descriptions. Each screen entry identifies its file, purpose, visible behavior, navigation links, important implementation choices and limits. The later chapters cover reusable widgets, changes, checks and a practical demonstration script.

Reading map

Pages 2 to 6 explain architecture, routes and shared state. Pages 7 to 21 describe all 30 screens, two per page. Page 22 explains widgets and assets. Page 23 covers validation and testing. Page 24 records changes. Page 25 gives setup, demonstration and viva notes.

Core principle

One Home-owned DemoStore is passed to shopping destinations. A store mutation calls notifyListeners(); listening screens rebuild, so the bag, wishlist, profile, orders, addresses and notification counts stay consistent without a backend.

# Architecture and File Organization
Application entry

lib/main.dart is the standard Flutter launch target. It imports splash_screen.dart as app and calls app.main(). The second main() calls runApp(const AndazApp()). AndazApp builds MaterialApp with the ANDAZ theme, disabled debug banner and SplashScreen as home. This preserves the existing file arrangement while keeping flutter run functional.

lib/main.dart
  -> lib/splash_screen.dart
       -> AndazApp -> MaterialApp -> SplashScreen
            -> LoginScreen -> HomeScreen -> DemoStore

Folders

lib/screens contains 29 screen files. SplashScreen is in lib/splash_screen.dart, giving 30 screens in total. lib/data contains demo_store.dart, demo_order.dart and demo_extras.dart. lib/widgets contains five reusable presentation files. assets contains seven fashion images, two fonts, their license texts and image-generation notes.

Separation of responsibilities

Screen files own presentation and route-local interaction state. Data files define the sample catalog and session models. Widget files hold the brand theme and reusable cards, grids, form-adjacent controls and order summaries. main.dart is a launcher rather than the location of all application logic.

Why there is no Provider dependency

The project uses Flutter's built-in ChangeNotifier, ListenableBuilder, setState and constructor arguments. DemoStore extends ChangeNotifier. This is sufficient for a finite frontend demonstration and avoids introducing competing state-management packages. pubspec.yaml uses Flutter and Cupertino Icons, with Flutter Test and Flutter Lints for development.

Reading an import

import '../data/demo_store.dart';
import '../widgets/shopping_ui.dart';
import 'product_details_screen.dart';

Relative imports resolve from the current file. ../data moves one directory up from screens and into data. Importing a screen makes its class available; the actual connection is made when a button builds that screen and passes the required product, store or order.

# Navigation and Shared Session Lifetime
Main customer route

Splash -> Login or Sign Up -> Home
Home -> Shop or Search -> Product Details
Product Details -> Cart -> Checkout -> Confirmation
Confirmation -> Order Details -> Order Tracking
Profile -> Order History -> Order Details

Other routes

Home -> Categories -> Shop filtered by category
Home -> Collections -> Shop filtered by product IDs
Home -> Wishlist -> Product Details
Home -> Notifications -> Shop or Settings or Order Details
Home -> QR Preview -> Verification Result
Profile -> Edit Profile or Saved Addresses or Settings
Profile -> Help -> Contact Preview or About
QR Preview or Profile -> Verification History -> Result

How route calls work

openScreen() in shopping_ui.dart wraps Navigator.push with MaterialPageRoute. It adds a destination above the current screen, preserving the caller so Back can return to it. Most shopping destinations use this helper.

Login uses pushReplacement: Login is removed and Home becomes the next shopping route. Sign Up uses pushAndRemoveUntil while keeping the first route. Checkout replaces itself with Confirmation after the order is saved, so Back cannot return to a submitted checkout form.

Checkout awaits Navigator.push<DemoDeliveryAddress>() when choosing an address. Use this address pops the picker with a typed delivery result. Checkout copies that result into its controllers and refreshes the province field.

Session ownership

Home creates and disposes DemoStore. Destinations receive the same reference instead of constructing independent stores. Leave preview uses pushAndRemoveUntil to return to Login and remove the shopping routes. The next login creates a new Home and a fresh store.

Important maintenance rule

Do not replace or remove the Home owner while retaining a child route that still uses its store. The confirmation Continue shopping action replaces the confirmation route, not Home. Bottom navigation currently pushes destinations; it does not maintain separate tab stacks.

# Catalog Models and Shopping Calculations
DemoProduct

DemoProduct in demo_store.dart stores id, name, integer amount, category, image path, display tag, color and description. price delegates to formatPrice(). sizes returns XS through XL for adults and 4-5Y through 10-11Y for kids. stock is an illustrative cap of eight for each sample product.

Product | Category | PKR
Ivory Chikankari Kurta | Women | 6,450
Emerald Lawn 3-Piece | Women | 8,900
Rose Embroidered 3-Piece | Women | 7,950
Classic Ivory Kurta Pajama | Men | 5,450
Navy Textured Shalwar Kameez | Men | 6,950
Boys Sage Kurta Set | Kids | 3,250
Girls Blush Embroidered Set | Kids | 3,850
DemoCartItem

A cart line contains a product, selected size and mutable quantity. Its key combines product.id and size. Its total is unit amount multiplied by quantity. The one represented color is read from the product. Different sizes form separate cart lines.

Money arithmetic

line total = unit price * quantity
subtotal = sum of all line totals
shipping = 0 when bag empty or subtotal >= 10000
shipping = 250 otherwise
total = subtotal + shipping

Integer rupees avoid rounding surprises in this sample catalog. formatPrice() inserts grouping commas and the Rs prefix. The free-delivery threshold and Rs 250 fee are demo constants, not a real published store policy.

Shared state and derived values

DemoStore owns private collections and returns unmodifiable list views. favourites is derived from product IDs in a Set; itemCount, subtotal, shipping, total and unreadNotices are getters. Changes to the bag or saved set notify all listening screens.

# DemoStore Methods for Shopping and Personal Details
Bag and favourite methods

toggleFavourite(id) adds or removes an ID and calls notifyListeners(). isFavourite(id) supports consistent heart icons across cards, details and wishlist.

addToCart(product, size, quantity) rejects an unsupported size or invalid quantity. It sums all existing sizes for that product before enforcing the cap of eight. A matching product-and-size line is incremented; otherwise a new DemoCartItem is inserted. The boolean return tells Product Details whether to show success or a stock-limit message.

changeQuantity(key, quantity) finds the line, rejects values below one and rejects a product-wide quantity above the cap. canIncrease(item) disables the plus action at that cap. removeFromCart(key) removes a line and recalculates derived totals through getters.

Profile

displayName, email, phone and address hold sample profile values. updateProfile() replaces them and notifies listeners. Login passes the typed email to Home; Sign Up also passes the typed name. The address string is an optional profile note, separate from structured Saved Addresses.

Saved addresses

saveAddress(delivery, id, label, makeDefault) validates the immutable delivery object. With no ID it creates a new monotonically numbered address; with an existing ID it replaces that entry. A missing supplied ID is rejected. The first address automatically becomes default.

setDefaultAddress(id) accepts only a known ID. deleteAddress(id) removes the entry; deleting the default selects the first remaining address or clears the default when none remain. defaultDelivery resolves the current default object for Checkout.

Search and QR history

rememberSearch(value) trims the term, rejects empty or overlong input, deduplicates case-insensitively, places it first and retains eight entries. removeSearch(term) removes a recent term. clearVerificationHistory() clears only session QR results.

ChangeNotifier

notifyListeners() is the link between mutations and UI rebuilds. ListenableBuilder subscribes and unsubscribes through its own lifecycle. Local text edits, size choices and modal drafts use setState because they are not shared session facts.

# Order Notification and Verification Data
Order and delivery types

demo_order.dart defines DemoDeliveryAddress, DemoOrderItem, DemoOrder and DemoOrderStatus. Delivery stores name, email, phone, street, city, province and optional postal code. isValid checks the required data and Pakistani mobile format. formatted joins the address for display. Form widgets additionally validate optional postal-code input.

DemoOrderItem.fromCart() copies product ID, name, image, color, size, unit price and quantity. DemoOrder uses an unmodifiable list of these immutable snapshots and stores delivery, date, shipping fee and final status. Its subtotal, total and itemCount are derived from the snapshots. orderDate() formats dates using month abbreviations.

Creating an order

createDemoOrder(delivery) rejects an empty bag or invalid delivery. It creates the next DEMO-0001-style ID, copies the cart, preserves the quoted fee, records the current device date, appends the order, remembers delivery, clears the bag and notifies listeners. It optionally inserts a demo order notification. Repeating checkout after the bag clears cannot create an identical second order.

Statuses

The enum supports Pending, Confirmed, Shipped, Delivered and Cancelled. createDemoOrder() creates Pending. There is no customer-facing mutation method for privileged fulfillment statuses. Tracking reads the status already attached to the order.

Other session models

demo_extras.dart defines SavedDemoAddress, DemoNoticeType, DemoNotice, DemoVerificationStatus and DemoVerification. Notifications have a type, related entity ID, timestamp and read flag. markNoticeRead() and markAllNoticesRead() update that flag. setOrderUpdates() controls whether checkout adds a sample notice; setNotifications() stores the collection-update preference.

QR fixtures

ANDAZ-DEMO-IVORY       -> sampleMatch, product ivory
ANDAZ-DEMO-REVOKED     -> revoked, product emerald
ANDAZ-DEMO-UNAVAILABLE -> unavailable
Any other text        -> invalid

previewVerification() normalizes sample input, selects only these fixture outcomes and stores at most twenty checks. verificationLabel() maps enums to safe UI labels. Unknown QR text cannot assert a trusted product or authenticity status.

# Screen Reference 1 to 2
1 Splash

lib/splash_screen.dart
Class SplashScreen

Purpose Introduces ANDAZ Store and starts the customer journey.

What it does A scalable gold A monogram and store wordmark replace the earlier clothing photograph. The cream layout has an introductory line and Get Started button; it scrolls when a smaller display or larger text needs more space.

File and navigation links main.dart calls app.main() in this file. AndazApp creates MaterialApp, applies andazTheme(), and shows SplashScreen. Get Started pushes LoginScreen.

How it works AndazApp and SplashScreen are StatelessWidgets. _StoreEmblem draws its mark with Flutter containers, borders, a letter and an icon, so it stays sharp without a raster logo.

Frontend boundary This is a branded introduction, not a timed authentication or server-loading check.

1 Splash

lib/splash_screen.dart
Class SplashScreen

Purpose Introduces ANDAZ Store and starts the customer journey.

What it does A scalable gold A monogram and store wordmark replace the earlier clothing photograph. The cream layout has an introductory line and Get Started button; it scrolls when a smaller display or larger text needs more space.

File and navigation links main.dart calls app.main() in this file. AndazApp creates MaterialApp, applies andazTheme(), and shows SplashScreen. Get Started pushes LoginScreen.

How it works AndazApp and SplashScreen are StatelessWidgets. _StoreEmblem draws its mark with Flutter containers, borders, a letter and an icon, so it stays sharp without a raster logo.

Frontend boundary This is a branded introduction, not a timed authentication or server-loading check.

2 Login

lib/screens/login_screen.dart
Class LoginScreen

Purpose Provides the entry form for the frontend shopping session.

What it does The form validates email syntax and a nonempty password. The eye icon changes password visibility. Login clears the password field, opens Home, and passes the typed email to the demo profile. Links open Sign Up and Forgot Password.

File and navigation links Splash opens Login with Navigator.push. Login uses pushReplacement for Home. Sign Up is pushed above Login; Forgot Password receives the current email as initialEmail.

How it works _LoginScreenState owns emailController, passwordController, _formKey and _hidePassword. login() validates, dismisses the keyboard and navigates. dispose() releases the controllers.

Frontend boundary Any valid-format email and nonempty sample password can enter. No Firebase authentication, account lookup, token or password storage exists.

# Screen Reference 3 to 4
3 Sign Up

lib/screens/sign_up_screen.dart
Class SignUpScreen

Purpose Demonstrates the registration journey and personalizes a new demo session.

What it does The screen collects full name, email, password and confirmation. It checks the name, email format, at least eight trimmed password characters, and exact password matching. Each password field has its own visibility toggle.

File and navigation links Login opens SignUpScreen. _submit() opens Home with displayName and email and removes intermediate auth routes while keeping the first route. The Login link returns to the previous Login screen.

How it works _SignUpScreenState owns four controllers and two visibility booleans. _submit() validates and clears both password fields; _login() handles returning to Login. All controllers are disposed.

Frontend boundary The screen explicitly states that no account is created. Passwords are not retained in DemoStore or transmitted.

3 Sign Up

lib/screens/sign_up_screen.dart
Class SignUpScreen

Purpose Demonstrates the registration journey and personalizes a new demo session.

What it does The screen collects full name, email, password and confirmation. It checks the name, email format, at least eight trimmed password characters, and exact password matching. Each password field has its own visibility toggle.

File and navigation links Login opens SignUpScreen. _submit() opens Home with displayName and email and removes intermediate auth routes while keeping the first route. The Login link returns to the previous Login screen.

How it works _SignUpScreenState owns four controllers and two visibility booleans. _submit() validates and clears both password fields; _login() handles returning to Login. All controllers are disposed.

Frontend boundary The screen explicitly states that no account is created. Passwords are not retained in DemoStore or transmitted.

2 Login

lib/screens/login_screen.dart
Class LoginScreen

Purpose Provides the entry form for the frontend shopping session.

What it does The form validates email syntax and a nonempty password. The eye icon changes password visibility. Login clears the password field, opens Home, and passes the typed email to the demo profile. Links open Sign Up and Forgot Password.

File and navigation links Splash opens Login with Navigator.push. Login uses pushReplacement for Home. Sign Up is pushed above Login; Forgot Password receives the current email as initialEmail.

How it works _LoginScreenState owns emailController, passwordController, _formKey and _hidePassword. login() validates, dismisses the keyboard and navigates. dispose() releases the controllers.

Frontend boundary Any valid-format email and nonempty sample password can enter. No Firebase authentication, account lookup, token or password storage exists.

# Screen Reference 5 to 6
5 Home

lib/screens/home_screen.dart
Class HomeScreen

Purpose Acts as the main navigation hub and owner of the shared shopping session.

What it does Home shows branding, greeting, inline search, a collection banner, category chips, new arrivals, favourites, notification count and shopping-bag access. Additional links open dedicated Search, Categories, Collections and QR Preview. Bottom destinations open Shop, Saved, Bag and Profile.

File and navigation links Login or Sign Up creates Home. Home creates one DemoStore and passes that same object to destination constructors. Back from a pushed destination returns to the existing Home state.

How it works _HomeScreenState owns _store, _searchController, _category and _search. ListenableBuilder rebuilds the page after store notifications; setState handles local search/category changes. dispose() ends this session.

Frontend boundary Bottom destinations push routes rather than create a persistent tab shell. Leaving preview removes Home and its in-memory store. No remote catalog or login guard is involved.

5 Home

lib/screens/home_screen.dart
Class HomeScreen

Purpose Acts as the main navigation hub and owner of the shared shopping session.

What it does Home shows branding, greeting, inline search, a collection banner, category chips, new arrivals, favourites, notification count and shopping-bag access. Additional links open dedicated Search, Categories, Collections and QR Preview. Bottom destinations open Shop, Saved, Bag and Profile.

File and navigation links Login or Sign Up creates Home. Home creates one DemoStore and passes that same object to destination constructors. Back from a pushed destination returns to the existing Home state.

How it works _HomeScreenState owns _store, _searchController, _category and _search. ListenableBuilder rebuilds the page after store notifications; setState handles local search/category changes. dispose() ends this session.

Frontend boundary Bottom destinations push routes rather than create a persistent tab shell. Leaving preview removes Home and its in-memory store. No remote catalog or login guard is involved.

2 Login

lib/screens/login_screen.dart
Class LoginScreen

Purpose Provides the entry form for the frontend shopping session.

What it does The form validates email syntax and a nonempty password. The eye icon changes password visibility. Login clears the password field, opens Home, and passes the typed email to the demo profile. Links open Sign Up and Forgot Password.

File and navigation links Splash opens Login with Navigator.push. Login uses pushReplacement for Home. Sign Up is pushed above Login; Forgot Password receives the current email as initialEmail.

How it works _LoginScreenState owns emailController, passwordController, _formKey and _hidePassword. login() validates, dismisses the keyboard and navigates. dispose() releases the controllers.

Frontend boundary Any valid-format email and nonempty sample password can enter. No Firebase authentication, account lookup, token or password storage exists.

# Screen Reference 7 to 8
7 Search

lib/screens/search_screen.dart
Class SearchScreen

Purpose Provides a dedicated product and category search experience.

What it does Typing filters names and categories live. Popular terms include Women, Men, Kids and Kurta. Submitted or suggested terms are stored as recent searches; chips rerun or remove a search. Clear search restores suggestions.

File and navigation links The search icon inside Home's search field opens SearchScreen with the current query. ProductGrid in the results opens Product Details and shares favourites through the same DemoStore.

How it works _SearchScreenState owns _query. _search() calls rememberSearch() and updates local text. DemoStore deduplicates recent terms case-insensitively and keeps at most eight.

Frontend boundary Recent searches disappear with the session. Typing alone filters results; a submitted or suggested term is what enters recent history.

7 Search

lib/screens/search_screen.dart
Class SearchScreen

Purpose Provides a dedicated product and category search experience.

What it does Typing filters names and categories live. Popular terms include Women, Men, Kids and Kurta. Submitted or suggested terms are stored as recent searches; chips rerun or remove a search. Clear search restores suggestions.

File and navigation links The search icon inside Home's search field opens SearchScreen with the current query. ProductGrid in the results opens Product Details and shares favourites through the same DemoStore.

How it works _SearchScreenState owns _query. _search() calls rememberSearch() and updates local text. DemoStore deduplicates recent terms case-insensitively and keeps at most eight.

Frontend boundary Recent searches disappear with the session. Typing alone filters results; a submitted or suggested term is what enters recent history.

2 Login

lib/screens/login_screen.dart
Class LoginScreen

Purpose Provides the entry form for the frontend shopping session.

What it does The form validates email syntax and a nonempty password. The eye icon changes password visibility. Login clears the password field, opens Home, and passes the typed email to the demo profile. Links open Sign Up and Forgot Password.

File and navigation links Splash opens Login with Navigator.push. Login uses pushReplacement for Home. Sign Up is pushed above Login; Forgot Password receives the current email as initialEmail.

How it works _LoginScreenState owns emailController, passwordController, _formKey and _hidePassword. login() validates, dismisses the keyboard and navigates. dispose() releases the controllers.

Frontend boundary Any valid-format email and nonempty sample password can enter. No Firebase authentication, account lookup, token or password storage exists.

# Screen Reference 9 to 10
9 Collections

lib/screens/collections_screen.dart
Class CollectionsScreen

Purpose Presents editorial selections spanning the existing catalog.

What it does The embroidered edit contains the three womenswear samples. Everyday classics contains Ivory Chikankari Kurta and both menswear styles. Little celebrations contains the two kids styles.

File and navigation links Home's Explore collections action opens CollectionsScreen. Cards open ShopScreen with collectionTitle and a set of productIds. Shop retains this subset while search and price filters change; Browse all styles removes it.

How it works demoCollections is a constant list of named records with title, subtitle, image and product IDs. Counts are derived from products that actually match those IDs.

Frontend boundary These are curated demo selections, not server-managed campaigns or new stock records.

9 Collections

lib/screens/collections_screen.dart
Class CollectionsScreen

Purpose Presents editorial selections spanning the existing catalog.

What it does The embroidered edit contains the three womenswear samples. Everyday classics contains Ivory Chikankari Kurta and both menswear styles. Little celebrations contains the two kids styles.

File and navigation links Home's Explore collections action opens CollectionsScreen. Cards open ShopScreen with collectionTitle and a set of productIds. Shop retains this subset while search and price filters change; Browse all styles removes it.

How it works demoCollections is a constant list of named records with title, subtitle, image and product IDs. Counts are derived from products that actually match those IDs.

Frontend boundary These are curated demo selections, not server-managed campaigns or new stock records.

2 Login

lib/screens/login_screen.dart
Class LoginScreen

Purpose Provides the entry form for the frontend shopping session.

What it does The form validates email syntax and a nonempty password. The eye icon changes password visibility. Login clears the password field, opens Home, and passes the typed email to the demo profile. Links open Sign Up and Forgot Password.

File and navigation links Splash opens Login with Navigator.push. Login uses pushReplacement for Home. Sign Up is pushed above Login; Forgot Password receives the current email as initialEmail.

How it works _LoginScreenState owns emailController, passwordController, _formKey and _hidePassword. login() validates, dismisses the keyboard and navigates. dispose() releases the controllers.

Frontend boundary Any valid-format email and nonempty sample password can enter. No Firebase authentication, account lookup, token or password storage exists.

# Screen Reference 11 to 12
11 Product Gallery

lib/screens/product_gallery_screen.dart
Class ProductGalleryScreen

Purpose Provides a focused, zoomable view of the product photo.

What it does The photo is fitted inside a dark background with the product name. InteractiveViewer permits pinch zoom up to four times; Reset zoom restores the original transform. A photo error shows an unavailable state.

File and navigation links Tapping the product photo in Product Details pushes ProductGalleryScreen(product). Back returns to the same details screen with its size and quantity selections intact.

How it works _ProductGalleryScreenState owns a TransformationController and disposes it when the route closes. The image uses BoxFit.contain, unlike thumbnail crop views.

Frontend boundary There is one genuine sample asset per product. The interface states 1 of 1 rather than fabricating extra angles or images.

11 Product Gallery

lib/screens/product_gallery_screen.dart
Class ProductGalleryScreen

Purpose Provides a focused, zoomable view of the product photo.

What it does The photo is fitted inside a dark background with the product name. InteractiveViewer permits pinch zoom up to four times; Reset zoom restores the original transform. A photo error shows an unavailable state.

File and navigation links Tapping the product photo in Product Details pushes ProductGalleryScreen(product). Back returns to the same details screen with its size and quantity selections intact.

How it works _ProductGalleryScreenState owns a TransformationController and disposes it when the route closes. The image uses BoxFit.contain, unlike thumbnail crop views.

Frontend boundary There is one genuine sample asset per product. The interface states 1 of 1 rather than fabricating extra angles or images.

2 Login

lib/screens/login_screen.dart
Class LoginScreen

Purpose Provides the entry form for the frontend shopping session.

What it does The form validates email syntax and a nonempty password. The eye icon changes password visibility. Login clears the password field, opens Home, and passes the typed email to the demo profile. Links open Sign Up and Forgot Password.

File and navigation links Splash opens Login with Navigator.push. Login uses pushReplacement for Home. Sign Up is pushed above Login; Forgot Password receives the current email as initialEmail.

How it works _LoginScreenState owns emailController, passwordController, _formKey and _hidePassword. login() validates, dismisses the keyboard and navigates. dispose() releases the controllers.

Frontend boundary Any valid-format email and nonempty sample password can enter. No Firebase authentication, account lookup, token or password storage exists.

# Screen Reference 13 to 14
13 Wishlist

lib/screens/wishlist_screen.dart
Class WishlistScreen

Purpose Collects the styles marked with a heart during the current session.

What it does A saved-product count and ProductGrid show shared favourites. The heart removes an item instantly, and tapping its card opens details. The empty state opens Shop for inspiration.

File and navigation links Home's Saved destination and Profile's My wishlist action open WishlistScreen(store). It receives the same store as Home and Product Details.

How it works WishlistScreen is a StatelessWidget wrapped in ListenableBuilder. store.favourites derives products whose IDs appear in the store's favourite set.

Frontend boundary There is no user account synchronization or disk persistence. Saving a style does not reserve stock or add it to the bag.

13 Wishlist

lib/screens/wishlist_screen.dart
Class WishlistScreen

Purpose Collects the styles marked with a heart during the current session.

What it does A saved-product count and ProductGrid show shared favourites. The heart removes an item instantly, and tapping its card opens details. The empty state opens Shop for inspiration.

File and navigation links Home's Saved destination and Profile's My wishlist action open WishlistScreen(store). It receives the same store as Home and Product Details.

How it works WishlistScreen is a StatelessWidget wrapped in ListenableBuilder. store.favourites derives products whose IDs appear in the store's favourite set.

Frontend boundary There is no user account synchronization or disk persistence. Saving a style does not reserve stock or add it to the bag.

2 Login

lib/screens/login_screen.dart
Class LoginScreen

Purpose Provides the entry form for the frontend shopping session.

What it does The form validates email syntax and a nonempty password. The eye icon changes password visibility. Login clears the password field, opens Home, and passes the typed email to the demo profile. Links open Sign Up and Forgot Password.

File and navigation links Splash opens Login with Navigator.push. Login uses pushReplacement for Home. Sign Up is pushed above Login; Forgot Password receives the current email as initialEmail.

How it works _LoginScreenState owns emailController, passwordController, _formKey and _hidePassword. login() validates, dismisses the keyboard and navigates. dispose() releases the controllers.

Frontend boundary Any valid-format email and nonempty sample password can enter. No Firebase authentication, account lookup, token or password storage exists.

# Screen Reference 15 to 16
15 Checkout

lib/screens/checkout_screen.dart
Class CheckoutScreen

Purpose Collects and validates the details needed for a demo order.

What it does Recipient, email, Pakistani mobile number, street address, city and province/territory are required. A five-digit postal code is optional. Default or last delivery details prefill the form, and a saved address picker can replace them. Cash on Delivery and the price summary are shown.

File and navigation links Cart's Preview checkout action pushes CheckoutScreen(store). _chooseAddress() awaits a typed delivery result from SavedAddressesScreen(selectMode: true). Submission replaces Checkout with Order Confirmation.

How it works _CheckoutScreenState owns the form controllers, _province, _creating and _error. _submit() validates, calls createDemoOrder(), prevents repeated submission and handles empty/invalid checkout errors.

Frontend boundary An order exists only in DemoStore memory. There is no server validation, real placement, address service, payment processor or automatic retry.

15 Checkout

lib/screens/checkout_screen.dart
Class CheckoutScreen

Purpose Collects and validates the details needed for a demo order.

What it does Recipient, email, Pakistani mobile number, street address, city and province/territory are required. A five-digit postal code is optional. Default or last delivery details prefill the form, and a saved address picker can replace them. Cash on Delivery and the price summary are shown.

File and navigation links Cart's Preview checkout action pushes CheckoutScreen(store). _chooseAddress() awaits a typed delivery result from SavedAddressesScreen(selectMode: true). Submission replaces Checkout with Order Confirmation.

How it works _CheckoutScreenState owns the form controllers, _province, _creating and _error. _submit() validates, calls createDemoOrder(), prevents repeated submission and handles empty/invalid checkout errors.

Frontend boundary An order exists only in DemoStore memory. There is no server validation, real placement, address service, payment processor or automatic retry.

2 Login

lib/screens/login_screen.dart
Class LoginScreen

Purpose Provides the entry form for the frontend shopping session.

What it does The form validates email syntax and a nonempty password. The eye icon changes password visibility. Login clears the password field, opens Home, and passes the typed email to the demo profile. Links open Sign Up and Forgot Password.

File and navigation links Splash opens Login with Navigator.push. Login uses pushReplacement for Home. Sign Up is pushed above Login; Forgot Password receives the current email as initialEmail.

How it works _LoginScreenState owns emailController, passwordController, _formKey and _hidePassword. login() validates, dismisses the keyboard and navigates. dispose() releases the controllers.

Frontend boundary Any valid-format email and nonempty sample password can enter. No Firebase authentication, account lookup, token or password storage exists.

# Screen Reference 17 to 18
17 Order History

lib/screens/order_history_screen.dart
Class OrderHistoryScreen

Purpose Lists the demo orders created in this shopping session.

What it does Newest orders appear first with date, status, thumbnail, quantity and total. All, Active, Delivered and Cancelled filters update the visible list. Empty history opens Shop; an empty status filter can return to All.

File and navigation links Profile's My orders and Help's Open demo orders actions push OrderHistoryScreen(store). An order card opens OrderDetailsScreen(order).

How it works _OrderHistoryScreenState owns only _filter and listens to the store. Active includes pending, confirmed and shipped. The store returns an unmodifiable reversed order list.

Frontend boundary Newly created demo orders remain Pending. Customers are not given a control to change fulfillment status.

17 Order History

lib/screens/order_history_screen.dart
Class OrderHistoryScreen

Purpose Lists the demo orders created in this shopping session.

What it does Newest orders appear first with date, status, thumbnail, quantity and total. All, Active, Delivered and Cancelled filters update the visible list. Empty history opens Shop; an empty status filter can return to All.

File and navigation links Profile's My orders and Help's Open demo orders actions push OrderHistoryScreen(store). An order card opens OrderDetailsScreen(order).

How it works _OrderHistoryScreenState owns only _filter and listens to the store. Active includes pending, confirmed and shipped. The store returns an unmodifiable reversed order list.

Frontend boundary Newly created demo orders remain Pending. Customers are not given a control to change fulfillment status.

2 Login

lib/screens/login_screen.dart
Class LoginScreen

Purpose Provides the entry form for the frontend shopping session.

What it does The form validates email syntax and a nonempty password. The eye icon changes password visibility. Login clears the password field, opens Home, and passes the typed email to the demo profile. Links open Sign Up and Forgot Password.

File and navigation links Splash opens Login with Navigator.push. Login uses pushReplacement for Home. Sign Up is pushed above Login; Forgot Password receives the current email as initialEmail.

How it works _LoginScreenState owns emailController, passwordController, _formKey and _hidePassword. login() validates, dismisses the keyboard and navigates. dispose() releases the controllers.

Frontend boundary Any valid-format email and nonempty sample password can enter. No Firebase authentication, account lookup, token or password storage exists.

# Screen Reference 19 to 20
19 Order Tracking

lib/screens/order_tracking_screen.dart
Class OrderTrackingScreen

Purpose Visualizes fulfillment stages without claiming that a courier is connected.

What it does The screen shows the current sample status and a timeline for saved, confirmed, shipped and delivered. Reached stages receive active styling. A cancelled snapshot has an alternative message, and a destination card shows the recipient and city.

File and navigation links Order Confirmation and Order Details push OrderTrackingScreen(order). It reads the supplied status and never mutates it.

How it works A constant list defines the stage titles, icons and pending descriptions. status.index determines the active stage. The first event uses the order date; later stages do not invent real timestamps.

Frontend boundary No live shipment, tracking number, courier map, delivery estimate or blockchain event is fetched. All tracking is illustrative.

19 Order Tracking

lib/screens/order_tracking_screen.dart
Class OrderTrackingScreen

Purpose Visualizes fulfillment stages without claiming that a courier is connected.

What it does The screen shows the current sample status and a timeline for saved, confirmed, shipped and delivered. Reached stages receive active styling. A cancelled snapshot has an alternative message, and a destination card shows the recipient and city.

File and navigation links Order Confirmation and Order Details push OrderTrackingScreen(order). It reads the supplied status and never mutates it.

How it works A constant list defines the stage titles, icons and pending descriptions. status.index determines the active stage. The first event uses the order date; later stages do not invent real timestamps.

Frontend boundary No live shipment, tracking number, courier map, delivery estimate or blockchain event is fetched. All tracking is illustrative.

2 Login

lib/screens/login_screen.dart
Class LoginScreen

Purpose Provides the entry form for the frontend shopping session.

What it does The form validates email syntax and a nonempty password. The eye icon changes password visibility. Login clears the password field, opens Home, and passes the typed email to the demo profile. Links open Sign Up and Forgot Password.

File and navigation links Splash opens Login with Navigator.push. Login uses pushReplacement for Home. Sign Up is pushed above Login; Forgot Password receives the current email as initialEmail.

How it works _LoginScreenState owns emailController, passwordController, _formKey and _hidePassword. login() validates, dismisses the keyboard and navigates. dispose() releases the controllers.

Frontend boundary Any valid-format email and nonempty sample password can enter. No Firebase authentication, account lookup, token or password storage exists.

# Screen Reference 21 to 22
21 Edit Profile

lib/screens/edit_profile_screen.dart
Class EditProfileScreen

Purpose Provides a dedicated and accessible form for updating demo personal details.

What it does Name and valid-format email are required. Phone and a multiline address note are optional. Length limits and phone-character validation protect the form. Save changes updates the shared store and returns to Profile.

File and navigation links Profile's Edit my details and contact-edit action open EditProfileScreen(store). Navigator.maybePop returns to the caller after a valid save.

How it works _EditProfileScreenState owns four controllers and a form key. _save() validates, dismisses the keyboard and calls updateProfile(). dispose() releases all controllers.

Frontend boundary Changing the email does not change a real login. The address note is not automatically converted into a checkout address.

21 Edit Profile

lib/screens/edit_profile_screen.dart
Class EditProfileScreen

Purpose Provides a dedicated and accessible form for updating demo personal details.

What it does Name and valid-format email are required. Phone and a multiline address note are optional. Length limits and phone-character validation protect the form. Save changes updates the shared store and returns to Profile.

File and navigation links Profile's Edit my details and contact-edit action open EditProfileScreen(store). Navigator.maybePop returns to the caller after a valid save.

How it works _EditProfileScreenState owns four controllers and a form key. _save() validates, dismisses the keyboard and calls updateProfile(). dispose() releases all controllers.

Frontend boundary Changing the email does not change a real login. The address note is not automatically converted into a checkout address.

2 Login

lib/screens/login_screen.dart
Class LoginScreen

Purpose Provides the entry form for the frontend shopping session.

What it does The form validates email syntax and a nonempty password. The eye icon changes password visibility. Login clears the password field, opens Home, and passes the typed email to the demo profile. Links open Sign Up and Forgot Password.

File and navigation links Splash opens Login with Navigator.push. Login uses pushReplacement for Home. Sign Up is pushed above Login; Forgot Password receives the current email as initialEmail.

How it works _LoginScreenState owns emailController, passwordController, _formKey and _hidePassword. login() validates, dismisses the keyboard and navigates. dispose() releases the controllers.

Frontend boundary Any valid-format email and nonempty sample password can enter. No Firebase authentication, account lookup, token or password storage exists.

# Screen Reference 23 to 24
23 Notifications

lib/screens/notifications_screen.dart
Class NotificationsScreen

Purpose Provides a sample inbox with read states and useful destinations.

What it does The inbox begins with welcome and collection examples. A demo order notice is inserted when order updates are enabled. All/Unread filters, unread counts and Mark all read update the shared session. Tapping a notice marks it read before opening content.

File and navigation links Home's bell and Settings open NotificationsScreen(store). Collection notices open Shop, account notices open Settings, and order notices open matching Order Details. Missing related orders show feedback.

How it works _NotificationsScreenState owns _unreadOnly. _open() routes according to DemoNoticeType. markNoticeRead() and markAllNoticesRead() notify listeners so Home's badge stays synchronized.

Frontend boundary No push notification is received or sent. There is no FCM token, background handler, device permission request or notification server.

23 Notifications

lib/screens/notifications_screen.dart
Class NotificationsScreen

Purpose Provides a sample inbox with read states and useful destinations.

What it does The inbox begins with welcome and collection examples. A demo order notice is inserted when order updates are enabled. All/Unread filters, unread counts and Mark all read update the shared session. Tapping a notice marks it read before opening content.

File and navigation links Home's bell and Settings open NotificationsScreen(store). Collection notices open Shop, account notices open Settings, and order notices open matching Order Details. Missing related orders show feedback.

How it works _NotificationsScreenState owns _unreadOnly. _open() routes according to DemoNoticeType. markNoticeRead() and markAllNoticesRead() notify listeners so Home's badge stays synchronized.

Frontend boundary No push notification is received or sent. There is no FCM token, background handler, device permission request or notification server.

2 Login

lib/screens/login_screen.dart
Class LoginScreen

Purpose Provides the entry form for the frontend shopping session.

What it does The form validates email syntax and a nonempty password. The eye icon changes password visibility. Login clears the password field, opens Home, and passes the typed email to the demo profile. Links open Sign Up and Forgot Password.

File and navigation links Splash opens Login with Navigator.push. Login uses pushReplacement for Home. Sign Up is pushed above Login; Forgot Password receives the current email as initialEmail.

How it works _LoginScreenState owns emailController, passwordController, _formKey and _hidePassword. login() validates, dismisses the keyboard and navigates. dispose() releases the controllers.

Frontend boundary Any valid-format email and nonempty sample password can enter. No Firebase authentication, account lookup, token or password storage exists.

# Screen Reference 25 to 26
25 QR Scanner Preview

lib/screens/qr_scanner_screen.dart
Class QrScannerScreen

Purpose Demonstrates how a future QR authenticity flow could feel.

What it does An illustrated scanner clearly states that the camera is inactive. A manual code form and four sample buttons open corresponding results. Recent checks show the latest five, and the history action opens the full session history.

File and navigation links Home and Help open QrScannerScreen(store). _preview() calls previewVerification() and pushes VerificationResultScreen(store, result). History entries can reopen an existing result.

How it works _QrScannerScreenState owns _code and _form. Known fixture tokens choose local outcomes. DemoStore stores a bounded history of the latest twenty results.

Frontend boundary No camera permission, scan, trusted Firestore lookup, network request, signing key or blockchain verification is used.

25 QR Scanner Preview

lib/screens/qr_scanner_screen.dart
Class QrScannerScreen

Purpose Demonstrates how a future QR authenticity flow could feel.

What it does An illustrated scanner clearly states that the camera is inactive. A manual code form and four sample buttons open corresponding results. Recent checks show the latest five, and the history action opens the full session history.

File and navigation links Home and Help open QrScannerScreen(store). _preview() calls previewVerification() and pushes VerificationResultScreen(store, result). History entries can reopen an existing result.

How it works _QrScannerScreenState owns _code and _form. Known fixture tokens choose local outcomes. DemoStore stores a bounded history of the latest twenty results.

Frontend boundary No camera permission, scan, trusted Firestore lookup, network request, signing key or blockchain verification is used.

2 Login

lib/screens/login_screen.dart
Class LoginScreen

Purpose Provides the entry form for the frontend shopping session.

What it does The form validates email syntax and a nonempty password. The eye icon changes password visibility. Login clears the password field, opens Home, and passes the typed email to the demo profile. Links open Sign Up and Forgot Password.

File and navigation links Splash opens Login with Navigator.push. Login uses pushReplacement for Home. Sign Up is pushed above Login; Forgot Password receives the current email as initialEmail.

How it works _LoginScreenState owns emailController, passwordController, _formKey and _hidePassword. login() validates, dismisses the keyboard and navigates. dispose() releases the controllers.

Frontend boundary Any valid-format email and nonempty sample password can enter. No Firebase authentication, account lookup, token or password storage exists.

# Screen Reference 27 to 28
27 Verification History

lib/screens/verification_history_screen.dart
Class VerificationHistoryScreen

Purpose Shows all retained QR demo checks in one dedicated screen.

What it does Results appear newest first with label, code and date; tapping one reopens its result. Empty history offers the scanner preview. Clear history asks for confirmation and removes only session QR examples.

File and navigation links Profile and the QR preview app bar open VerificationHistoryScreen(store). It links to Verification Result and QR Scanner Preview.

How it works The screen listens to verificationHistory. _clear() waits for confirmation, then calls clearVerificationHistory(). The store limits recorded results to twenty.

Frontend boundary This is not a blockchain audit trail or a server verification log. Clearing it does not alter products, orders or any external record.

27 Verification History

lib/screens/verification_history_screen.dart
Class VerificationHistoryScreen

Purpose Shows all retained QR demo checks in one dedicated screen.

What it does Results appear newest first with label, code and date; tapping one reopens its result. Empty history offers the scanner preview. Clear history asks for confirmation and removes only session QR examples.

File and navigation links Profile and the QR preview app bar open VerificationHistoryScreen(store). It links to Verification Result and QR Scanner Preview.

How it works The screen listens to verificationHistory. _clear() waits for confirmation, then calls clearVerificationHistory(). The store limits recorded results to twenty.

Frontend boundary This is not a blockchain audit trail or a server verification log. Clearing it does not alter products, orders or any external record.

2 Login

lib/screens/login_screen.dart
Class LoginScreen

Purpose Provides the entry form for the frontend shopping session.

What it does The form validates email syntax and a nonempty password. The eye icon changes password visibility. Login clears the password field, opens Home, and passes the typed email to the demo profile. Links open Sign Up and Forgot Password.

File and navigation links Splash opens Login with Navigator.push. Login uses pushReplacement for Home. Sign Up is pushed above Login; Forgot Password receives the current email as initialEmail.

How it works _LoginScreenState owns emailController, passwordController, _formKey and _hidePassword. login() validates, dismisses the keyboard and navigates. dispose() releases the controllers.

Frontend boundary Any valid-format email and nonempty sample password can enter. No Firebase authentication, account lookup, token or password storage exists.

# Screen Reference 29 to 30
29 Contact Support Preview

lib/screens/contact_support_screen.dart
Class ContactSupportScreen

Purpose Completes the contact-form interface while keeping communication local.

What it does The form collects sample name/email, a topic and a message of at least ten characters, with an eight-hundred-character cap. Preview message shows a readable draft. Edit message restores the form with its values preserved.

File and navigation links Help's Contact form preview opens ContactSupportScreen(store). The name/email prefill from the shared profile; Back returns to Help.

How it works _ContactSupportScreenState owns three controllers, _topic, _form and _preview. A valid submission changes local display state only. Controllers are disposed when the route closes.

Frontend boundary No email, ticket, Slack message or support request is sent. The draft exists on this screen only and is discarded when it closes.

29 Contact Support Preview

lib/screens/contact_support_screen.dart
Class ContactSupportScreen

Purpose Completes the contact-form interface while keeping communication local.

What it does The form collects sample name/email, a topic and a message of at least ten characters, with an eight-hundred-character cap. Preview message shows a readable draft. Edit message restores the form with its values preserved.

File and navigation links Help's Contact form preview opens ContactSupportScreen(store). The name/email prefill from the shared profile; Back returns to Help.

How it works _ContactSupportScreenState owns three controllers, _topic, _form and _preview. A valid submission changes local display state only. Controllers are disposed when the route closes.

Frontend boundary No email, ticket, Slack message or support request is sent. The draft exists on this screen only and is discarded when it closes.

2 Login

lib/screens/login_screen.dart
Class LoginScreen

Purpose Provides the entry form for the frontend shopping session.

What it does The form validates email syntax and a nonempty password. The eye icon changes password visibility. Login clears the password field, opens Home, and passes the typed email to the demo profile. Links open Sign Up and Forgot Password.

File and navigation links Splash opens Login with Navigator.push. Login uses pushReplacement for Home. Sign Up is pushed above Login; Forgot Password receives the current email as initialEmail.

How it works _LoginScreenState owns emailController, passwordController, _formKey and _hidePassword. login() validates, dismisses the keyboard and navigates. dispose() releases the controllers.

Frontend boundary Any valid-format email and nonempty sample password can enter. No Firebase authentication, account lookup, token or password storage exists.

# Reusable Widgets Theme and Assets
brand_ui dart

AndazColors centralizes cream F8F6F2, ink 202020, gold D4B06A, bronze 8A713E, muted text and pale borders. andazTheme() configures Material 3, Manrope body text, white rounded fields, charcoal buttons, cream scaffolds and floating SnackBars. BrandLogo renders the shared icon/wordmark; EditorialHeading uses Cormorant; FashionImage fits bundled photos and provides a garment-icon error fallback.

product_card dart

ProductCard is shared by all catalog grids. It takes the product name, formatted price, asset, tag, favourite state and callbacks. Its photograph opens the product, and its independent heart changes shared favourites. Extracting it from Home removed duplication across new screens.

shopping_ui dart

openScreen() centralizes ordinary pushed routes. ProductGrid creates responsive cards: two columns on phones and three on wider layouts. EmptyShoppingState supplies a consistent illustrated empty message and optional action. QuantityPicker provides labelled plus/minus controls. ShoppingBody supplies SafeArea, scrolling, full available width and a 960-pixel content cap.

order_ui dart and editorial_collection_card dart

DemoOrderNotice states the demo boundary. OrderSection is a titled white card, OrderStatusBadge renders a status pill, OrderTotals formats quoted totals, and OrderItemRow displays an item snapshot. EditorialCollectionCard combines a cropped photo, dark gradient, counts and navigation; it grows naturally with longer or enlarged text.

Assets and configuration

pubspec.yaml registers seven PNG images and two local variable fonts: Manrope.ttf and CormorantGaramond.ttf. Bundled assets work without network image fetching. assets/IMAGE_NOTES.md records the generation tool and prompts; both font license files remain under assets/fonts. Generated models are not photographs of real inventory.

android/app/src/main/AndroidManifest.xml now uses ANDAZ as the visible app label. The application ID and platform scaffolding were preserved. No camera, notification or network permission was added solely to simulate a frontend feature.

# Validation UI States and Test Evidence
Forms and user feedback

Login validates email and password presence. Sign Up also checks name, minimum password length and confirmation. Checkout and Address Editor require contact/address data and a province; mobile numbers accept Pakistani local or +92 forms. Optional postal code accepts five digits. Profile and Contact Preview validate their own inputs and length limits.

Product Details blocks Add to bag until a size is selected. Store methods enforce quantity and aggregate-stock rules independently of button appearance. The checkout submission guard prevents duplicate button handling. Errors are displayed inline or in SnackBars rather than silently ignored.

Responsive and accessibility behavior

SafeArea protects content from device insets. Most forms scroll, body widths are constrained, grids and chip rows adapt to the viewport, tables scroll horizontally, and action controls have tooltips. Collection cards grow with larger text. Gallery has zoom controls, and the splash logo is code-drawn. Image failures, empty results, empty bags, empty history and unavailable QR examples have visible states.

Test files

test/widget_test.dart covers splash/login/sign-up validation, navigation and narrow layouts. test/shopping_flow_test.dart covers bag arithmetic, stock, shared shopping flow, filtering and profile editing. test/order_flow_test.dart covers immutable order snapshots, validated checkout and tracking/history links.

test/extras_flow_test.dart covers addresses, defaults, notification routing, settings, QR fixture states and narrow layouts. test/discovery_flow_test.dart covers reset preview, category/curated filtering, FAQs and About. test/frontend_completion_test.dart covers dedicated search, photo zoom, size units, session reset, contact preview and the final supporting screens.

How checks are run

flutter pub get
flutter analyze
flutter test
flutter test --dart-define=CAPTURE_UI=true
flutter build web
flutter build apk --debug

The screenshot flag writes visual previews under build/ui-preview. Those captures are generated by widget tests and do not prove emulator or real-backend operation. Actual command results for this completion run are included with the delivered project status.

Verified on 16 November 2026 flutter analyze passed with no issues. flutter test passed all 36 tests. flutter build web produced build/web, and flutter build apk --debug produced build/app/outputs/flutter-apk/app-debug.apk. Widget screenshots were generated and visually inspected. No Android emulator was running, so these checks do not constitute an on-device demonstration.

# Changes From the Original Project
Original baseline

The initial project contained main.dart with the root app and splash, a basic LoginScreen with empty-field checks, and a static HomeScreen with two icon-only product placeholders. Home controls were inactive, README was the Flutter template, and the starter test referred to a nonexistent MyApp counter widget.

Design and branding

The cream, charcoal and gold identity was preserved and refined with rounded cards, spacing, Manrope and Cormorant typography, button/input themes and consistent empty/error presentation. Initial fashion artwork was introduced, then removed from Splash at your request and replaced with the ANDAZ Store monogram. Product photos remain in catalog and login editorial areas.

Catalog and connected shopping

The catalog expanded from two womenswear samples to seven styles across Women, Men and Kids. Reusable ProductCard and ProductGrid replaced repeated static layouts. Home search, categories, curated collections, full Shop filtering/sorting, details, wishlist and bag now work together. DemoStore provides one shared state owner instead of unrelated per-screen values.

Account and order journeys

Sign Up, Forgot Password, Profile, editing, settings and saved addresses were added with frontend validation. Checkout, confirmation, history, details and tracking create and display immutable demo orders. Cash on Delivery is the sole represented method, and no payment-success claim is made.

QR notifications and discovery

Notification history/read state, preference switches, QR scanner illustration, fixture-driven results and verification history complete the advanced frontend journey. Categories, Collections, Help, About, dedicated Search, photo zoom, size guidance and contact-message preview make the remaining customer destinations reachable.

Technical cleanup and scope correction

main.dart was restored as a standard entry point after the root implementation moved into splash_screen.dart. Android display branding was set to ANDAZ. The obsolete counter test was replaced and expanded into meaningful interaction tests. README and this guide describe the actual frontend rather than the template.

Early Firebase scaffolding and dependencies were removed when you requested frontend-only work. The final dependency list does not contain Firebase or Provider. No real credentials, service-account keys, production project ID or blockchain contract were invented or committed.

# Setup Demonstration and Viva Preparation
Run the frontend

Use the installed Flutter SDK with a compatible Dart version; pubspec.yaml currently declares Dart ^3.13.2. Run commands from E:/andaz_store. Flutter resolves bundled assets and fonts from pubspec.yaml. Fix device/toolchain prerequisites reported by flutter doctor before an Android demonstration.

flutter pub get
flutter analyze
flutter test
flutter emulators
flutter emulators --launch Pixel_7
flutter run -d <device-id>
flutter run -d chrome

A complete demonstration

Start at the logo splash. Show Login, Sign Up and reset preview, then enter with sample details. Explore Home, Categories, Collections and Search. Open a product, zoom its image, inspect size guidance, save it and add a chosen size to the bag. Change quantity and explain delivery totals.

Add a sample saved address, choose it at Checkout and create a demo order. Show confirmation, history, immutable details and tracking. Open the related notification, mark messages read and change a preference. Show all QR fixture outcomes and history. Edit the profile, explore FAQs/contact preview, then Leave preview and confirm that the next session is empty.

Viva questions and concise answers

Why StatefulWidget? Use it for route-local forms, selection and filters. Why ChangeNotifier? It broadcasts shared demo-state changes. Why dispose()? It releases controllers and the session owner. Why immutable order items? Historical prices and quantities must survive later bag changes.

Why pass the same store? Independent stores would make favourites and bag counts disagree. Why separate UI and data files? It makes screens easier to understand and allows later repositories to replace memory-only logic. Why are QR outcomes labelled demo? A local fixture cannot prove authenticity or claim blockchain evidence.

Next backend phase

Firebase Authentication must replace demo entry. Repositories, Firestore/Storage rules, trusted stock/pricing/order logic, offline persistence, real REST integration, camera permission/scanning, trusted verification and FCM sending/receiving remain a separate implementation phase. Real blockchain requires a specified network, contract and trusted signing process. No customer UI should gain direct privileged order-status writes.

