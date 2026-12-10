// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../viewmodels/agent_dashboard_view_model.dart';

/// Full-page screen displaying all Recent Handled Calls for an Agent.
class AgentRecentCallsScreen extends StatelessWidget {
  final AgentDashboardViewModel viewModel;

  const AgentRecentCallsScreen({super.key, required this.viewModel});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFBF8EE),
      body: Stack(
        children: [
          // Ambient background circles matching Agent Dashboard theme
          Positioned(
            top: -60,
            right: -60,
            child: Container(
              width: 220,
              height: 220,
              decoration: BoxDecoration(
                color: const Color(0xFFC3E2A0).withOpacity(0.45),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            top: 260,
            left: -80,
            child: Container(
              width: 220,
              height: 220,
              decoration: BoxDecoration(
                color: const Color(0xFFE8D4AF).withOpacity(0.40),
                shape: BoxShape.circle,
              ),
            ),
          ),

          SafeArea(
            child: ListenableBuilder(
              listenable: viewModel,
              builder: (context, _) {
                final sessions = viewModel.handledSessions;

                return Column(
                  children: [
                    // Header bar: Back button + Recent Calls Pill + Count Badge
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
                      child: Row(
                        children: [
                          GestureDetector(
                            onTap: () => Navigator.of(context).pop(),
                            child: Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: AppColors.cardWhite,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColors.strokeBlack,
                                  width: 2.2,
                                ),
                                boxShadow: AppTheme.neoShadow(
                                  offset: const Offset(2.5, 2.5),
                                ),
                              ),
                              child: const Icon(
                                Icons.arrow_back_rounded,
                                color: AppColors.strokeBlack,
                                size: 22,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.cardWhite,
                                borderRadius: BorderRadius.circular(22),
                                border: Border.all(
                                  color: AppColors.strokeBlack,
                                  width: 2.2,
                                ),
                                boxShadow: AppTheme.neoShadow(
                                  offset: const Offset(3, 3),
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.phone_in_talk_rounded,
                                    size: 18,
                                    color: AppColors.strokeBlack,
                                  ),
                                  const SizedBox(width: 8),
                                  const Text(
                                    'RECENT CALLS',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 0.6,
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
                                      color: AppColors.accentLavender,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: AppColors.strokeBlack,
                                        width: 1.5,
                                      ),
                                    ),
                                    child: Text(
                                      '${sessions.length}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w900,
                                        color: AppColors.textBlack,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Scrollable List of All Handled Calls
                    Expanded(
                      child: RefreshIndicator(
                        color: AppColors.primary,
                        backgroundColor: AppColors.cardWhite,
                        onRefresh: () => viewModel.refresh(),
                        child: sessions.isEmpty
                            ? ListView(
                                physics: const AlwaysScrollableScrollPhysics(
                                  parent: BouncingScrollPhysics(),
                                ),
                                padding: const EdgeInsets.all(20),
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 20,
                                      vertical: 32,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.cardWhite,
                                      borderRadius: BorderRadius.circular(22),
                                      border: Border.all(
                                        color: AppColors.strokeBlack,
                                        width: 2.0,
                                      ),
                                      boxShadow: AppTheme.neoShadow(
                                        offset: const Offset(3, 3),
                                      ),
                                    ),
                                    alignment: Alignment.center,
                                    child: Column(
                                      children: [
                                        const Icon(
                                          Icons.history_toggle_off_rounded,
                                          size: 40,
                                          color: AppColors.textBlack,
                                        ),
                                        const SizedBox(height: 10),
                                        const Text(
                                          'No Recent Calls Yet',
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w900,
                                            color: AppColors.textBlack,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Your handled calls will appear here.',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.textBlack
                                                .withOpacity(0.7),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              )
                            : ListView.separated(
                                physics: const AlwaysScrollableScrollPhysics(
                                  parent: BouncingScrollPhysics(),
                                ),
                                padding: const EdgeInsets.fromLTRB(
                                  20,
                                  6,
                                  20,
                                  28,
                                ),
                                itemCount: sessions.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 12),
                                itemBuilder: (context, index) =>
                                    _buildCallCard(sessions[index]),
                              ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCallCard(HandledSession session) {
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
              child: (session.callerAvatar != null &&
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
}
