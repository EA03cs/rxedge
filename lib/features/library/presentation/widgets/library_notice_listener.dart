import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/l10n/l10n.dart';
import '../controllers/library_controller.dart';

/// Shows a library notice as a snack bar, but only on the screen that is on top,
/// then clears it so it is shown once.
void listenForLibraryNotices(BuildContext context, WidgetRef ref) {
  ref.listen<LibraryNotice?>(libraryNoticeProvider, (previous, next) {
    if (next == null) return;
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
    final l10n = context.l10n;
    final message = switch (next) {
      LibraryNotice.offlineDownload => l10n.libraryDownloadOffline,
      LibraryNotice.downloadFailed => l10n.libraryDownloadFailed,
      LibraryNotice.downloadNotSaved => l10n.libraryDownloadNotSaved,
      LibraryNotice.favoriteFailed => l10n.libraryFavoriteFailed,
    };
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
    ref.read(libraryNoticeProvider.notifier).state = null;
  });
}
