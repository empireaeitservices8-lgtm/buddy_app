/// Data models for backend Razorpay payment endpoints.

class RazorpayPrefill {
  final String name;
  final String email;
  final String contact;

  const RazorpayPrefill({
    this.name = '',
    this.email = '',
    this.contact = '',
  });

  factory RazorpayPrefill.fromJson(Map<String, dynamic> json) {
    return RazorpayPrefill(
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      contact: json['contact']?.toString() ?? '',
    );
  }
}

class RazorpayOrderResponse {
  final int paymentRecordId;
  final String orderId;
  final String razorpayOrderId;
  final String razorpayKeyId;
  final int amountPaise;
  final String amountInr;
  final String currency;
  final int coins;
  final String receipt;
  final String referenceId;
  final String description;
  final String paymentStatus;
  final RazorpayPrefill prefill;

  const RazorpayOrderResponse({
    required this.paymentRecordId,
    required this.orderId,
    required this.razorpayOrderId,
    required this.razorpayKeyId,
    required this.amountPaise,
    required this.amountInr,
    required this.currency,
    required this.coins,
    required this.receipt,
    required this.referenceId,
    required this.description,
    required this.paymentStatus,
    this.prefill = const RazorpayPrefill(),
  });

  factory RazorpayOrderResponse.fromJson(Map<String, dynamic> json) {
    final data = (json['data'] is Map<String, dynamic>)
        ? json['data'] as Map<String, dynamic>
        : json;

    final prefillMap = data['prefill'] is Map<String, dynamic>
        ? data['prefill'] as Map<String, dynamic>
        : const <String, dynamic>{};

    final rawOrderId =
        data['razorpay_order_id']?.toString() ??
        data['order_id']?.toString() ??
        '';

    return RazorpayOrderResponse(
      paymentRecordId: _parseInt(data['payment_record_id']),
      orderId: data['order_id']?.toString() ?? rawOrderId,
      razorpayOrderId: rawOrderId,
      razorpayKeyId: data['razorpay_key_id']?.toString() ?? '',
      amountPaise: _parseInt(data['amount_paise'] ?? data['amount']),
      amountInr: data['amount_inr']?.toString() ?? '0.00',
      currency: data['currency']?.toString() ?? 'INR',
      coins: _parseInt(data['coins']),
      receipt: data['receipt']?.toString() ?? '',
      referenceId: data['reference_id']?.toString() ?? '',
      description: data['description']?.toString() ?? '',
      paymentStatus: data['payment_status']?.toString() ?? 'PENDING',
      prefill: RazorpayPrefill.fromJson(prefillMap),
    );
  }
}

class RazorpayPaymentRecord {
  final int id;
  final int userId;
  final String referenceId;
  final String receipt;
  final String razorpayOrderId;
  final String? razorpayPaymentId;
  final String amountInr;
  final int amountPaise;
  final String currency;
  final int coins;
  final String description;
  final String status;
  final String failureReason;
  final int? walletTransactionId;
  final DateTime? verifiedAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const RazorpayPaymentRecord({
    required this.id,
    required this.userId,
    required this.referenceId,
    required this.receipt,
    required this.razorpayOrderId,
    this.razorpayPaymentId,
    required this.amountInr,
    required this.amountPaise,
    required this.currency,
    required this.coins,
    required this.description,
    required this.status,
    required this.failureReason,
    this.walletTransactionId,
    this.verifiedAt,
    this.createdAt,
    this.updatedAt,
  });

  bool get isSuccess {
    final s = status.toUpperCase();
    return s == 'PAID' || s == 'SUCCESS' || s == 'VERIFIED' || s == 'CAPTURED';
  }

  bool get isFailed => status.toUpperCase() == 'FAILED';
  bool get isCancelled => status.toUpperCase() == 'CANCELLED';
  bool get isPending => status.toUpperCase() == 'PENDING';

  factory RazorpayPaymentRecord.fromJson(Map<String, dynamic> json) {
    return RazorpayPaymentRecord(
      id: _parseInt(json['id']),
      userId: _parseInt(json['user_id']),
      referenceId: json['reference_id']?.toString() ?? '',
      receipt: json['receipt']?.toString() ?? '',
      razorpayOrderId: json['razorpay_order_id']?.toString() ?? '',
      razorpayPaymentId: json['razorpay_payment_id']?.toString(),
      amountInr: json['amount_inr']?.toString() ?? '0.00',
      amountPaise: _parseInt(json['amount_paise']),
      currency: json['currency']?.toString() ?? 'INR',
      coins: _parseInt(json['coins']),
      description: json['description']?.toString() ?? '',
      status: json['status']?.toString() ?? 'PENDING',
      failureReason: json['failure_reason']?.toString() ?? '',
      walletTransactionId: json['wallet_transaction_id'] != null
          ? _parseInt(json['wallet_transaction_id'])
          : null,
      verifiedAt: _parseDateTime(json['verified_at']),
      createdAt: _parseDateTime(json['created_at']),
      updatedAt: _parseDateTime(json['updated_at']),
    );
  }
}

class RazorpayVerifyResult {
  final bool status;
  final String message;
  final RazorpayPaymentRecord? payment;

  const RazorpayVerifyResult({
    required this.status,
    required this.message,
    this.payment,
  });

  factory RazorpayVerifyResult.fromJson(Map<String, dynamic> json) {
    final rawStatus = json['status'];
    final statusBool = rawStatus is bool
        ? rawStatus
        : rawStatus?.toString().toLowerCase() == 'true';

    final data = json['data'];
    return RazorpayVerifyResult(
      status: statusBool,
      message: json['message']?.toString() ?? '',
      payment: data is Map<String, dynamic>
          ? RazorpayPaymentRecord.fromJson(data)
          : null,
    );
  }
}

class RazorpayPaymentHistoryResponse {
  final int page;
  final int pageSize;
  final int totalCount;
  final List<RazorpayPaymentRecord> payments;

  const RazorpayPaymentHistoryResponse({
    this.page = 1,
    this.pageSize = 20,
    this.totalCount = 0,
    this.payments = const [],
  });

  factory RazorpayPaymentHistoryResponse.fromJson(Map<String, dynamic> json) {
    final data = (json['data'] is Map<String, dynamic>)
        ? json['data'] as Map<String, dynamic>
        : json;

    final rawList = data['payments'] is List ? data['payments'] as List : [];
    return RazorpayPaymentHistoryResponse(
      page: _parseInt(data['page'], fallback: 1),
      pageSize: _parseInt(data['page_size'], fallback: 20),
      totalCount: _parseInt(data['total_count']),
      payments: rawList
          .whereType<Map<String, dynamic>>()
          .map(RazorpayPaymentRecord.fromJson)
          .toList(),
    );
  }
}

int _parseInt(dynamic value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value != null) return int.tryParse(value.toString()) ?? fallback;
  return fallback;
}

DateTime? _parseDateTime(dynamic value) {
  if (value == null) return null;
  return DateTime.tryParse(value.toString());
}
