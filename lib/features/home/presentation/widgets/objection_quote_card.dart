import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../../../app/l10n/l10n.dart';
import '../../../../app/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/home_dashboard_entity.dart';
import 'home_bento.dart';

/// "Objection of the Month" Card
///
/// Features:
/// - Editorial quote-style card with hairline border
/// - Doctor's quote and physician credentials
/// - Secondary outline button: "See how to respond" (maintaining the single primary button rule)
/// - Modal detailing card with evidence-based response talking points
class ObjectionQuoteCard extends StatelessWidget {
  final DoctorObjectionEntity objection;

  const ObjectionQuoteCard({
    super.key,
    required this.objection,
  });

  void _showResponseSheet(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.rxColors;
    final textTheme = Theme.of(context).textTheme;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: colors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: RxRadii.borderSheet,
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsetsDirectional.only(
            start: RxSpacing.s20,
            end: RxSpacing.s20,
            top: RxSpacing.s20,
            bottom: MediaQuery.of(ctx).padding.bottom + RxSpacing.s24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Drag handle
              Center(
                child: Container(
                  width: 36.0,
                  height: 4.0,
                  decoration: BoxDecoration(
                    color: colors.border,
                    borderRadius: BorderRadius.circular(2.0),
                  ),
                ),
              ),
              const SizedBox(height: RxSpacing.s16),

              Text(
                l10n.clinicalDetailingGuidance,
                style: textTheme.labelSmall?.copyWith(
                  color: colors.primary,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: RxSpacing.s8),

              Text(
                objection.productConcerned,
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: RxSpacing.s12),

              Container(
                padding: const EdgeInsetsDirectional.all(RxSpacing.s12),
                decoration: BoxDecoration(
                  color: colors.surfaceMuted,
                  borderRadius: RxRadii.borderCard,
                  border: Border.all(
                    color: colors.border,
                    width: RxShadows.hairlineBorderWidth,
                  ),
                ),
                child: Text(
                  objection.doctorQuote,
                  style: textTheme.bodyMedium?.copyWith(
                    fontStyle: FontStyle.italic,
                    color: colors.textPrimary,
                    height: 1.4,
                  ),
                ),
              ),
              const SizedBox(height: RxSpacing.s16),

              Text(
                l10n.recommendedClinicalCounter,
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: RxSpacing.s8),

              Text(
                objection.responseSummary,
                style: textTheme.bodyMedium?.copyWith(
                  color: colors.textSecondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: RxSpacing.s24),

              AppButton(
                text: l10n.btnGotIt,
                variant: AppButtonVariant.secondary,
                onPressed: () => Navigator.of(ctx).pop(),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (objection.doctorQuote.trim().isEmpty) {
      return const SizedBox.shrink();
    }

    final l10n = context.l10n;

    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: RxSpacing.s16),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(RxRadii.card),
        child: Stack(
          children: [
            Positioned.fill(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  const HomePhoto(
                    url: null,
                    asset: 'assets/images/10-home_objection.jpg',
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          const Color(0xFF00305A).withValues(alpha: 0.78),
                          const Color(0xFF00305A).withValues(alpha: 0.92),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.all(RxSpacing.s16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      const Icon(LucideIcons.messageCircle,
                          size: 16.0, color: Colors.white),
                      const SizedBox(width: RxSpacing.s6),
                      Expanded(
                        child: Text(
                          l10n.objectionOfTheMonth,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: RxSpacing.s12),
                  Container(
                    padding: const EdgeInsetsDirectional.only(
                        start: RxSpacing.s12, top: 2, bottom: 2),
                    decoration: BoxDecoration(
                      border: BorderDirectional(
                        start: BorderSide(color: context.rxColors.accent, width: 3.0),
                      ),
                    ),
                    child: Text(
                      objection.doctorQuote,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        fontStyle: FontStyle.italic,
                        height: 1.4,
                      ),
                    ),
                  ),
                  const SizedBox(height: RxSpacing.s10),
                  Text(
                    [objection.doctorName, objection.specialty]
                        .where((part) => part.trim().isNotEmpty)
                        .join(' • '),
                    style: const TextStyle(color: Color(0xFFDCE8F4), fontSize: 12.5),
                  ),
                  const SizedBox(height: RxSpacing.s14),
                  Material(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(999),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: () => _showResponseSheet(context),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(LucideIcons.bookOpen,
                                size: 15, color: context.rxColors.primary),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                l10n.seeHowToRespond,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: context.rxColors.primary,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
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
}
