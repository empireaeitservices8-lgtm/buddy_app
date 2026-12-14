// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/network/api_exceptions.dart';
import '../../core/network/api_service.dart';
import '../../core/services/razorpay_service.dart';
import '../../data/models/razorpay_payment_model.dart';
import '../../data/repositories/razorpay_repository.dart';
import '../../viewmodels/home_view_model.dart';
import '../widgets/neo_background.dart';
import '../widgets/toast_utils.dart';

class CoinBundle {
  final int? id;
  final String? title;
  final int coins;
  final int priceRupees;
  final bool isPopular;
  final String? badgeText;
  final String? subtitle;
  final Color cardColor;
  final Color buttonColor;
  final Color buttonTextColor;

  const CoinBundle({
    this.id,
    this.title,
    required this.coins,
    required this.priceRupees,
    this.isPopular = false,
    this.badgeText,
    this.subtitle,
    required this.cardColor,
    this.buttonColor = Colors.white,
    this.buttonTextColor = AppColors.textBlack,
  });

  static const List<Color> _cardPalette = [
    Color(0xFFFFF7CE), // Pastel yellow
    Color(0xFFBAE6FD), // Light blue
    Color(0xFFFFD1DC), // Pink
    Color(0xFFD8F3DC), // Soft mint
  ];

  static int _parseInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value != null) return int.tryParse(value.toString()) ?? 0;
    return 0;
  }

  factory CoinBundle.fromApiJson(Map<String, dynamic> json, {int index = 0}) {
    final badge = json['badge']?.toString().trim() ?? '';
    final subtitle = json['subtitle']?.toString().trim() ?? '';
    final title = json['title']?.toString().trim() ?? '';

    return CoinBundle(
      id: _parseInt(json['id']),
      title: title.isNotEmpty ? title : null,
      coins: _parseInt(json['coins']),
      priceRupees: _parseInt(json['price']),
      isPopular: badge.isNotEmpty,
      badgeText: badge.isNotEmpty ? badge : null,
      subtitle: subtitle.isNotEmpty ? subtitle : null,
      cardColor: _cardPalette[index % _cardPalette.length],
    );
  }

  String get formattedCoins {
    return coins.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]},',
    );
  }

  String get displayTitle => (title != null && title!.trim().isNotEmpty)
      ? title!.trim()
      : '$formattedCoins Coins';
}

class CoinBundlesApiData {
  final int walletBalance;
  final List<CoinBundle> bundles;

  const CoinBundlesApiData({
    required this.walletBalance,
    required this.bundles,
  });

  factory CoinBundlesApiData.fromJson(Map<String, dynamic> json) {
    final data = (json['data'] is Map<String, dynamic>)
        ? json['data'] as Map<String, dynamic>
        : json;
    final rawBundles = data['bundles'] ?? json['bundles'];
    final parsedBundles = <CoinBundle>[];
    if (rawBundles is List) {
      for (int i = 0; i < rawBundles.length; i++) {
        final entry = rawBundles[i];
        if (entry is Map) {
          parsedBundles.add(
            CoinBundle.fromApiJson(Map<String, dynamic>.from(entry), index: i),
          );
        }
      }
    }

    return CoinBundlesApiData(
      walletBalance: CoinBundle._parseInt(
        data['wallet_balance'] ?? json['wallet_balance'],
      ),
      bundles: parsedBundles,
    );
  }
}

class CoinsStoreScreen extends StatefulWidget {
  final HomeViewModel viewModel;
  final bool isTab;

  const CoinsStoreScreen({
    super.key,
    required this.viewModel,
    this.isTab = false,
  });

  @override
  State<CoinsStoreScreen> createState() => _CoinsStoreScreenState();
}

