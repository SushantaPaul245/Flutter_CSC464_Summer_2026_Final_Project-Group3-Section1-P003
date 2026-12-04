# P003 — E-commerce Mini Shopping Cart

A Flutter mobile app backed by Firebase Firestore. Users browse a product catalog, add items to a cart, check out with their delivery details, and track their orders.

---

## Requirement coverage

| Requirement | Where it lives |
|---|---|
| Load products from Firestore | `services/product_service.dart` → `streamProducts()` |
| Fields: name, price, category, imageUrl | `models/product.dart` |
| Product details: large image, name, price, description, add to cart | `screens/product_details_screen.dart` |
| Cart: increase / decrease quantity | `providers/cart_provider.dart` → `increaseQuantity()` / `decreaseQuantity()` |
| Cart: remove items | `providers/cart_provider.dart` → `removeItem()` (tap ✕ or swipe left) |
| Cart: auto total calculation | `providers/cart_provider.dart` → `totalAmount` getter |
| Checkout: name, phone, address | `screens/checkout_screen.dart` |
| Checkout: place order | `services/order_service.dart` → `placeOrder()` |
| Payment method choice (bKash / Nagad / Visa card / bank) | `screens/payment/payment_method_screen.dart` |
| Wallet flow: phone → OTP → PIN → charge | `screens/payment/mock_wallet_screen.dart` (demo) |
| Card / bank details, debit vs credit | `screens/payment/mock_card_screen.dart` (demo) |
| Real gateway | `screens/payment/gateway_webview_screen.dart` + `functions/index.js` |
| Printable invoice | `services/invoice_service.dart`, `screens/invoice_screen.dart` |
| Checkout: show confirmation | `screens/order_confirmation_screen.dart` |
| Order history | `screens/order_history_screen.dart` |
| Filter by status | `services/order_service.dart` → `streamOrdersByStatus()` |
| View order details | `screens/order_details_screen.dart` |

---

## Project structure

```
lib/
├── main.dart                          App entry, Firebase init, bottom nav
├── firebase_options.dart              Firebase keys (regenerate with flutterfire)
├── models/
│   ├── product.dart                   /products document
│   ├── cart_item.dart                 A product + a quantity
│   └── order_model.dart               /orders document + OrderItem
├── services/
│   ├── product_service.dart           All reads from /products
│   └── order_service.dart             All reads/writes on /orders
├── providers/
│   └── cart_provider.dart             Cart state + auto total
├── models/
│   └── payment.dart                   Method enum, card details, PaymentResult
├── services/
│   ├── payment_service.dart           SSLCommerz session + validation
│   └── invoice_service.dart           PDF invoice builder
├── screens/
│   ├── catalog_screen.dart            Product catalog + category filter
│   ├── product_details_screen.dart    Large image, description, add to cart
│   ├── cart_screen.dart               Quantity, remove, totals
│   ├── checkout_screen.dart           Customer form → payment
│   ├── invoice_screen.dart            On-screen invoice, print + share
│   ├── order_confirmation_screen.dart Success receipt
│   ├── order_history_screen.dart      Order list + status filter
│   ├── order_details_screen.dart      Full order breakdown + payment
│   └── payment/
│       ├── payment_method_screen.dart bKash / Nagad / card / bank picker
│       ├── gateway_webview_screen.dart REAL SSLCommerz gateway
│       ├── mock_wallet_screen.dart    DEMO phone → OTP → PIN → charge
│       └── mock_card_screen.dart      DEMO card / bank form
├── widgets/
│   ├── app_widgets.dart               ProductCard, QuantityStepper, StatusPill
│   └── payment_widgets.dart           Brand marks, OTP boxes, sandbox banner
└── utils/
    ├── app_theme.dart                 Colours, theme, money/date formatters
    └── seed_data.dart                 Demo products uploader (dev only)

functions/
└── index.js                           SSLCommerz backend (Cloud Functions)
```

---

## Setup

### 1. Create the Flutter project shell

The `android/` and `ios/` folders are machine-generated, so create them locally and drop this `lib/` folder in:

```bash
flutter create ecommerce_mini_cart
cd ecommerce_mini_cart
```

Then copy this repo's `lib/`, `pubspec.yaml` and `firestore.rules` over the generated ones.

### 2. Create the Firebase project

1. Go to <https://console.firebase.google.com> → **Add project**.
2. Inside the project, open **Build → Firestore Database → Create database**.
3. Start in **test mode** (or paste `firestore.rules` under the Rules tab).

### 3. Connect the app to Firebase

```bash
npm install -g firebase-tools
firebase login

dart pub global activate flutterfire_cli
flutterfire configure
```

`flutterfire configure` asks which Firebase project to use and which platforms to register, then writes a real `lib/firebase_options.dart` and drops `google-services.json` into `android/app/`. This overwrites the placeholder file included here — that is expected.

### 4. Install packages and run

```bash
flutter pub get

# List the emulators/simulators you have
flutter devices

# Or launch an Android emulator by name
flutter emulators
flutter emulators --launch Pixel_7_API_34

# Run the app
flutter run
```

### 5. Load the demo catalog

On first launch the catalog is empty. Tap the **cloud-upload icon** in the top-right of the Shop tab — it batch-writes 12 demo products (with Unsplash image URLs) into `/products`. The button skips itself if products already exist, so it cannot create duplicates.

### 6. One-time index for the status filter

The first time you tap a status chip other than "All", Firestore needs a composite index for `status` + `createdAt`. Your console prints a link — open it once and click **Create index**. Wait about a minute, then the filter works.

---

## Payments

The app ships with two payment paths. Which one runs is decided by a single flag
at the top of `lib/services/payment_service.dart`:

