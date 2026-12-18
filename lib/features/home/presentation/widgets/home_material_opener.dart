import 'package:flutter/material.dart';
import '../../../../core/utils/in_app_document_url.dart';
import '../../../library/domain/entities/material_item_entity.dart';
import '../../../library/presentation/screens/edetail_viewer_screen.dart';
import '../../../library/presentation/screens/image_viewer_screen.dart';
import '../../../library/presentation/screens/pdf_viewer_screen.dart';

/// Opens a Home material in the right in-app viewer.
///
/// Uploaded files often have no extension or carry a query string, so the path
/// is inspected first and the MIME type is used as a hint; everything that is
/// not an image or an e-detail deck opens as a PDF, inside the app and never
/// outside it.
Future<void> openHomeMaterial(
  BuildContext context, {
  required String id,
  required String title,
  String? fileUrl,
  String? thumbnailUrl,
  String? productName,
  String? mimeType,
  DateTime? updatedAt,
}) {
  final rawUrl = fileUrl?.trim() ?? '';
  final path = (Uri.tryParse(rawUrl)?.path ?? rawUrl).toLowerCase();
  final mime = (mimeType ?? '').toLowerCase();

  final MaterialFileType fileType;
  if (mime.startsWith('image/') ||
      path.endsWith('.png') ||
      path.endsWith('.jpg') ||
      path.endsWith('.jpeg') ||
      path.endsWith('.webp')) {
    fileType = MaterialFileType.image;
  } else if (path.endsWith('.pptx') || path.endsWith('.ppt')) {
    fileType = MaterialFileType.edetailSlides;
  } else {
    fileType = MaterialFileType.pdf;
  }

  final material = MaterialItemEntity(
    id: id,
    title: title,
    productName: productName ?? '',
    category: MaterialCategory.visualAid,
    fileType: fileType,
    fileSizeBytes: 150000,
    updatedAt: updatedAt ?? DateTime.now(),
    description: productName ?? '',
    fileUrl: rawUrl.isEmpty ? null : InAppDocumentUrl.toDirect(rawUrl),
    thumbnailUrl: thumbnailUrl,
  );

  final Widget destination = switch (fileType) {
    MaterialFileType.pdf => PdfViewerScreen(material: material),
    MaterialFileType.image => ImageViewerScreen(material: material),
    MaterialFileType.edetailSlides => EdetailViewerScreen(material: material),
  };

  return Navigator.of(context, rootNavigator: true).push<void>(
    MaterialPageRoute(builder: (_) => destination),
  );
}
