import 'package:flutter/foundation.dart';
import '../../core/constants/api_constants.dart';
import '../../core/network/api_exceptions.dart';
import '../../core/network/api_service.dart';
import '../models/razorpay_payment_model.dart';

/// Repository handling backend Razorpay order creation, verification,
/// failure reporting, and payment history retrieval.
class RazorpayRepository {
  final ApiService _apiService;

  RazorpayRepository({ApiService? apiService})
    : _apiService = apiService ?? ApiService();

  /// Creates a Razorpay order on the backend before launching Razorpay Checkout.
  Future<RazorpayOrderResponse> createOrder({
    required int amountInRupees,
    required int coins,
    String currency = 'INR',
    String? referenceId,
    required String description,
  }) async {
    try {
      final payload = <String, dynamic>{
        'amount': amountInRupees,
        'currency': currency,
        'coins': coins,
        if (referenceId != null && referenceId.isNotEmpty)
          'reference_id': referenceId,
        'description': description,
      };

      final response = await _apiService.post(
        ApiConstants.razorpayCreateOrder,
        data: payload,
        requiresAuth: true,
      );

      final raw = response.rawData;
      if (raw is Map<String, dynamic>) {
        if (raw['status'] == false) {
          throw UnexpectedException(
            message: raw['message']?.toString() ?? 'Failed to create order.',
          );
        }
        return RazorpayOrderResponse.fromJson(raw);
      }

      throw const UnexpectedException(
        message: 'Unexpected response format while creating Razorpay order.',
      );
    } on ApiException {
      rethrow;
    } catch (e) {
      throw UnexpectedException(message: 'Failed to create Razorpay order: $e');
    }
  }

  /// Verifies the Razorpay payment signature on the backend and credits wallet coins.
  Future<RazorpayVerifyResult> verifyPayment({
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
  }) async {
    try {
      final response = await _apiService.post(
        ApiConstants.razorpayVerify,
        data: {
          'razorpay_order_id': razorpayOrderId,
          'razorpay_payment_id': razorpayPaymentId,
          'razorpay_signature': razorpaySignature,
        },
        requiresAuth: true,
      );

      final raw = response.rawData;
      if (raw is Map<String, dynamic>) {
        return RazorpayVerifyResult.fromJson(raw);
      }

      return const RazorpayVerifyResult(
        status: false,
        message: 'Unexpected response while verifying payment.',
      );
    } on ApiException catch (e) {
      debugPrint('⚠️ [RazorpayRepository] verifyPayment ApiException: ${e.message}');
      return RazorpayVerifyResult(
        status: false,
        message: e.message,
      );
    } catch (e) {
      debugPrint('⚠️ [RazorpayRepository] verifyPayment error: $e');
      return RazorpayVerifyResult(
        status: false,
        message: 'Payment verification failed: $e',
      );
    }
  }

  /// Reports a failed or cancelled Razorpay payment attempt to the backend.
  Future<RazorpayPaymentRecord?> reportPaymentFailure({
    required String razorpayOrderId,
    required String status,
    required String reason,
  }) async {
    try {
      final response = await _apiService.post(
        ApiConstants.razorpayFail,
        data: {
          'razorpay_order_id': razorpayOrderId,
          'status': status,
          'reason': reason,
        },
        requiresAuth: true,
      );

      final raw = response.rawData;
      if (raw is Map<String, dynamic> && raw['data'] is Map<String, dynamic>) {
        return RazorpayPaymentRecord.fromJson(
          raw['data'] as Map<String, dynamic>,
        );
      }
      return null;
    } catch (e) {
      debugPrint('⚠️ [RazorpayRepository] reportPaymentFailure error: $e');
      return null;
    }
  }

  /// Retrieves paginated Razorpay payment history for the authenticated user.
  Future<RazorpayPaymentHistoryResponse> getPaymentHistory({
    int page = 1,
    int pageSize = 20,
  }) async {
    try {
      final response = await _apiService.get(
        ApiConstants.razorpayHistory,
        queryParameters: {'page': page, 'page_size': pageSize},
        requiresAuth: true,
      );

      final raw = response.rawData;
      if (raw is Map<String, dynamic>) {
        return RazorpayPaymentHistoryResponse.fromJson(raw);
      }
      return const RazorpayPaymentHistoryResponse();
    } on ApiException {
      rethrow;
    } catch (e) {
      throw UnexpectedException(
        message: 'Failed to fetch Razorpay payment history: $e',
      );
    }
  }
}