```dart
static const bool useSandboxSimulator = true;   // demo
static const bool useSandboxSimulator = false;  // real SSLCommerz
```

### Demo path (default)

Runs entirely on the device, no backend, no internet. Pick bKash or Nagad and
you get the phone number → OTP → PIN → charged sequence; pick card or bank and
you get the details form with a debit/credit toggle. Every screen carries a
sandbox banner.

Demo credentials: the OTP is printed on screen (there is no SMS to receive it
from) and the PIN is `12345`. Card numbers must pass the Luhn check — `4111 1111
1111 1111` works and shows as Visa.

To let the demo complete against the security rules, uncomment the clearly
marked DEMO MODE line at the bottom of `firestore.rules`.

### Real path

Set the flag to `false` and every mock screen is bypassed. The customer goes
straight into a WebView on SSLCommerz's hosted page, picks their method there,
and types their PIN or card number on the operator's own domain.

```bash
cd functions
npm install
firebase functions:config:set \
  sslcommerz.store_id="YOUR_STORE_ID" \
  sslcommerz.store_passwd="YOUR_STORE_PASSWORD" \
  sslcommerz.sandbox="true"
firebase deploy --only functions
```

Copy the printed function URL into `backendBaseUrl` in `payment_service.dart`.
Register for a sandbox store at <https://developer.sslcommerz.com>.

### Why the real path looks like that

Three constraints shape the design, and they are not negotiable:

**Your store password cannot ship in the APK.** `store_id` and `store_passwd`
are your entire merchant identity, and anything compiled into an app can be read
out of it in seconds. They live in the Cloud Function instead.

**Your app cannot collect a bKash or Nagad PIN.** bKash's merchant agreement
forbids it, and an app with a bKash-branded PIN field is functionally identical
to a phishing app — that pattern is exactly what teaches people the habit real
scams exploit. The customer authenticates on bKash's page, and you receive a
transaction ID.

**Your app cannot store a card number.** Holding a PAN requires PCI-DSS
certification; holding a CVV after authorisation is prohibited outright. The
mock card screen masks to last-4 inside the widget before anything leaves it,
and the real flow never sees the number at all.

There is a fourth rule that is about your money rather than the customer's:
**never trust the client about payment.** The success redirect can be forged, so
`validatePayment` re-checks the transaction with SSLCommerz and compares the
amount against the order total before anything is marked paid. The Firestore
rules back this up — a client can create a `pending` order and report a
`failed` payment, but only the Cloud Function's Admin SDK can write `paid`.

---

## Firestore structure

```
/products/{productId}
    name        : string
    price       : number
    category    : string
    imageUrl    : string
    description : string

/orders/{orderId}
    customerName    : string
    customerPhone   : string
    customerAddress : string
    items           : [ { productId, name, quantity, price } ]
    total           : number
    status          : "placed" | "processing" | "shipped" | "delivered" | "cancelled"
    createdAt       : timestamp
    paidAt          : timestamp
    payment         : {
                        method        : "bkash" | "nagad" | "card" |
                                        "bank_transfer" | "cod"
                        transactionId : string
                        amount        : number
                        currency      : "BDT"
                        status        : "pending" | "paid" | "failed"
                        maskedAccount : "**** 1111"      masked, never full
                        cardBrand     : "visa" | "mastercard"
                        cardType      : "debit" | "credit"
                        bankName      : string
                      }
```

Note what is absent from `payment`: no PIN, no OTP, no CVV, no full card or
account number. There is no code path in this project that could write one.

---

## How the data flows

**Browsing** — `CatalogScreen` opens a `StreamBuilder` on `ProductService.streamProducts()`. Because it is a `.snapshots()` stream, editing a price in the Firebase console changes the phone screen instantly, with no refresh.

**Adding to cart** — `CartProvider` holds the cart in device memory only. Nothing is written to Firestore until checkout. Every mutation calls `notifyListeners()`, which is why the badge, the line totals and the grand total all update together.

**Checking out** — `OrderService.placeOrder()` maps each `CartItem` into `{ productId, name, quantity, price }`, adds `total`, `status: "placed"`, a `payment` map set to `pending`, and a server-side `createdAt`, then writes one document to `/orders`.

The order is created *before* the payment, deliberately. The alternative — charge first, write the order after — loses the order entirely if the app dies in between, leaving a customer who has paid for nothing. A pending order with no payment is recoverable; a payment with no order is a support ticket.

**Paying** — the payment screen returns a `PaymentResult`, which `attachPayment()` writes onto the order. A successful payment also moves `status` to `processing` and stamps `paidAt`. If the customer abandons the gateway, the order stays pending and the cart is left intact so they can retry without rebuilding it.

**Tracking** — `OrderHistoryScreen` streams `/orders` sorted newest-first; the status chips swap in a `.where('status', ...)` query. Tapping an order streams that single document, so a status change made in the bottom sheet (or in the Firebase console) appears live.

---

## Notes

- Prices are in Bangladeshi Taka, since SSLCommerz settles in BDT and bKash and Nagad are BDT-only. Changing currency means changing both `Formatters._money` and the gateway request — a mismatch between the two is rejected by SSLCommerz.
- bKash, Nagad, Visa and Mastercard logos are trademarks. `payment_widgets.dart` draws plain wordmarks in the brand colours rather than shipping their artwork. Once you are an approved merchant you can download the official assets and swap in `Image.asset`.
- Prices are snapshotted into the order at purchase time. If you later change a product's price, past orders keep the amount the customer actually paid.
- The app has no authentication, so all orders are visible to everyone. Adding Firebase Auth and scoping orders by `userId` would be the natural next step.
- `seed_data.dart` and its upload button are development tools. Remove both before any real deployment.
