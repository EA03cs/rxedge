import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/l10n/l10n.dart';
import '../../../../app/theme/theme.dart';
import '../controllers/learn_controller.dart';
import '../screens/product_learning_screen.dart';

void showProductGuide(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: context.rxColors.surface,
    builder: (sheet) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(sheet).height * .72,
        ),
        child: Consumer(
          builder: (context, ref, _) {
            final l10n = context.l10n;
            return ref
                .watch(learnControllerProvider)
                .when(
                  loading: () => const Padding(
                    padding: EdgeInsets.all(32),
                    child: CircularProgressIndicator(),
                  ),
                  error: (_, _) => TextButton.icon(
                    icon: const Icon(Icons.refresh),
                    onPressed: () =>
                        ref.read(learnControllerProvider.notifier).refresh(),
                    label: Text(l10n.errorStateRetry),
                  ),
                  data: (products) => ListView(
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
                    children: [
                      Text(
                        products.isEmpty
                            ? l10n.noLearningModulesTitle
                            : l10n.learnGuideSubtitle(products.length),
                        style: RxTypography.display(
                          18,
                          color: context.rxColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      for (final product in products)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            product.name,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            product.positioning.targetPatient
                                        ?.trim()
                                        .isNotEmpty ==
                                    true
                                ? product.positioning.targetPatient!
                                : product.therapeuticArea,
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () {
                            final navigator = Navigator.of(sheet);
                            navigator.pop();
                            navigator.push<void>(
                              MaterialPageRoute(
                                builder: (_) =>
                                    ProductLearningScreen(product: product),
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                );
          },
        ),
      ),
    ),
  );
}
