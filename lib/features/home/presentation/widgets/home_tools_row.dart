import '../../../../app/l10n/l10n.dart';
import 'package:flutter/material.dart';
import '../../../../app/theme/theme.dart';
import '../../../challenges/presentation/screens/challenges_screen.dart';
import '../../../feedback/presentation/screens/feedback_screen.dart';
import '../../../library/presentation/screens/library_screen.dart';
import 'home_bento.dart';

/// "Tools" row: three small photo tiles (Visual Aid, Quick Quiz, Log Voice).
class HomeToolsRow extends StatelessWidget {
  const HomeToolsRow({super.key});

  Widget _tile(
    BuildContext context, {
    required String label,
    required String asset,
    required Widget Function() destination,
  }) {
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(RxRadii.card),
          onTap: () => Navigator.of(context, rootNavigator: true).push<void>(
            MaterialPageRoute(builder: (_) => destination()),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(RxRadii.card),
            child: SizedBox(
              height: 92,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  HomePhoto(url: null, asset: asset),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          context.rxColors.primary.withValues(alpha: 0.05),
                          const Color(0xFF00305A).withValues(alpha: 0.6),
                        ],
                      ),
                    ),
                  ),
                  PositionedDirectional(
                    start: 10,
                    end: 8,
                    bottom: 9,
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: RxSpacing.s16),
      child: Row(
        children: [
          _tile(
            context,
            label: context.l10n.homeActionVisualAid,
            asset: 'assets/images/14-home_tool_aid.jpg',
            destination: () => const LibraryScreen(),
          ),
          const SizedBox(width: 10),
          _tile(
            context,
            label: context.l10n.homeActionQuickQuiz,
            asset: 'assets/images/15-home_tool_quiz.jpg',
            destination: () => const ChallengesScreen(initialTabIndex: 1),
          ),
          const SizedBox(width: 10),
          _tile(
            context,
            label: context.l10n.homeActionLogVoice,
            asset: 'assets/images/16-home_tool_voice.jpg',
            destination: () => const FeedbackScreen(),
          ),
        ],
      ),
    );
  }
}
