import 'package:flutter/material.dart';
import '../../../../app/theme/theme.dart';
import '../../../../core/widgets/rx_network_image.dart';

/// Home photo slot.
///
/// A dashboard URL (HomeBanner image or product packshot) wins when present.
/// With no image, the bundled photo from assets/images/ is shown in debug and
/// release alike; a slot with no bundled photo shows a neutral brand gradient.
class HomePhoto extends StatelessWidget {
  final String? url;
  final String? asset;
  const HomePhoto({super.key, required this.url, this.asset});

  @override
  Widget build(BuildContext context) {
    final placeholder = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            context.rxColors.primary,
            const Color(0xFF00305A),
          ],
        ),
      ),
    );
    final showBundled = asset != null;
    if (url == null || url!.trim().isEmpty) {
      if (!showBundled) return placeholder;
      return Image.asset(
        asset!,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stack) => placeholder,
      );
    }
    return RxNetworkImage(
      imageUrl: url,
      fallbackAsset: showBundled ? asset : null,
      fit: BoxFit.cover,
      fallbackColor: Colors.white,
      fallbackBackground: Colors.transparent,
    );
  }
}
