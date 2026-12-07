import 'package:flutter/foundation.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import '../../data/models/razorpay_payment_model.dart';
import '../constants/razorpay_constants.dart';

typedef RazorpaySuccessCallback = void Function(PaymentSuccessResponse response);
typedef RazorpayErrorCallback = void Function(PaymentFailureResponse response);
typedef RazorpayExternalWalletCallback =
    void Function(ExternalWalletResponse response);

/// Wrapper around [Razorpay] SDK for launching checkout and handling callbacks.
class RazorpayService {
  late final Razorpay _razorpay;

  RazorpaySuccessCallback? _onSuccess;
  RazorpayErrorCallback? _onError;
  RazorpayExternalWalletCallback? _onExternalWallet;

  RazorpayService() {
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);
  }

  void _handlePaymentSuccess(PaymentSuccessResponse response) {
    debugPrint(
      '✅ [Razorpay] Payment Success | paymentId=${response.paymentId} | orderId=${response.orderId}',
    );
    _onSuccess?.call(response);
  }

  void _handlePaymentError(PaymentFailureResponse response) {
    debugPrint(
      '❌ [Razorpay] Payment Error | code=${response.code} | message=${response.message}',
    );
    _onError?.call(response);
  }

  void _handleExternalWallet(ExternalWalletResponse response) {
    debugPrint(
      '💳 [Razorpay] External Wallet Selected | wallet=${response.walletName}',
    );
    _onExternalWallet?.call(response);
  }

  /// Helper to determine if a Razorpay failure response represents a user dismissal/cancel.
  static bool isCancelledFailure(PaymentFailureResponse response) {
    if (response.code == Razorpay.PAYMENT_CANCELLED) return true;
    final msg = response.message?.toLowerCase() ?? '';
    return msg.contains('cancel') || msg.contains('dismiss');
  }

  /// Opens Razorpay Checkout using a backend-created [RazorpayOrderResponse].
  void openCheckoutFromOrder({
    required RazorpayOrderResponse order,
    String? fallbackContact,
    String? fallbackEmail,
    String? fallbackName,
    Map<String, dynamic>? notes,
    required RazorpaySuccessCallback onSuccess,
    required RazorpayErrorCallback onError,
    RazorpayExternalWalletCallback? onExternalWallet,
  }) {
    final key = order.razorpayKeyId.isNotEmpty
        ? order.razorpayKeyId
        : RazorpayConstants.keyId;

    final contact = order.prefill.contact.isNotEmpty
        ? order.prefill.contact
        : fallbackContact;
    final email = order.prefill.email.isNotEmpty
        ? order.prefill.email
        : fallbackEmail;
    final prefillName = order.prefill.name.isNotEmpty
        ? order.prefill.name
        : fallbackName;

    openCheckout(
      keyId: key,
      amountInPaise: order.amountPaise,
      currency: order.currency.isNotEmpty
          ? order.currency
          : RazorpayConstants.currency,
      orderId: order.razorpayOrderId,
      description: order.description.isNotEmpty
          ? order.description
          : '${order.coins} Coins Recharge',
      contact: contact,
      email: email,
      prefillName: prefillName,
      notes: {
        'coins': order.coins.toString(),
        if (order.referenceId.isNotEmpty) 'reference_id': order.referenceId,
        if (order.receipt.isNotEmpty) 'receipt': order.receipt,
        ...?notes,
      },
      onSuccess: onSuccess,
      onError: onError,
      onExternalWallet: onExternalWallet,
    );
  }

  /// Opens the Razorpay native checkout modal.
  ///
  /// Supply either [amountInPaise] (preferred when using a backend order) or
  /// [amountInRupees] (converted to paise via `amountInRupees * 100`).
  void openCheckout({
    String? keyId,
    int? amountInPaise,
    int? amountInRupees,
    String currency = RazorpayConstants.currency,
    required String description,
    String? contact,
    String? email,
    String? prefillName,
    String? orderId,
    Map<String, dynamic>? notes,
    required RazorpaySuccessCallback onSuccess,
    required RazorpayErrorCallback onError,
    RazorpayExternalWalletCallback? onExternalWallet,
  }) {
    _onSuccess = onSuccess;
    _onError = onError;
    _onExternalWallet = onExternalWallet;

    final resolvedAmountPaise =
        amountInPaise ?? ((amountInRupees ?? 0) * 100);

    final prefill = <String, dynamic>{};
    if (prefillName != null && prefillName.trim().isNotEmpty) {
      prefill['name'] = prefillName.trim();
    }
    if (contact != null && contact.trim().isNotEmpty) {
      prefill['contact'] = contact.trim();
    }
    if (email != null && email.trim().isNotEmpty) {
      prefill['email'] = email.trim();
    }

    final options = <String, dynamic>{
      'key': (keyId != null && keyId.isNotEmpty)
          ? keyId
          : RazorpayConstants.keyId,
      'amount': resolvedAmountPaise,
      'currency': currency,
      'name': RazorpayConstants.merchantName,
      'description': description,
      'retry': {'enabled': true, 'max_count': 1},
      'send_sms_hash': true,
      'theme': {'color': RazorpayConstants.themeColorHex},
      'method': {
        'upi': true,
        'card': true,
        'netbanking': true,
        'wallet': true,
      },
      'config': {
        'display': {
          'blocks': {
            'upi': {
              'name': 'Pay via UPI / Google Pay',
              'instruments': [
                {
                  'method': 'upi',
                  'flows': ['intent', 'collect', 'qr'],
                },
              ],
            },
          },
          'sequence': ['block.upi'],
          'preferences': {
            'show_default_blocks': true,
          },
        },
      },
      if (orderId != null && orderId.isNotEmpty) 'order_id': orderId,
      if (prefill.isNotEmpty) 'prefill': prefill,
      if (notes != null && notes.isNotEmpty) 'notes': notes,
    };

    try {
      _razorpay.open(options);
    } catch (e) {
      debugPrint('⚠️ [Razorpay] Failed to open checkout: $e');
      _onError?.call(
        PaymentFailureResponse(
          Razorpay.UNKNOWN_ERROR,
          'Could not open Razorpay checkout: $e',
          null,
        ),
      );
    }
  }

  void dispose() {
    _onSuccess = null;
    _onError = null;
    _onExternalWallet = null;
    _razorpay.clear();
  }
}
