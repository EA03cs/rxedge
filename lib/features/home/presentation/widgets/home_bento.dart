import '../../../../app/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../../../app/theme/theme.dart';
import '../../../challenges/presentation/screens/challenges_screen.dart';
import '../../../learn/presentation/widgets/product_guide.dart';

export 'home_photo.dart';

class HomeBento extends StatelessWidget {
  final bool showQuizzes;
  final bool showObjection;

  const HomeBento({
    super.key,
    required this.showQuizzes,
    required this.showObjection,
  });

  @override
  Widget build(BuildContext context) {
    void openTab(int tab) {
      Navigator.of(context, rootNavigator: true).push<void>(
        MaterialPageRoute(
          builder: (_) => ChallengesScreen(initialTabIndex: tab),
        ),
      );
    }

    final actions = [
      (
        LucideIcons.bookOpen,
        'Product guide',
        const Color(0xFF0066AD),
        () => showProductGuide(context),
      ),
      if (showQuizzes)
        (
          LucideIcons.zap,
          context.l10n.quickActionQuiz,
          const Color(0xFF007D79),
          () => openTab(1),
        ),
      if (showObjection)
        (
          LucideIcons.messagesSquare,
          context.l10n.labelDoctorObjection,
          const Color(0xFF6452B3),
          () => openTab(2),
        ),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: RxSpacing.s16),
      child: Material(
        color: context.rxColors.surface,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, action) in actions.indexed) ...[
                if (index > 0)
                  VerticalDivider(
                    width: 1,
                    indent: 18,
                    endIndent: 18,
                    color: context.rxColors.textPrimary.withValues(alpha: .09),
                  ),
                Expanded(
                  child: InkWell(
                    onTap: action.$4,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 14,
                        horizontal: 6,
                      ),
                      child: Column(
                        children: [
                          CircleAvatar(
                            radius: 20,
                            backgroundColor: action.$3.withValues(alpha: .12),
                            child: Icon(
                              action.$1,
                              size: 20,
                              color:
                                  Theme.of(context).brightness ==
                                      Brightness.dark
                                  ? Color.lerp(action.$3, Colors.white, .55)
                                  : action.$3,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Expanded(
                            child: Center(
                              child: Text(
                                action.$2,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 13,
                                  height: 1.25,
                                  fontWeight: FontWeight.w700,
                                  color: context.rxColors.textPrimary,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
