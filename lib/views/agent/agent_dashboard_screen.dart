// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_typography.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/cartoon_theme.dart';
import '../../data/repositories/auth_api_repository.dart';
import '../../viewmodels/agent_dashboard_view_model.dart';

import '../splash/splash_screen.dart';
import 'agent_profile_screen.dart';
import 'agent_recent_calls_screen.dart';

class AgentDashboardScreen extends StatefulWidget {
  const AgentDashboardScreen({super.key});

  @override
  State<AgentDashboardScreen> createState() => _AgentDashboardScreenState();
}

class _AgentDashboardScreenState extends State<AgentDashboardScreen>
    with WidgetsBindingObserver {
  late final AgentDashboardViewModel _viewModel;
  late final TextEditingController _displayNameController;
  late final TextEditingController _languagesController;
  late final TextEditingController _bioController;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _viewModel = AgentDashboardViewModel(authRepository: AuthApiRepository());
    _displayNameController = TextEditingController(
      text: _viewModel.displayName,
    );
    _languagesController = TextEditingController(text: _viewModel.languages);
    _bioController = TextEditingController(text: _viewModel.bio);

    _viewModel.addListener(_syncControllersWithViewModel);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      debugPrint(
        '📱 [AgentDashboard] App resumed from background -> checking pending incoming calls and syncing stats',
      );
      _viewModel.checkPendingIncomingCallsAndRefresh();
    }
  }

  bool _wasIncomingCall = false;

  void _syncControllersWithViewModel() {
    if (_viewModel.hasIncomingCall && !_wasIncomingCall) {
      _wasIncomingCall = true;
      HapticFeedback.vibrate();
      SystemSound.play(SystemSoundType.alert);
    } else if (!_viewModel.hasIncomingCall) {
      _wasIncomingCall = false;
    }

    if (_displayNameController.text != _viewModel.displayName &&
        _viewModel.displayName.isNotEmpty) {
      _displayNameController.text = _viewModel.displayName;
    }
    if (_languagesController.text != _viewModel.languages &&
        _viewModel.languages.isNotEmpty) {
      _languagesController.text = _viewModel.languages;
    }
    if (_bioController.text != _viewModel.bio && _viewModel.bio.isNotEmpty) {
      _bioController.text = _viewModel.bio;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _viewModel.removeListener(_syncControllersWithViewModel);
    _displayNameController.dispose();
    _languagesController.dispose();
    _bioController.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  void _onLogout() async {
    try {
      await _viewModel.logout();
    } catch (_) {
    } finally {
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => const SplashScreen()),
          (route) => false,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // 1. Top-Right Soft Sage Circle
          Positioned(
            top: -65,
            right: -60,
            child: Container(
              width: 270,
              height: 270,
              decoration: const BoxDecoration(
                color: Color(0xFFC3E2A0),
                shape: BoxShape.circle,
              ),
            ),
          ),

          // 2. Middle-Left Warm Peach Circle
          Positioned(
            top: 270,
            left: -90,
            child: Container(
              width: 260,
              height: 260,
              decoration: const BoxDecoration(
                color: Color(0xFFE8D4AF),
                shape: BoxShape.circle,
              ),
            ),
          ),

          // 3. Bottom-Right Subtle Soft Lime Glow Circle
          Positioned(
            top: 500,
            right: -80,
            child: Container(
              width: 240,
              height: 240,
              decoration: const BoxDecoration(
                color: Color(0xFFCEF17D),
                shape: BoxShape.circle,
              ),
            ),
          ),

          // Main Content
          SafeArea(
            bottom: false,
            child: ListenableBuilder(
              listenable: _viewModel,
              builder: (context, _) {
                return Column(
                  children: [
                    // Top App Bar
                    _buildAgentTopBar(),

                    // Shared Agent Profile Card
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20.0),
                      child: _buildAgentProfileCard(),
                    ),
                    const SizedBox(height: 12),

                    // Active Tab Body
                    Expanded(
                      child: IndexedStack(
                        index: _viewModel.activeTab,
                        children: [
                          _buildWorkbenchTab(),
                          _buildEarningsTab(),
                          _buildAgentFormTab(),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),

          // Floating Bottom Navigation Bar (3 items)
          Positioned(
            left: 20,
            right: 20,
            bottom: 16,
            child: SafeArea(
              top: false,
              child: ListenableBuilder(
                listenable: _viewModel,
                builder: (context, _) => _buildFloatingBottomNav(),
              ),
            ),
          ),

          // Centered Circular Progress Indicator when loading API
          ListenableBuilder(
            listenable: _viewModel,
            builder: (context, _) {
              if (!_viewModel.isLoading) return const SizedBox.shrink();
              return Container(
                color: Colors.black.withOpacity(0.25),
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: AppColors.cardWhite,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppColors.strokeBlack,
                        width: 2.2,
                      ),
                      boxShadow: AppTheme.neoShadow(offset: const Offset(4, 4)),
                    ),
                    child: const CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(
                        AppColors.primary,
                      ),
                      strokeWidth: 3.5,
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // Top App Bar: GABY TALK AGENT + DUTY TOGGLE
  Widget _buildAgentTopBar() {
    return Padding(
      padding: const EdgeInsets.only(left: 20, right: 20, top: 8, bottom: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Brand Logo: GabyTalk [AGENT]
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                'assets/images/gaby_banner.png',
                height: 28,
                fit: BoxFit.contain,
              ),
              const SizedBox(width: 8),
              CartoonBadge.agent(),
            ],
          ),

          // Right Controls: Refresh Button + DUTY Pill
          Row(
            children: [
              GestureDetector(
                onTap: () => _viewModel.refresh(),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.cardWhite,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.strokeBlack,
                      width: 2.5,
                    ),
                    boxShadow: AppTheme.neoShadow(
                      offset: const Offset(2.5, 2.5),
                    ),
                  ),
                  child: const Icon(
                    Icons.refresh_rounded,
                    size: 18,
                    color: AppColors.strokeBlack,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: _viewModel.isTogglingDuty ? null : _viewModel.toggleDuty,
                child: Opacity(
                  opacity: _viewModel.isTogglingDuty ? 0.6 : 1.0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.cardWhite,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppColors.strokeBlack,
                        width: 2.5,
                      ),
                      boxShadow: AppTheme.neoShadow(
                        offset: const Offset(2.5, 2.5),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 9,
                          height: 9,
                          decoration: BoxDecoration(
                            color: _viewModel.isDutyOn
                                ? AppColors.successGreen
                                : AppColors.errorRed,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _viewModel.isDutyOn ? 'DUTY: ON' : 'DUTY: OFF',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.4,
                            color: AppColors.textBlack,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Shared Agent Profile Card (Soft Lavender #E8EBFD)
  Widget _buildAgentProfileCard() {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => AgentProfileScreen(viewModel: _viewModel),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: const Color(0xFFE8EBFD), // Soft Lavender
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.strokeBlack, width: 3.0),
          boxShadow: AppTheme.neoShadow(offset: const Offset(4.0, 4.0)),
        ),
        child: Column(
          children: [
            // Top Row: Avatar, Name, Rating
            Row(
              children: [
                // Avatar with Profile Image or Headset Icon
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF3C4), // Light Yellow
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.strokeBlack,
                      width: 2.5,
                    ),
                  ),
                  child: ClipOval(
                    child:
                        (_viewModel.profilePicture != null &&
                            _viewModel.profilePicture!.isNotEmpty &&
                            _viewModel.profilePicture!.startsWith('http'))
                        ? Image.network(
                            _viewModel.profilePicture!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const Icon(
                              Icons.headset_mic_rounded,
                              size: 28,
                              color: AppColors.strokeBlack,
                            ),
                          )
                        : const Icon(
                            Icons.headset_mic_rounded,
                            size: 28,
                            color: AppColors.strokeBlack,
                          ),
                  ),
                ),
                const SizedBox(width: 12),

                // Name & Profession
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              _viewModel.agentName,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.3,
                                color: AppColors.textBlack,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 5),
                          const Icon(
                            Icons.verified_rounded,
                            size: 18,
                            color: Color(0xFF2563EB), // Verified check
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(
                                0xFFFFF3C4,
                              ), // Light Yellow PRO pill
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: AppColors.strokeBlack,
                                width: 1.8,
                              ),
                            ),
                            child: const Text(
                              'PRO',
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.5,
                                color: AppColors.textBlack,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _viewModel.profession,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textBlack.withOpacity(0.85),
                        ),
                      ),
                    ],
                  ),
                ),

                // Catchy Neo Rating Badge (Yellow Amber #FFF3C4)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF3C4), // Light Yellow
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.strokeBlack,
                      width: 2.0,
                    ),
                    boxShadow: AppTheme.neoShadow(
                      offset: const Offset(2.0, 2.0),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.star_rounded,
                        size: 16,
                        color: Color(0xFFE67E22),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _viewModel.rating.toStringAsFixed(1),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          color: AppColors.textBlack,
                          letterSpacing: 0.2,
                        ),
                      ),
                      if (_viewModel.ratingData != null &&
                          _viewModel.ratingData!.totalReviews > 0) ...[
                        const SizedBox(width: 3),
                        Text(
                          '(${_viewModel.ratingData!.totalReviews})',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textBlack.withOpacity(0.75),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Solid Charcoal Divider
            Container(
              height: 1.5,
              color: AppColors.strokeBlack.withOpacity(0.2),
            ),
            const SizedBox(height: 12),

            // 3-Column Metric Counters
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildMetricColumn('TOTAL CALLS', '${_viewModel.totalCalls}'),
                Container(
                  height: 26,
                  width: 1.5,
                  color: AppColors.strokeBlack.withOpacity(0.2),
                ),
                _buildMetricColumn(
                  'TOTAL EARNED',
                  _viewModel.formattedTotalEarnedBalance,
                  valueColor: const Color(0xFF00A79D),
                ),
                Container(
                  height: 26,
                  width: 1.5,
                  color: AppColors.strokeBlack.withOpacity(0.2),
                ),
                _buildMetricColumn('TOTAL DURATION', _viewModel.dutyTime),
              ],
            ),
            const SizedBox(height: 14),

            // View Profile & Caller Reviews Pill Button
            Container(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 14),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF3C4), // Light Yellow
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.strokeBlack, width: 2.0),
                boxShadow: AppTheme.neoShadow(offset: const Offset(2.0, 2.0)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.stars_rounded,
                    size: 15,
                    color: Color(0xFFE67E22),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      _viewModel.ratingData != null &&
                              _viewModel.ratingData!.totalReviews > 0
                          ? 'VIEW ${_viewModel.rating.toStringAsFixed(1)} RATING & ${_viewModel.ratingData!.totalReviews} REVIEWS →'
                          : 'VIEW PROFILE & CALLER REVIEWS →',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.3,
                        color: AppColors.textBlack,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricColumn(String title, String value, {Color? valueColor}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 9,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.5,
            color: AppColors.textBlack,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w900,
            color: valueColor ?? AppColors.textBlack,
          ),
        ),
      ],
    );
  }

  // TAB 0: Active Call Workbench
  Widget _buildWorkbenchTab() {
    return RefreshIndicator(
      color: AppColors.primary,
      backgroundColor: AppColors.cardWhite,
      onRefresh: () => _viewModel.refresh(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: const EdgeInsets.only(
          left: 20,
          right: 20,
          top: 4,
          bottom: 130,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),

            // Recent Sessions Section Header with View All button
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Recent Handled Calls',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: AppColors.textBlack,
                  ),
                ),
                if (_viewModel.handledSessions.length > 4)
                  GestureDetector(
                    onTap: _openAllHandledCallsScreen,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF3C4),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppColors.strokeBlack,
                          width: 1.8,
                        ),
                        boxShadow: AppTheme.neoShadow(
                          offset: const Offset(2, 2),
                        ),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'View All',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              color: AppColors.textBlack,
                            ),
                          ),
                          SizedBox(width: 4),
                          Icon(
                            Icons.arrow_forward_rounded,
                            size: 14,
                            color: AppColors.textBlack,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),

            // Session Cards (show latest 4 on Home)
            if (_viewModel.handledSessions.isEmpty)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 24,
                ),
                decoration: BoxDecoration(
                  color: AppColors.cardWhite,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppColors.strokeBlack, width: 2.0),
                  boxShadow: AppTheme.neoShadow(offset: const Offset(3, 3)),
                ),
                alignment: Alignment.center,
                child: Column(
                  children: [
                    const Icon(
                      Icons.history_toggle_off_rounded,
                      size: 36,
                      color: AppColors.textBlack,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'No Call Sessions Yet',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: AppColors.textBlack,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Keep your DUTY ON to receive incoming calls from users!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textBlack.withOpacity(0.7),
                      ),
                    ),
                  ],
                ),
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _viewModel.handledSessions.length > 4
                    ? 4
                    : _viewModel.handledSessions.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final session = _viewModel.handledSessions[index];
                  return _buildHandledSessionCard(session);
                },
              ),
          ],
        ),
      ),
    );
  }

  void _openAllHandledCallsScreen() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AgentRecentCallsScreen(viewModel: _viewModel),
      ),
    );
  }

  Widget _buildHandledSessionCard(HandledSession session) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.strokeBlack, width: 2.0),
        boxShadow: AppTheme.neoShadow(offset: const Offset(3, 3)),
      ),
      child: Row(
        children: [
          // Avatar based on caller_gender
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: session.isFemale
                  ? const Color(0xFFFFF0F5)
                  : const Color(0xFFF0F9FF),
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.strokeBlack, width: 1.6),
            ),
            child: ClipOval(
              child:
                  (session.callerAvatar != null &&
                      session.callerAvatar!.startsWith('http'))
                  ? Image.network(
                      session.callerAvatar!,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                          Image.asset(session.avatarAsset, fit: BoxFit.cover),
                    )
                  : Image.asset(
                      session.avatarAsset,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => const Icon(
                        Icons.person,
                        color: AppColors.strokeBlack,
                        size: 24,
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 14),
          // Name and call details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  session.clientName,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: AppColors.textBlack,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${session.callType} • ${session.duration}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF4A4E69),
                  ),
                ),
              ],
            ),
          ),

          // Right side: Earned Amount & Timestamp
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '+${session.formattedEarnedAmount}',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF06D6A0),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                session.timeAgo,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF7E849E),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // TAB 2: Agent Profile / Form Configuration
  Widget _buildAgentFormTab() {
    return RefreshIndicator(
      color: AppColors.primary,
      backgroundColor: AppColors.cardWhite,
      onRefresh: () => _viewModel.refresh(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: const EdgeInsets.only(
          left: 20,
          right: 20,
          top: 4,
          bottom: 130,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // GABY TALK AGENT PROFILE Pill Badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.accentLavender,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.strokeBlack, width: 1.8),
                boxShadow: AppTheme.neoShadow(offset: const Offset(2, 2)),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.person_outline_rounded,
                    size: 14,
                    color: AppColors.strokeBlack,
                  ),
                  SizedBox(width: 6),
                  Text(
                    'GABY TALK AGENT PROFILE',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.8,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Title & Subtitle
            const Text(
              'Agent Profile & Preferences',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: AppColors.textBlack,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Update your display name, service profession, spoken languages, and bio displayed to users.',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textBlack,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 16),

            // White Form Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.cardWhite,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: AppColors.strokeBlack, width: 2.2),
                boxShadow: AppTheme.neoShadow(offset: const Offset(3.5, 3.5)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // AGENT DISPLAY NAME
                  const Text(
                    'AGENT DISPLAY NAME',
                    style: AppTypography.labelUppercase,
                  ),
                  const SizedBox(height: 8),
                  _buildFormField(
                    controller: _displayNameController,
                    icon: Icons.person_outline_rounded,
                    hintText: 'Display name',
                    onChanged: _viewModel.setDisplayName,
                  ),
                  const SizedBox(height: 18),

                  // SERVICE CATEGORY & PROFESSION (VIEW ONLY)
                  const Text(
                    'SERVICE PROFESSION',
                    style: AppTypography.labelUppercase,
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppColors.strokeBlack,
                        width: 2.0,
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.work_outline_rounded,
                          size: 20,
                          color: AppColors.textBlack,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _viewModel.profession.isNotEmpty
                                ? _viewModel.profession
                                : 'General',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                              color: AppColors.textBlack,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE2E8F0),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'Assigned',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF475569),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // LANGUAGES SPOKEN
                  const Text(
                    'LANGUAGES SPOKEN',
                    style: AppTypography.labelUppercase,
                  ),
                  const SizedBox(height: 8),
                  _buildFormField(
                    controller: _languagesController,
                    icon: Icons.language_rounded,
                    hintText: 'e.g. English, Hindi, Spanish',
                    onChanged: _viewModel.setLanguages,
                  ),
                  const SizedBox(height: 18),

                  // AGENT BIO & SERVICE DESCRIPTION
                  const Text(
                    'AGENT BIO & SERVICE DESCRIPTION',
                    style: AppTypography.labelUppercase,
                  ),
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.cardWhite,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppColors.strokeBlack,
                        width: 2.0,
                      ),
                    ),
                    child: TextField(
                      controller: _bioController,
                      maxLines: 4,
                      onChanged: _viewModel.setBio,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: AppColors.textBlack,
                        height: 1.35,
                      ),
                      decoration: const InputDecoration(
                        hintText: 'Enter your bio...',
                        filled: true,
                        fillColor: Colors.transparent,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        contentPadding: EdgeInsets.all(16),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Save Profile Changes Button
                  GestureDetector(
                    onTap: () async {
                      await _viewModel.submitDutyForm();
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Profile Changes Saved! âœ¨'),
                            duration: Duration(seconds: 2),
                          ),
                        );
                      }
                    },
                    child: Container(
                      width: double.infinity,
                      height: 54,
                      decoration: BoxDecoration(
                        color: AppColors.strokeBlack,
                        borderRadius: BorderRadius.circular(26),
                        border: Border.all(
                          color: AppColors.strokeBlack,
                          width: 2.0,
                        ),
                        boxShadow: AppTheme.neoShadow(
                          offset: const Offset(3, 3),
                        ),
                      ),
                      alignment: Alignment.center,
                      child: _viewModel.isLoading
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2.5,
                              ),
                            )
                          : const Text(
                              'Save Profile Changes',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 15,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Account Actions / Logout Section Card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.cardWhite,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppColors.strokeBlack, width: 2.2),
                boxShadow: AppTheme.neoShadow(offset: const Offset(3.5, 3.5)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'ACCOUNT ACTIONS',
                    style: AppTypography.labelUppercase,
                  ),
                  const SizedBox(height: 12),
                  GestureDetector(
                    onTap: () {
                      showDialog(
                        context: context,
                        builder: (context) => AlertDialog(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                            side: const BorderSide(
                              color: AppColors.strokeBlack,
                              width: 2.2,
                            ),
                          ),
                          title: const Text(
                            'Log Out?',
                            style: TextStyle(fontWeight: FontWeight.w900),
                          ),
                          content: const Text(
                            'Are you sure you want to log out of your Gaby Talk Agent account?',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text(
                                'Cancel',
                                style: TextStyle(
                                  color: AppColors.textBlack,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                Navigator.pop(context);
                                _onLogout();
                              },
                              child: const Text(
                                'Log Out',
                                style: TextStyle(
                                  color: AppColors.errorRed,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                    child: Container(
                      width: double.infinity,
                      height: 50,
                      decoration: BoxDecoration(
                        color: const Color(
                          0xFFFFD1E3,
                        ), // Soft pink Neo Brutalist
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: AppColors.strokeBlack,
                          width: 2.0,
                        ),
                        boxShadow: AppTheme.neoShadow(
                          offset: const Offset(2.5, 2.5),
                        ),
                      ),
                      alignment: Alignment.center,
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.logout_rounded,
                            size: 20,
                            color: AppColors.strokeBlack,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Log Out of Agent Account',
                            style: TextStyle(
                              fontSize: 14,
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
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFormField({
    required TextEditingController controller,
    required IconData icon,
    required String hintText,
    required ValueChanged<String> onChanged,
  }) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.strokeBlack, width: 2.0),
      ),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        textAlignVertical: TextAlignVertical.center,
        style: const TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: 15,
          color: AppColors.textBlack,
        ),
        decoration: InputDecoration(
          hintText: hintText,
          filled: true,
          fillColor: Colors.transparent,
          prefixIcon: Icon(icon, color: AppColors.strokeBlack, size: 22),
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
        ),
      ),
    );
  }

  // TAB 1: Agent Earnings Ledger
  Widget _buildEarningsTab() {
    return RefreshIndicator(
      color: AppColors.primary,
      backgroundColor: AppColors.cardWhite,
      onRefresh: () => _viewModel.refresh(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: const EdgeInsets.only(
          left: 20,
          right: 20,
          top: 4,
          bottom: 130,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 8),

            // AGENT EARNINGS LEDGER Pill Badge
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF3C4),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.strokeBlack, width: 1.8),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.account_balance_wallet_rounded,
                      size: 14,
                      color: AppColors.textBlack,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'AGENT EARNINGS LEDGER',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.5,
                        color: AppColors.textBlack,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Total Balance Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.cardWhite,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppColors.strokeBlack, width: 2.2),
                boxShadow: AppTheme.neoShadow(offset: const Offset(3.5, 3.5)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'TOTAL EARNED BALANCE',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.8,
                      color: AppColors.textBlack,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        _viewModel.formattedTotalEarnedBalance,
                        style: const TextStyle(
                          fontSize: 36,
                          fontWeight: FontWeight.w900,
                          color: AppColors.textBlack,
                          height: 1.0,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (_viewModel.totalEarnedBalance < 500 &&
                      _viewModel.totalCoinBalance < 25000)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF3C4),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: AppColors.strokeBlack,
                          width: 1.2,
                        ),
                      ),
                      child: Text(
                        'Minimum ₹500 required to request payout (Current: ${_viewModel.formattedTotalEarnedBalance})',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textBlack,
                        ),
                      ),
                    ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const SizedBox(),
                      GestureDetector(
                        onTap:
                            (_viewModel.totalEarnedBalance < 500 &&
                                _viewModel.totalCoinBalance < 25000)
                            ? null
                            : () => _showPayoutCheckoutBottomSheet(context),
                        child: Opacity(
                          opacity:
                              (_viewModel.totalEarnedBalance >= 500 ||
                                  _viewModel.totalCoinBalance >= 25000)
                              ? 1.0
                              : 0.75,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.strokeBlack,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: AppColors.strokeBlack,
                                width: 1.5,
                              ),
                              boxShadow:
                                  (_viewModel.totalEarnedBalance >= 500 ||
                                      _viewModel.totalCoinBalance >= 25000)
                                  ? AppTheme.neoShadow(
                                      offset: const Offset(2, 2),
                                    )
                                  : null,
                            ),
                            child: const Text(
                              'Request Payout',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Bank Transfer & UPI • Payouts processed weekly',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textBlack.withOpacity(0.8),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Payout Requests & Checkout History Section
            if (_viewModel.payouts.isNotEmpty) ...[
              const Text(
                'Payouts & Checkout History',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: AppColors.textBlack,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                decoration: BoxDecoration(
                  color: AppColors.cardWhite,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.strokeBlack, width: 2.2),
                  boxShadow: AppTheme.neoShadow(offset: const Offset(3.5, 3.5)),
                ),
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _viewModel.payouts.length,
                  separatorBuilder: (context, index) => const Divider(
                    height: 1,
                    thickness: 1.2,
                    color: Color(0xFFE2E4EB),
                  ),
                  itemBuilder: (context, index) {
                    final payout = _viewModel.payouts[index];
                    Color statusColor = const Color(0xFFFFB703);
                    if (payout.isCompleted) {
                      statusColor = const Color(0xFF22C55E);
                    } else if (payout.isFailed) {
                      statusColor = const Color(0xFFEF476F);
                    } else if (payout.isProcessing) {
                      statusColor = const Color(0xFF3A86FF);
                    }

                    return Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 14,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    payout.formattedAmount,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w900,
                                      color: AppColors.textBlack,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: statusColor.withOpacity(0.15),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: statusColor,
                                        width: 1.2,
                                      ),
                                    ),
                                    child: Text(
                                      payout.status.toUpperCase(),
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w900,
                                        color: statusColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${payout.payoutMethod?.toUpperCase() ?? "UPI"} • ${payout.formattedDate}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF7E849E),
                                ),
                              ),
                            ],
                          ),
                          if (payout.upiId != null && payout.upiId!.isNotEmpty)
                            Text(
                              payout.upiId!,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textBlack,
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 20),
            ],

            // Earnings History Section
            const Text(
              'Earnings History',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: AppColors.textBlack,
              ),
            ),
            const SizedBox(height: 12),

            // Earnings Ledger Card or Empty State
            if (_viewModel.earningsHistory.isEmpty)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 28,
                ),
                decoration: BoxDecoration(
                  color: AppColors.cardWhite,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.strokeBlack, width: 2.2),
                  boxShadow: AppTheme.neoShadow(offset: const Offset(3.5, 3.5)),
                ),
                alignment: Alignment.center,
                child: Column(
                  children: [
                    const Icon(
                      Icons.account_balance_wallet_outlined,
                      size: 38,
                      color: AppColors.textBlack,
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'No Earnings Yet',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: AppColors.textBlack,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Complete calls with users to start earning and see your payout history here.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textBlack.withOpacity(0.7),
                      ),
                    ),
                  ],
                ),
              )
            else
              Container(
                decoration: BoxDecoration(
                  color: AppColors.cardWhite,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.strokeBlack, width: 2.2),
                  boxShadow: AppTheme.neoShadow(offset: const Offset(3.5, 3.5)),
                ),
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _viewModel.earningsHistory.length,
                  separatorBuilder: (context, index) => const Divider(
                    height: 1,
                    thickness: 1.2,
                    color: Color(0xFFE2E4EB),
                  ),
                  itemBuilder: (context, index) {
                    final entry = _viewModel.earningsHistory[index];
                    return Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 16,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                entry.title,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.textBlack,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                entry.timestamp,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF7E849E),
                                ),
                              ),
                            ],
                          ),
                          Text(
                            '+${entry.formattedAmount}',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF06D6A0),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  // Floating Bottom Navigation Bar (3 items)
  Widget _buildFloatingBottomNav() {
    return Container(
      height: 66,
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: BorderRadius.circular(34),
        border: Border.all(color: AppColors.strokeBlack, width: 2.2),
        boxShadow: AppTheme.neoShadow(offset: const Offset(3.5, 3.5)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildNavItem(
            index: 0,
            icon: Icons.headset_mic_rounded,
            label: 'Workbench',
          ),
          _buildNavItem(
            index: 1,
            icon: Icons.account_balance_wallet_rounded,
            label: 'Earnings',
          ),
          _buildNavItem(index: 2, icon: Icons.person_rounded, label: 'Profile'),
        ],
      ),
    );
  }

  Widget _buildNavItem({
    required int index,
    required IconData icon,
    required String label,
  }) {
    final isSelected = _viewModel.activeTab == index;

    return GestureDetector(
      onTap: () => _viewModel.setTab(index),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.accentLavender : Colors.transparent,
          borderRadius: BorderRadius.circular(22),
          border: isSelected
              ? Border.all(color: AppColors.strokeBlack, width: 1.8)
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 20, color: AppColors.strokeBlack),
            if (isSelected) ...[
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  color: AppColors.textBlack,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showPayoutCheckoutBottomSheet(BuildContext context) {
    final upiController = TextEditingController();
    final accountController = TextEditingController();
    final ifscController = TextEditingController();
    String selectedMethod = 'upi';
    bool isSubmitting = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (bottomSheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: const BoxDecoration(
                  color: AppColors.cardWhite,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
                  border: Border(
                    top: BorderSide(color: AppColors.strokeBlack, width: 2.5),
                    left: BorderSide(color: AppColors.strokeBlack, width: 2.5),
                    right: BorderSide(color: AppColors.strokeBlack, width: 2.5),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 44,
                        height: 5,
                        decoration: BoxDecoration(
                          color: AppColors.strokeBlack.withOpacity(0.3),
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Payout Checkout',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: AppColors.textBlack,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF3C4),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColors.strokeBlack,
                              width: 1.2,
                            ),
                          ),
                          child: Text(
                            _viewModel.formattedTotalEarnedBalance,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                              color: AppColors.textBlack,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Payment Method Selector
                    Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () =>
                                setModalState(() => selectedMethod = 'upi'),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              decoration: BoxDecoration(
                                color: selectedMethod == 'upi'
                                    ? AppColors.accentYellow
                                    : AppColors.canvasCream,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: AppColors.strokeBlack,
                                  width: selectedMethod == 'upi' ? 2.0 : 1.2,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: const Text(
                                'UPI Transfer',
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 13,
                                  color: AppColors.textBlack,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: GestureDetector(
                            onTap: () =>
                                setModalState(() => selectedMethod = 'bank'),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              decoration: BoxDecoration(
                                color: selectedMethod == 'bank'
                                    ? AppColors.accentYellow
                                    : AppColors.canvasCream,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: AppColors.strokeBlack,
                                  width: selectedMethod == 'bank' ? 2.0 : 1.2,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: const Text(
                                'Bank Account',
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 13,
                                  color: AppColors.textBlack,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (selectedMethod == 'upi') ...[
                      TextField(
                        controller: upiController,
                        decoration: InputDecoration(
                          hintText: 'Enter UPI ID (e.g. mobile@upi)',
                          prefixIcon: const Icon(Icons.qr_code_2_rounded),
                          filled: true,
                          fillColor: AppColors.canvasCream,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: AppColors.strokeBlack,
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                    ] else ...[
                      TextField(
                        controller: accountController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          hintText: 'Bank Account Number',
                          prefixIcon: const Icon(Icons.account_balance_rounded),
                          filled: true,
                          fillColor: AppColors.canvasCream,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: AppColors.strokeBlack,
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: ifscController,
                        textCapitalization: TextCapitalization.characters,
                        decoration: InputDecoration(
                          hintText: 'IFSC Code',
                          prefixIcon: const Icon(Icons.password_rounded),
                          filled: true,
                          fillColor: AppColors.canvasCream,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: AppColors.strokeBlack,
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    GestureDetector(
                      onTap: isSubmitting
                          ? null
                          : () async {
                              final upi = upiController.text.trim();
                              final acc = accountController.text.trim();
                              final ifsc = ifscController.text.trim();

                              if (_viewModel.totalEarnedBalance < 500 &&
                                  _viewModel.totalCoinBalance < 25000) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Minimum ₹500 required to request payout.',
                                    ),
                                    backgroundColor: Color(0xFFEF476F),
                                  ),
                                );
                                return;
                              }

                              if (selectedMethod == 'upi' && upi.isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Please enter a valid UPI ID',
                                    ),
                                    backgroundColor: Color(0xFFEF476F),
                                  ),
                                );
                                return;
                              }

                              if (selectedMethod == 'bank' &&
                                  (acc.isEmpty || ifsc.isEmpty)) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Please enter Account Number & IFSC',
                                    ),
                                    backgroundColor: Color(0xFFEF476F),
                                  ),
                                );
                                return;
                              }

                              setModalState(() => isSubmitting = true);

                              final success = await _viewModel.requestPayout(
                                payoutMethod: selectedMethod == 'upi'
                                    ? 'upi'
                                    : 'bank_transfer',
                                upiId: selectedMethod == 'upi' ? upi : null,
                                accountNumber: selectedMethod == 'bank'
                                    ? acc
                                    : null,
                                ifscCode: selectedMethod == 'bank'
                                    ? ifsc
                                    : null,
                              );

                              if (context.mounted) {
                                Navigator.pop(bottomSheetContext);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      success
                                          ? 'Payout checkout of ${_viewModel.formattedTotalEarnedBalance} submitted successfully!'
                                          : 'Failed to process payout checkout. Please try again.',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13,
                                      ),
                                    ),
                                    backgroundColor: success
                                        ? const Color(0xFF22C55E)
                                        : const Color(0xFFEF476F),
                                    behavior: SnackBarBehavior.floating,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    duration: const Duration(seconds: 3),
                                  ),
                                );
                              }
                            },
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          color: isSubmitting
                              ? AppColors.strokeBlack.withOpacity(0.5)
                              : AppColors.strokeBlack,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: AppColors.strokeBlack,
                            width: 1.5,
                          ),
                          boxShadow: AppTheme.neoShadow(
                            offset: const Offset(2, 2),
                          ),
                        ),
                        alignment: Alignment.center,
                        child: isSubmitting
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: Colors.white,
                                ),
                              )
                            : const Text(
                                'Confirm Payout Checkout',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 15,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
