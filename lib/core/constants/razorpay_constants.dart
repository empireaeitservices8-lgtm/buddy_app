/// Razorpay payment gateway configuration constants.
///
/// SECURITY NOTE:
/// Only the public Razorpay Key ID belongs in the client app.
/// NEVER embed the Razorpay Key Secret in Flutter/mobile source code —
/// keep the Key Secret strictly on your backend server for order creation
/// and payment signature verification.
class RazorpayConstants {
  RazorpayConstants._();

  static const String keyId = 'rzp_live_U7unH3hSWdK8cb';
  static const String merchantName = 'Gaby Talk';
  static const String currency = 'INR';
  static const String themeColorHex = '#FFCD38';
}