class _CoinsStoreScreenState extends State<CoinsStoreScreen> {
  late final RazorpayService _razorpayService;
  final RazorpayRepository _razorpayRepository = RazorpayRepository();
  final ApiService _apiService = ApiService();
  bool _isProcessingPayment = false;
  bool _showLoader = false;
  String _loaderMessage = 'Creating payment order...';
  List<RazorpayPaymentRecord> _paymentHistory = const [];
  bool _isLoadingPaymentHistory = false;
  List<CoinBundle> _bundles = const [];
  int? _apiWalletBalance;
  bool _isLoadingBundles = false;
  String? _bundlesError;

  @override
  void initState() {
    super.initState();
    _razorpayService = RazorpayService();
    _fetchBundles();
    widget.viewModel.fetchCoinsBalance(silent: true);
    widget.viewModel.fetchCoinHistory(silent: true);
    _fetchPaymentHistory();
  }

  Future<void> _fetchBundles({bool silent = false}) async {
    if (_isLoadingBundles) return;
    if (!silent) {
      setState(() {
        _isLoadingBundles = true;
        _bundlesError = null;
      });
    } else {
      _isLoadingBundles = true;
    }

    try {
      final response = await _apiService.get(
        'coins/bundles/',
        requiresAuth: true,
      );
      final raw = response.rawData;
      if (raw is! Map<String, dynamic>) {
        throw const UnexpectedException(
          message: 'Unexpected response format while loading coin bundles.',
        );
      }
      if (raw['status'] == false) {
        throw UnexpectedException(
          message: raw['message']?.toString() ?? 'Failed to load coin bundles.',
        );
      }

      final parsed = CoinBundlesApiData.fromJson(raw);
      if (!mounted) return;
      setState(() {
        _bundles = parsed.bundles;
        _apiWalletBalance = parsed.walletBalance;
        _bundlesError = null;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      if (_bundles.isEmpty) {
        setState(() => _bundlesError = e.message);
      }
    } catch (_) {
      if (!mounted) return;
      if (_bundles.isEmpty) {
        setState(() => _bundlesError = 'Unable to load coin bundles.');
      }
    } finally {
      if (mounted) {
        setState(() => _isLoadingBundles = false);
      } else {
        _isLoadingBundles = false;
      }
    }
  }

  Future<void> _refreshStore() async {
    await Future.wait([
      _fetchBundles(silent: _bundles.isNotEmpty),
      widget.viewModel.fetchCoinsBalance(silent: true, force: true),
      widget.viewModel.fetchCoinHistory(silent: true),
    ]);
  }

  Future<void> _fetchPaymentHistory() async {
    if (_isLoadingPaymentHistory) return;
    setState(() => _isLoadingPaymentHistory = true);
    try {
      final res = await _razorpayRepository.getPaymentHistory(
        page: 1,
        pageSize: 20,
      );
      if (mounted) {
        setState(() => _paymentHistory = res.payments);
      }
    } catch (_) {
      // Keep previous list on silent refresh failure
    } finally {
      if (mounted) setState(() => _isLoadingPaymentHistory = false);
    }
  }

  @override
  void dispose() {
    _razorpayService.dispose();
    super.dispose();
  }

  Future<void> _onSelectBundle(CoinBundle bundle) async {
    if (_isProcessingPayment) return;
    setState(() {
      _isProcessingPayment = true;
      _showLoader = true;
      _loaderMessage = 'Creating payment order...';
    });

    final profile = widget.viewModel.userProfile;
    final phone = profile?.phoneNumber.trim() ?? '';
    final contact = phone.isNotEmpty
        ? '${profile?.countryCode ?? ''}$phone'
        : null;
    final referenceId =
        'COINS_${bundle.coins}_${DateTime.now().millisecondsSinceEpoch}';

    try {
      final order = await _razorpayRepository.createOrder(
        amountInRupees: bundle.priceRupees,
        coins: bundle.coins,
        currency: 'INR',
        referenceId: referenceId,
        description: '${bundle.formattedCoins} Coins Recharge',
      );

      if (!mounted) return;
      setState(() => _showLoader = false);

      _razorpayService.openCheckoutFromOrder(
        order: order,
        fallbackContact: contact,
        fallbackEmail: profile?.email,
        fallbackName: profile?.firstName,
        notes: {
          'price_inr': bundle.priceRupees.toString(),
          if (profile?.id != null) 'user_id': profile!.id!,
        },
        onSuccess: (response) async {
          if (mounted) {
            setState(() {
              _showLoader = true;
              _loaderMessage = 'Verifying payment...';
            });
          }
          try {
            final verifyResult = await _razorpayRepository.verifyPayment(
              razorpayOrderId:
                  (response.orderId != null && response.orderId!.isNotEmpty)
                  ? response.orderId!
                  : order.razorpayOrderId,
              razorpayPaymentId: response.paymentId ?? '',
              razorpaySignature: response.signature ?? '',
            );

            if (!mounted) return;

            if (verifyResult.status) {
              await Future.wait([
                widget.viewModel.fetchCoinsBalance(silent: true, force: true),
                _fetchBundles(silent: true),
              ]);
              widget.viewModel.fetchCoinHistory(silent: true);
              _fetchPaymentHistory();
              if (!mounted) return;
              showNeoToast(
                context,
                'Added +${bundle.formattedCoins} Coins to your wallet! 🪙',
              );
            } else {
              _fetchPaymentHistory();
              showNeoToast(
                context,
                verifyResult.message.isNotEmpty
                    ? verifyResult.message
                    : 'Payment verification failed.',
                isError: true,
              );
            }
          } finally {
            if (mounted) {
              setState(() {
                _showLoader = false;
                _isProcessingPayment = false;
              });
            }
          }
        },
        onError: (response) async {
          final isCancelled = RazorpayService.isCancelledFailure(response);
          final reason =
              (response.message != null && response.message!.isNotEmpty)
              ? response.message!
              : (isCancelled
                    ? 'Payment modal dismissed by user.'
                    : 'Payment failed');

          await _razorpayRepository.reportPaymentFailure(
            razorpayOrderId: order.razorpayOrderId,
            status: isCancelled ? 'CANCELLED' : 'FAILED',
            reason: reason,
          );
          _fetchPaymentHistory();

          if (!mounted) return;
          setState(() {
            _showLoader = false;
            _isProcessingPayment = false;
          });
          showNeoToast(context, reason, isError: true);
        },
        onExternalWallet: (response) {
          if (!mounted) return;
          setState(() {
            _showLoader = false;
            _isProcessingPayment = false;
          });
          showNeoToast(
            context,
            'External wallet selected: ${response.walletName ?? ''}',
          );
        },
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _showLoader = false;
        _isProcessingPayment = false;
      });
      showNeoToast(context, e.message, isError: true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _showLoader = false;
        _isProcessingPayment = false;
      });
      showNeoToast(context, 'Unable to start payment: $e', isError: true);
    }
  }

