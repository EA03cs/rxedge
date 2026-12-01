/// Turns shared Google Drive / Docs links into direct file URLs so the
/// in-app viewers (pdfrx etc.) can open them. Nothing here launches an
/// external app or browser.
abstract final class InAppDocumentUrl {
  static final RegExp _driveFile = RegExp(r'/file/d/([A-Za-z0-9_-]+)');
  static final RegExp _docsFile =
      RegExp(r'/(document|presentation|spreadsheets)/d/([A-Za-z0-9_-]+)');

  /// Returns a URL the in-app viewer can fetch. Unknown links are returned
  /// unchanged (the viewer shows its own error state if it is not a document).
  static String toDirect(String raw) {
    final url = raw.trim();
    final uri = Uri.tryParse(url);
    if (uri == null) return url;
    final host = uri.host.toLowerCase();

    if (host == 'drive.google.com' || host.endsWith('.drive.google.com')) {
      final fileMatch = _driveFile.firstMatch(uri.path);
      final id = fileMatch?.group(1) ?? uri.queryParameters['id'];
      if (id != null && id.isNotEmpty) {
        return 'https://drive.google.com/uc?export=download&id=$id';
      }
      return url;
    }

    if (host == 'docs.google.com' || host.endsWith('.docs.google.com')) {
      final m = _docsFile.firstMatch(uri.path);
      if (m != null) {
        final kind = m.group(1)!;
        final id = m.group(2)!;
        if (kind == 'presentation') {
          return 'https://docs.google.com/presentation/d/$id/export/pdf';
        }
        return 'https://docs.google.com/$kind/d/$id/export?format=pdf';
      }
    }
    return url;
  }
}
