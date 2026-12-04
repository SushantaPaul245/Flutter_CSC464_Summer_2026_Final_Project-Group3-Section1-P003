# Restriction compliance

| Restriction | Status | How |
|---|---|---|
| No file uploads | Pass | Product images are URLs typed into a text field. Nothing is uploaded; the app stores a link and `cached_network_image` fetches it. |
| No push notifications | Pass | No FCM, no notification packages, no permissions requested. |
| No platform-specific features | Pass | Five dependencies, all pure Dart or Firestore. No plugin reaches into Android or iOS code. |
| Firestore only, no Storage | Pass | `firebase_core` + `cloud_firestore` only. Two collections: `/products`, `/orders`. |
| Beginner-friendly CRUD + simple UI | Pass | Full CRUD on products in-app. Standard Flutter widgets throughout. |
| Mobile only | Pass | Built and tested for Android. |
| No backend server | Pass | Nothing outside the app and Firestore. The payment runs on the device. |

## What was removed to get here

Earlier drafts broke three of these. The removals:

**`functions/index.js` and `functions/package.json`** — a Node.js Cloud Functions
server that held SSLCommerz credentials and validated transactions. A direct
violation of "no backend server".

**`webview_flutter`** and `gateway_webview_screen.dart` — the live gateway page
was hosted in a WebView, which is a platform view.

**`pdf` and `printing`** — the invoice generated a PDF and opened the Android
print dialog. Both are platform plugins.

**`http`** — only existed to call the backend that no longer exists.

## What this costs

The app can no longer take a real payment, and the invoice is a screen rather
than a PDF.

Neither is a loss, because neither was ever possible under these restrictions.
A real SSLCommerz integration needs a server by design: the gateway
authenticates a shop with a `store_id` and `store_passwd`, and anything
compiled into an APK can be read straight out of it, so those credentials
cannot live in the app. "No backend server" and "real payment gateway" are
mutually exclusive. The simulated flow demonstrates the same five screens
without pretending otherwise, and every one of them says on screen that it is
a simulation.

## Where the CRUD is

| Operation | Where | Code |
|---|---|---|
| Create | Shop tab, "Add product" button | `product_service.dart` → `addProduct()` |
| Read | Shop tab grid | `streamProducts()` |
| Update | Long-press a product tile | `updateProduct()` |
| Delete | Long-press → bin icon | `deleteProduct()` |

Deleting a product does not damage order history. Each order stores its own
copy of the item name and price, so past orders still show what the customer
actually bought at the price they actually paid.

## Dependencies

```yaml
firebase_core        # connects the app to Firebase
cloud_firestore      # the database
provider             # cart state
intl                 # Taka and date formatting
cached_network_image # loads product images from URLs
```