  void _showHistoryBottomSheet() {
    widget.viewModel.fetchCoinHistory(silent: true);
    _fetchPaymentHistory();
    int selectedTab = 0; // 0 = Coin History, 1 = Razorpay Payments

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => ListenableBuilder(
          listenable: widget.viewModel,
          builder: (context, _) {
            final txs = widget.viewModel.coinTransactions;
            final coinHistory = widget.viewModel.coinHistory;
            final isLoading = widget.viewModel.isLoadingCoinHistory;

            return Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.78,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
              decoration: BoxDecoration(
                color: AppColors.cardWhite,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
                border: Border.all(color: AppColors.strokeBlack, width: 3.0),
                boxShadow: const [
                  BoxShadow(
                    color: AppColors.strokeBlack,
                    offset: Offset(0, -4),
                    blurRadius: 0,
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 48,
                      height: 5,
                      decoration: BoxDecoration(
                        color: AppColors.strokeBlack,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        selectedTab == 0
                            ? 'Coin History 📜'
                            : 'Payment History 💳',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: AppColors.textBlack,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF7CE),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppColors.strokeBlack,
                            width: 2.0,
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: AppColors.strokeBlack,
                              offset: Offset(2, 2),
                              blurRadius: 0,
                            ),
                          ],
                        ),
                        child: Text(
                          'Balance: ${_apiWalletBalance ?? widget.viewModel.walletCoins} 🪙',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            color: AppColors.textBlack,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setModalState(() => selectedTab = 0),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: selectedTab == 0
                                  ? const Color(0xFFFFCD38)
                                  : AppColors.background,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: AppColors.strokeBlack,
                                width: 1.8,
                              ),
                            ),
                            child: const Text(
                              'Coins',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w900,
                                color: AppColors.textBlack,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: GestureDetector(
                          onTap: () async {
                            setModalState(() => selectedTab = 1);
                            await _fetchPaymentHistory();
                            setModalState(() {});
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: selectedTab == 1
                                  ? const Color(0xFFFFCD38)
                                  : AppColors.background,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: AppColors.strokeBlack,
                                width: 1.8,
                              ),
                            ),
                            child: const Text(
                              'Payments',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w900,
                                color: AppColors.textBlack,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (selectedTab == 0 && coinHistory != null) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              vertical: 8,
                              horizontal: 10,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE8F5E9),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: AppColors.strokeBlack,
                                width: 1.8,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'TOTAL RECHARGED',
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w900,
                                    color: Color(0xFF1B5E20),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '+${coinHistory.totalCoinsPurchased} Coins',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.textBlack,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              vertical: 8,
                              horizontal: 10,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFEBEE),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: AppColors.strokeBlack,
                                width: 1.8,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'TOTAL SPENT',
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w900,
                                    color: Color(0xFFB71C1C),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '-${coinHistory.totalCoinsSpent} Coins',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.textBlack,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 16),
                  if (selectedTab == 1) ...[
                    if (_isLoadingPaymentHistory && _paymentHistory.isEmpty)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.symmetric(vertical: 36),
                          child: CircularProgressIndicator(
                            color: AppColors.strokeBlack,
                          ),
                        ),
                      )
                    else if (_paymentHistory.isEmpty)
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 32),
                          child: Column(
                            children: [
                              const Text('💳', style: TextStyle(fontSize: 36)),
                              const SizedBox(height: 8),
                              const Text(
                                'No payment records found',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textBlack,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Your Razorpay recharge attempts will appear here.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textBlack.withOpacity(0.6),
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      Flexible(
                        child: ListView.separated(
                          shrinkWrap: true,
                          physics: const BouncingScrollPhysics(),
                          itemCount: _paymentHistory.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final p = _paymentHistory[index];
                            final statusColor = p.isSuccess
                                ? const Color(0xFF1B8A3E)
                                : p.isPending
                                ? const Color(0xFFB45309)
                                : const Color(0xFFD63031);
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.background,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: AppColors.strokeBlack,
                                  width: 1.8,
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          p.description.isNotEmpty
                                              ? p.description
                                              : '${p.coins} Coins Recharge',
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.textBlack,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${p.status} • +${p.coins} Coins',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: statusColor,
                                          ),
                                        ),
                                        if (p.failureReason.isNotEmpty) ...[
                                          const SizedBox(height: 2),
                                          Text(
                                            p.failureReason,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: AppColors.textBlack
                                                  .withOpacity(0.6),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    '₹${p.amountInr}',
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w900,
                                      color: AppColors.textBlack,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                  ] else if (isLoading && txs.isEmpty)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 36),
                        child: CircularProgressIndicator(
                          color: AppColors.strokeBlack,
                        ),
                      ),
                    )
                  else if (txs.isEmpty)
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 32),
                        child: Column(
                          children: [
                            const Text('🪙', style: TextStyle(fontSize: 36)),
                            const SizedBox(height: 8),
                            const Text(
                              'No transactions found',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textBlack,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Your recharge and call coin history will appear here.',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textBlack.withOpacity(0.6),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        physics: const BouncingScrollPhysics(),
                        itemCount: txs.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final item = txs[index];
                          final title = item.description.isNotEmpty
                              ? item.description
                              : (item.isCredit
                                    ? 'Recharge Pack'
                                    : 'Call Spent');
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.background,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: AppColors.strokeBlack,
                                width: 1.8,
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        title,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.textBlack,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${item.status} • ${item.formattedDate}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.textBlack
                                              .withOpacity(0.6),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  item.formattedCoins,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w900,
                                    color: item.isCredit
                                        ? const Color(0xFF1B8A3E)
                                        : const Color(0xFFD63031),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  const SizedBox(height: 12),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  /// 2D Cute Cartoon Gold Coin Bank Icon
  Widget _buildCoinBankIcon({double size = 56}) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB), // Warm cream/yellow
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.strokeBlack, width: 2.5),
        boxShadow: const [
          BoxShadow(
            color: AppColors.strokeBlack,
            offset: Offset(2, 2),
            blurRadius: 0,
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Container(
        width: size * 0.72,
        height: size * 0.72,
        decoration: BoxDecoration(
          color: const Color(0xFFFFD54F), // Gold coin bank body
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.strokeBlack, width: 1.5),
        ),
        alignment: Alignment.center,
        child: Icon(
          Icons.account_balance_rounded,
          size: size * 0.40,
          color: const Color(0xFF5D4037),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final content = SafeArea(
      child: ListenableBuilder(
        listenable: widget.viewModel,
        builder: (context, _) {
          final displayBalance =
              _apiWalletBalance ?? widget.viewModel.walletCoins;

          return RefreshIndicator(
            color: AppColors.strokeBlack,
            onRefresh: _refreshStore,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 10,
                bottom: widget.isTab ? 130 : 32,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Top Header: [GabbyTalk Logo / Back] & [300 Coins Badge] & [History]
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Left Brand / Back Button
                      if (!widget.isTab)
                        GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: AppColors.cardWhite,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.strokeBlack,
                                width: 2.6,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: AppColors.strokeBlack,
                                  offset: Offset(3, 3),
                                  blurRadius: 0,
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.arrow_back_rounded,
                              color: AppColors.strokeBlack,
                              size: 22,
                            ),
                          ),
                        )
                      else
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF7CE),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: AppColors.strokeBlack,
                              width: 2.6,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: AppColors.strokeBlack,
                                offset: Offset(3, 3),
                                blurRadius: 0,
                              ),
                            ],
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text('🪙', style: TextStyle(fontSize: 15)),
                              SizedBox(width: 6),
                              Text(
                                'Coins Store',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -0.3,
                                  color: AppColors.textBlack,
                                ),
                              ),
                            ],
                          ),
                        ),

                      // Right Group: [Coins Badge] & [History Button]
                      Row(
                        children: [
                          // 300 Coins Badge (Pill with 3px black border & hard shadow)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFC5EBAA), // Pastel mint
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: AppColors.strokeBlack,
                                width: 2.6,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: AppColors.strokeBlack,
                                  offset: Offset(3, 3),
                                  blurRadius: 0,
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text(
                                  '🪙',
                                  style: TextStyle(fontSize: 14),
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  '$displayBalance coins',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.textBlack,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),

                          // History 📜 Button
                          GestureDetector(
                            onTap: _showHistoryBottomSheet,
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFF7CE),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColors.strokeBlack,
                                  width: 2.4,
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: AppColors.strokeBlack,
                                    offset: Offset(2.5, 2.5),
                                    blurRadius: 0,
                                  ),
                                ],
                              ),
                              child: const Center(
                                child: Text(
                                  '📜',
                                  style: TextStyle(fontSize: 16),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),

                  // 2. Main Top Card: Vivid Purple-to-Pink Gradient Wallet Card
                  Container(
                    width: double.infinity,
                    height: 185,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFF8338EC), // Vivid Purple
                          Color(0xFFFF006E), // Vivid Pink
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(
                        color: AppColors.strokeBlack,
                        width: 3.0, // 3px black border
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: AppColors.strokeBlack,
                          offset: Offset(4, 4), // Hard offset drop shadow
                          blurRadius: 0,
                        ),
                      ],
                    ),
                    child: Stack(
                      children: [
                        // Translucent Coin Bank Watermark in Background
                        Positioned(
                          right: -10,
                          top: -10,
                          bottom: -10,
                          child: Opacity(
                            opacity: 0.16,
                            child: Container(
                              width: 140,
                              height: 140,
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                              alignment: Alignment.center,
                              child: const Icon(
                                Icons.account_balance_rounded,
                                size: 80,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),

                        // Content inside Wallet Card
                        Padding(
                          padding: const EdgeInsets.all(22),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              // Top Row: Premium Wallet Pill
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.28),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: Colors.white.withOpacity(0.4),
                                        width: 1.5,
                                      ),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.account_balance_wallet_rounded,
                                          color: Colors.white,
                                          size: 16,
                                        ),
                                        SizedBox(width: 6),
                                        Text(
                                          'WALLET BALANCE',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w900,
                                            color: Colors.white,
                                            letterSpacing: 0.8,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Text(
                                    '✨',
                                    style: TextStyle(fontSize: 18),
                                  ),
                                ],
                              ),

                              // Balance Display: '300 Coins'
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.baseline,
                                    textBaseline: TextBaseline.alphabetic,
                                    children: [
                                      Text(
                                        '$displayBalance',
                                        style: const TextStyle(
                                          fontSize: 38,
                                          fontWeight: FontWeight.w900,
                                          color: Colors.white,
                                          letterSpacing: -0.5,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      const Text(
                                        'Coins',
                                        style: TextStyle(
                                          fontSize: 22,
                                          fontWeight: FontWeight.w800,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Ready for instant calls with verified listeners',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white.withOpacity(0.9),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 26),

                  // 3. Section Title: "SELECT COIN BUNDLE"
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'SELECT COIN BUNDLE',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          color: AppColors.textBlack.withOpacity(0.75),
                          letterSpacing: 1.2,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF7CE),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: AppColors.strokeBlack,
                            width: 1.5,
                          ),
                        ),
                        child: const Text(
                          'Instant Top-Up ⚡',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            color: AppColors.textBlack,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // 4. Coin Bundle Cards from API
                  _buildBundlesSection(),

                  const SizedBox(height: 30),
                ],
              ),
            ),
          );
        },
      ),
    );

    final bodyWithLoader = Stack(
      children: [
        content,
        if (_showLoader)
          Positioned.fill(
            child: Container(
              color: Colors.black.withOpacity(0.45),
              alignment: Alignment.center,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 28,
                  vertical: 22,
                ),
                decoration: BoxDecoration(
                  color: AppColors.cardWhite,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppColors.strokeBlack, width: 2.8),
                  boxShadow: const [
                    BoxShadow(
                      color: AppColors.strokeBlack,
                      offset: Offset(4, 4),
                      blurRadius: 0,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(
                      width: 34,
                      height: 34,
                      child: CircularProgressIndicator(
                        strokeWidth: 3.5,
                        color: AppColors.strokeBlack,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      _loaderMessage,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        color: AppColors.textBlack,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );

    if (widget.isTab) {
      return bodyWithLoader;
    }
    return Scaffold(
      backgroundColor: const Color(0xFFFBF8EE),
      body: NeoBackground(child: bodyWithLoader),
    );
  }

  Widget _buildBundlesSection() {
    if (_isLoadingBundles && _bundles.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 42),
        decoration: BoxDecoration(
          color: AppColors.cardWhite,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.strokeBlack, width: 3.0),
          boxShadow: const [
            BoxShadow(
              color: AppColors.strokeBlack,
              offset: Offset(4, 4),
              blurRadius: 0,
            ),
          ],
        ),
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 32,
              height: 32,
              child: CircularProgressIndicator(
                strokeWidth: 3.2,
                color: AppColors.strokeBlack,
              ),
            ),
            SizedBox(height: 12),
            Text(
              'Loading coin bundles...',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: AppColors.textBlack,
              ),
            ),
          ],
        ),
      );
    }

    if (_bundlesError != null && _bundles.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
        decoration: BoxDecoration(
          color: AppColors.cardWhite,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.strokeBlack, width: 3.0),
          boxShadow: const [
            BoxShadow(
              color: AppColors.strokeBlack,
              offset: Offset(4, 4),
              blurRadius: 0,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('🪙', style: TextStyle(fontSize: 32)),
            const SizedBox(height: 8),
            Text(
              _bundlesError!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: AppColors.textBlack,
              ),
            ),
            const SizedBox(height: 14),
            GestureDetector(
              onTap: _fetchBundles,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF7CE),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.strokeBlack, width: 2.2),
                  boxShadow: const [
                    BoxShadow(
                      color: AppColors.strokeBlack,
                      offset: Offset(2, 2),
                      blurRadius: 0,
                    ),
                  ],
                ),
                child: const Text(
                  'Retry',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w900,
                    color: AppColors.textBlack,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (_bundles.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
        decoration: BoxDecoration(
          color: AppColors.cardWhite,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.strokeBlack, width: 3.0),
          boxShadow: const [
            BoxShadow(
              color: AppColors.strokeBlack,
              offset: Offset(4, 4),
              blurRadius: 0,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('🪙', style: TextStyle(fontSize: 32)),
            const SizedBox(height: 8),
            const Text(
              'No coin bundles available',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: AppColors.textBlack,
              ),
            ),
            const SizedBox(height: 12),
            GestureDetector(
              onTap: _fetchBundles,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF7CE),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.strokeBlack, width: 2.2),
                ),
                child: const Text(
                  'Refresh',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w900,
                    color: AppColors.textBlack,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final List<Widget> rows = [];
    final List<CoinBundle> pendingCompact = [];

    void flushCompactPair() {
      if (pendingCompact.length == 2) {
        final first = pendingCompact[0];
        final second = pendingCompact[1];
        rows.add(
          Row(
            children: [
              Expanded(child: _buildBundleCard(first)),
              const SizedBox(width: 14),
              Expanded(child: _buildBundleCard(second)),
            ],
          ),
        );
        rows.add(const SizedBox(height: 14));
        pendingCompact.clear();
      }
    }

    for (final bundle in _bundles) {
      final hasSubtitle =
          bundle.subtitle != null && bundle.subtitle!.trim().isNotEmpty;
      if (hasSubtitle) {
        if (pendingCompact.length == 1) {
          rows.add(_buildFeaturedBundleCard(pendingCompact.removeAt(0)));
          rows.add(const SizedBox(height: 14));
        }
        rows.add(_buildFeaturedBundleCard(bundle));
        rows.add(const SizedBox(height: 14));
      } else {
        pendingCompact.add(bundle);
        flushCompactPair();
      }
    }

    if (pendingCompact.length == 1) {
      rows.add(_buildFeaturedBundleCard(pendingCompact.removeAt(0)));
      rows.add(const SizedBox(height: 14));
    }

    if (rows.isNotEmpty) {
      rows.removeLast();
    }

    return Column(children: rows);
  }

  Color _badgeBackgroundColor(String badgeText) {
    if (badgeText.toUpperCase() == 'BEST VALUE') {
      return const Color(0xFFE84393); // Hot pink for best value
    }
    return const Color(0xFF7047EB); // Purple pill for popular / others
  }

  /// Grid Bundle Card (Pastel Yellow / Light Blue with 3px black outline & hard shadow)
  Widget _buildBundleCard(CoinBundle bundle) {
    final badge = bundle.badgeText?.trim();
    return GestureDetector(
      onTap: () => _onSelectBundle(bundle),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            height: 195,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            decoration: BoxDecoration(
              color: bundle.cardColor,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: AppColors.strokeBlack,
                width: 3.0, // 3px black border
              ),
              boxShadow: const [
                BoxShadow(
                  color: AppColors.strokeBlack,
                  offset: Offset(4, 4), // Hard shadow
                  blurRadius: 0,
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const SizedBox(height: 2),
                // 2D Gold Coin Bank Icon
                _buildCoinBankIcon(size: 52),

                // Coins Amount / Title from API
                Text(
                  bundle.displayTitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: AppColors.textBlack,
                  ),
                ),

                // Price Pill: '₹ 1' / '₹ 580'
                Container(
                  width: double.infinity,
                  height: 42,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppColors.strokeBlack,
                      width: 2.6, // 3px style outline
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: AppColors.strokeBlack,
                        offset: Offset(2.5, 2.5),
                        blurRadius: 0,
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '₹ ${bundle.priceRupees}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: AppColors.textBlack,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Pill Badge (e.g. POPULAR)
          if (badge != null && badge.isNotEmpty)
            Positioned(
              top: -9,
              right: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 3.5,
                ),
                decoration: BoxDecoration(
                  color: _badgeBackgroundColor(badge),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.strokeBlack, width: 2.0),
                  boxShadow: const [
                    BoxShadow(
                      color: AppColors.strokeBlack,
                      offset: Offset(1.5, 1.5),
                      blurRadius: 0,
                    ),
                  ],
                ),
                child: Text(
                  badge,
                  style: const TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Featured Bundle Card (Pink - Best Value with 3px black outline & hard shadow)
  Widget _buildFeaturedBundleCard(CoinBundle bundle) {
    final badge = bundle.badgeText?.trim();
    final subtitle = bundle.subtitle?.trim();
    return GestureDetector(
      onTap: () => _onSelectBundle(bundle),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            decoration: BoxDecoration(
              color: bundle.cardColor, // Pink
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: AppColors.strokeBlack,
                width: 3.0, // 3px black border
              ),
              boxShadow: const [
                BoxShadow(
                  color: AppColors.strokeBlack,
                  offset: Offset(4, 4), // Hard shadow
                  blurRadius: 0,
                ),
              ],
            ),
            child: Row(
              children: [
                // 2D Gold Coin Bank Icon
                _buildCoinBankIcon(size: 60),
                const SizedBox(width: 16),

                // Details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        bundle.displayTitle,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: AppColors.textBlack,
                        ),
                      ),
                      if (subtitle != null && subtitle.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textBlack.withOpacity(0.7),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 12),

                // Price Pill: '₹ 999'
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: AppColors.strokeBlack,
                      width: 2.6,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: AppColors.strokeBlack,
                        offset: Offset(2.5, 2.5),
                        blurRadius: 0,
                      ),
                    ],
                  ),
                  child: Text(
                    '₹ ${bundle.priceRupees}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: AppColors.textBlack,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Pill Badge (e.g. BEST VALUE)
          if (badge != null && badge.isNotEmpty)
            Positioned(
              top: -9,
              right: 14,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 3.5,
                ),
                decoration: BoxDecoration(
                  color: _badgeBackgroundColor(badge),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.strokeBlack, width: 2.0),
                  boxShadow: const [
                    BoxShadow(
                      color: AppColors.strokeBlack,
                      offset: Offset(1.5, 1.5),
                      blurRadius: 0,
                    ),
                  ],
                ),
                child: Text(
                  badge,
                  style: const TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
