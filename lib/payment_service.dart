// =============================================================================
// TASK: PAYMENT SERVICE.
//
// This project runs the payment entirely ON THE DEVICE. There is no backend
// server, no HTTP call and no live gateway - the bKash / Nagad / card screens
// simulate the flow so the app can be demonstrated offline.
//
// WHY THERE IS NO REAL GATEWAY HERE:
//   A real SSLCommerz integration cannot work without a server. The gateway
//   authenticates a shop with a store_id and a store_passwd, and anything
//   compiled into an APK can be read straight out of it - so those credentials
//   have to live on a server the shop controls, which then talks to SSLCommerz
//   on the app's behalf.
//
//   The same reasoning is why a real app never shows a PIN field. The customer
//   is sent to bKash's own page and types their PIN there; the app only ever
//   learns that a transaction succeeded and what its reference was.
//
//   Since this project has no backend by design, it simulates the flow rather
//   than pretending to be live. Every payment screen says so on screen.
// =============================================================================

class PaymentService {
  // ---------------------------------------------------------------------------
  // TASK: Always true in this build. Kept as a named flag rather than deleted
  // so the payment screens still read clearly - `if (useSandboxSimulator)`
  // says what it means, where a bare `true` would not.
  // ---------------------------------------------------------------------------
  static const bool useSandboxSimulator = true;
}
