import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../../../app/l10n/l10n.dart';
import '../../../../app/theme/theme.dart';
import '../../../../core/error/failure_message_mapper.dart';
import '../../../../core/storage/local_file_helper.dart';
import '../../../../core/utils/uuid_v4.dart';
import '../../../../core/widgets/v2_sky_background.dart';
import '../../data/repositories/feedback_repository_impl.dart';
import '../../domain/entities/feedback_entities.dart';
import '../controllers/feedback_controller.dart';
import '../widgets/rep_voice_widgets.dart';
import 'feedback_success_screen.dart';

/// Rep Voice form (Figma v2 frame 10).
///
/// 1. choose Drs. Objection or Competitors Activities, 2. describe it,
/// 3. attach an optional photo, 4. submit. The text is autosaved as a draft.
class FeedbackFormScreen extends ConsumerStatefulWidget {
  final FeedbackType type;

  const FeedbackFormScreen({super.key, required this.type});

  @override
  ConsumerState<FeedbackFormScreen> createState() => _FeedbackFormScreenState();
}

class _FeedbackFormScreenState extends ConsumerState<FeedbackFormScreen> {
  final _textController = TextEditingController();
  late FeedbackType _type;
  static const int _maxTextLength = 2000;
  static const int _maxPhotoBytes = 10 * 1024 * 1024;
  bool _isSubmitting = false;
  bool _isUploadingPhoto = false;
  bool _showError = false;
  Uint8List? _photoBytes;
  String? _uploadedPhotoUrl;
  String? _localPhotoPath;
  Timer? _autosaveTimer;

  @override
  void initState() {
    super.initState();
    _type = widget.type == FeedbackType.competitorClaim
        ? FeedbackType.competitorClaim
        : FeedbackType.doctorObjection;
    _loadDraft();
  }

  @override
  void dispose() {
    _autosaveTimer?.cancel();
    _textController.dispose();
    super.dispose();
  }

  String _draftText(FeedbackDraftEntity d) => _type == FeedbackType.competitorClaim
      ? (d.claim ?? '')
      : (d.objection ?? '');

  Future<void> _loadDraft() async {
    final result = await ref.read(feedbackRepositoryProvider).getDraft(_type);
    result.when(
      success: (draft) {
        if (draft != null && !draft.isEmpty && mounted && _textController.text.isEmpty) {
          setState(() => _textController.text = _draftText(draft));
        }
      },
      failure: (_) {},
    );
  }

  void _onChanged(String _) {
    if (_showError) setState(() => _showError = false);
    _autosaveTimer?.cancel();
    _autosaveTimer = Timer(const Duration(milliseconds: 600), () {
      if (!mounted) return;
      final text = _textController.text.trim();
      ref.read(feedbackRepositoryProvider).saveDraft(
            FeedbackDraftEntity(
              type: _type,
              objection: _type == FeedbackType.doctorObjection ? text : null,
              claim: _type == FeedbackType.competitorClaim ? text : null,
              hasAttachment: _photoBytes != null,
            ),
          );
    });
  }

  Future<void> _pickPhoto() async {
    if (_isUploadingPhoto) return;
    final l10n = context.l10n;
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (sheetCtx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(LucideIcons.camera),
              title: Text(l10n.repVoiceTakePhoto),
              onTap: () => Navigator.of(sheetCtx).pop(ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(LucideIcons.image),
              title: Text(l10n.chooseFromGallery),
              onTap: () => Navigator.of(sheetCtx).pop(ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;

    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        imageQuality: 82,
        maxWidth: 1600,
      );
      if (picked == null || !mounted) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      if (bytes.length > _maxPhotoBytes) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(l10n.photoTooLargeMessage),
          backgroundColor: context.rxColors.error,
        ));
        return;
      }
      final name = picked.name.isEmpty ? 'feedback_photo.jpg' : picked.name;
      setState(() {
        _photoBytes = bytes;
        _isUploadingPhoto = true;
      });
      final res = await ref
          .read(feedbackRepositoryProvider)
          .uploadAttachment(bytes: bytes, filename: name);
      if (!mounted) return;
      await res.when<Future<void>>(
        success: (url) async => setState(() {
          _uploadedPhotoUrl = url;
          _localPhotoPath = null;
          _isUploadingPhoto = false;
        }),
        failure: (f) async {
          final saved = await savePendingUploadBytes(bytes, name);
          if (!mounted) return;
          setState(() {
            _isUploadingPhoto = false;
            _uploadedPhotoUrl = null;
            _localPhotoPath = saved;
            if (saved == null) _photoBytes = null;
          });
          if (saved == null) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text(f.debugMessage ?? l10n.submissionFailedFallback),
              backgroundColor: context.rxColors.error,
            ));
          }
        },
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _isUploadingPhoto = false);
    }
  }

  void _removePhoto() => setState(() {
        _photoBytes = null;
        _uploadedPhotoUrl = null;
        _localPhotoPath = null;
      });

  Future<void> _submit() async {
    if (_isSubmitting) return;
    final text = _textController.text.trim();
    if (text.isEmpty) {
      setState(() => _showError = true);
      return;
    }
    setState(() => _isSubmitting = true);

    final isObjection = _type == FeedbackType.doctorObjection;
    final snippet = text.length > 40 ? '${text.substring(0, 40)}...' : text;
    final item = FeedbackItemEntity(
      id: '',
      clientSubmissionId: UuidV4.generate(),
      type: _type,
      title: snippet,
      submittedAt: DateTime.now(),
      objection: isObjection ? text : null,
      claim: isObjection ? null : text,
      details: text,
      photoUrl: _uploadedPhotoUrl ?? _localPhotoPath,
    );

    final repo = ref.read(feedbackRepositoryProvider);
    final result = await repo.submitFeedback(item);
    if (!mounted) return;
    setState(() => _isSubmitting = false);

    result.when(
      success: (submitted) {
        repo.clearDraft(_type);
        ref.read(feedbackListControllerProvider.notifier).addSubmission(submitted);
        Navigator.of(context, rootNavigator: true).pushReplacement<void, void>(
          MaterialPageRoute<void>(
            builder: (_) => FeedbackSuccessScreen(
              submittedItem: submitted,
              type: _type,
            ),
          ),
        );
      },
      failure: (failure) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(FailureMessageMapper.map(context, failure)),
          backgroundColor: context.rxColors.error,
        ));
      },
    );
  }

  void _switchType(FeedbackType t) {
    if (t == _type) return;
    setState(() {
      _type = t;
      _showError = false;
      _textController.clear();
    });
    _loadDraft();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.rxColors;
    final l10n = context.l10n;

    return Scaffold(
      backgroundColor: colors.background,
      body: Stack(
        children: [
          const Positioned.fill(child: V2SkyBackground()),
          // While the report is in flight the system back gesture is held, so
          // a half-sent submission is never abandoned by accident.
          PopScope(canPop: !_isSubmitting, child: const SizedBox.shrink()),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(18.0, 12.0, 18.0, 6.0),
                  child: Row(
                    children: [
                      Material(
                        color: colors.surface,
                        shape: const CircleBorder(),
                        elevation: 1.5,
                        shadowColor: colors.primary.withValues(alpha: 0.2),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () {
                            if (_isSubmitting) return;
                            Navigator.of(context).maybePop();
                          },
                          child: SizedBox(
                            width: 30.0,
                            height: 30.0,
                            child: Icon(
                              LucideIcons.chevronLeft,
                              size: 16.0,
                              color: colors.textPrimary,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10.0),
                      Text(l10n.feedbackTitle,
                          style: RxTypography.display(20.0)
                              .copyWith(color: colors.textPrimary)),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsetsDirectional.fromSTEB(18.0, 8.0, 18.0, 16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        RepVoiceCaption(l10n.repVoiceStepChoose),
                        const SizedBox(height: 6.0),
                        _Segmented(
                          selected: _type,
                          objectionLabel: l10n.repVoiceObjectionTitle,
                          competitorLabel: l10n.repVoiceCompetitorTitle,
                          onChanged: _switchType,
                        ),
                        const SizedBox(height: 14.0),
                        RepVoiceCaption(l10n.repVoiceStepDescribe),
                        const SizedBox(height: 6.0),
                        Container(
                          decoration: BoxDecoration(
                            color: colors.surface,
                            borderRadius: BorderRadius.circular(12.0),
                            border: Border.all(
                              color: _showError ? colors.error : colors.primary,
                              width: 1.2,
                            ),
                          ),
                          child: TextField(
                            controller: _textController,
                            onChanged: _onChanged,
                            inputFormatters: [
                              LengthLimitingTextInputFormatter(_maxTextLength),
                            ],
                            minLines: 6,
                            maxLines: 8,
                            buildCounter: (
                              BuildContext context, {
                              required int currentLength,
                              required bool isFocused,
                              required int? maxLength,
                            }) =>
                                Text(
                                  '$currentLength/$_maxTextLength',
                                  style: TextStyle(
                                    fontSize: 10.0,
                                    color: colors.textTertiary,
                                  ),
                                ),
                            style: TextStyle(
                              fontSize: 12.0,
                              height: 1.35,
                              fontWeight: FontWeight.w600,
                              color: colors.textPrimary,
                            ),
                            textCapitalization: TextCapitalization.sentences,
                            decoration: const InputDecoration(
                              hintText:
                                  'Describe what happened, who said it, and how you answered.',
                              hintMaxLines: 2,
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              filled: false,
                              contentPadding: EdgeInsetsDirectional.all(11.0),
                            ),
                          ),
                        ),
                        if (_showError)
                          Padding(
                            padding: const EdgeInsetsDirectional.only(top: 4.0),
                            child: Text(l10n.fieldRequired,
                                style: TextStyle(fontSize: 11.0, color: colors.error)),
                          ),
                        const SizedBox(height: 14.0),
                        RepVoiceCaption(l10n.repVoiceStepPhoto),
                        const SizedBox(height: 6.0),
                        Row(
                          children: [
                            _AddTile(
                              label: l10n.repVoiceAdd,
                              loading: _isUploadingPhoto,
                              onTap: _pickPhoto,
                            ),
                            if (_photoBytes != null) ...[
                              const SizedBox(width: 10.0),
                              _PhotoPreview(bytes: _photoBytes!, onRemove: _removePhoto),
                            ],
                          ],
                        ),
                        const SizedBox(height: 10.0),
                        Row(
                          children: [
                            Icon(LucideIcons.lock, size: 11.0, color: colors.textTertiary),
                            const SizedBox(width: 5.0),
                            Expanded(
                              child: Text(l10n.repVoicePhotoPrivacy,
                                  style: TextStyle(fontSize: 10.0, color: colors.textTertiary)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(18.0, 4.0, 18.0, 14.0),
                  child: _PrimaryButton(
                    label: l10n.repVoiceSubmit,
                    icon: LucideIcons.send,
                    loading: _isSubmitting,
                    onPressed: (_isSubmitting || _isUploadingPhoto) ? null : _submit,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Segmented extends StatelessWidget {
  final FeedbackType selected;
  final String objectionLabel;
  final String competitorLabel;
  final ValueChanged<FeedbackType> onChanged;

  const _Segmented({
    required this.selected,
    required this.objectionLabel,
    required this.competitorLabel,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.rxColors;
    Widget seg(FeedbackType t, String label) {
      final on = selected == t;
      return Expanded(
        child: GestureDetector(
          onTap: () => onChanged(t),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            height: 28.0,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: on ? colors.primary : Colors.transparent,
              borderRadius: BorderRadius.circular(8.0),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: on ? Colors.white : colors.textPrimary,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsetsDirectional.all(3.0),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(11.0),
      ),
      child: Row(children: [
        seg(FeedbackType.doctorObjection, objectionLabel),
        seg(FeedbackType.competitorClaim, competitorLabel),
      ]),
    );
  }
}

class _AddTile extends StatelessWidget {
  final String label;
  final bool loading;
  final VoidCallback onTap;

  const _AddTile({required this.label, required this.loading, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.rxColors;
    return Material(
      color: colors.surface,
      borderRadius: BorderRadius.circular(12.0),
      child: InkWell(
        borderRadius: BorderRadius.circular(12.0),
        onTap: onTap,
        child: SizedBox(
          width: 60.0,
          height: 60.0,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (loading)
                const SizedBox(
                    width: 16.0,
                    height: 16.0,
                    child: CircularProgressIndicator(strokeWidth: 2.0))
              else
                Icon(LucideIcons.camera, size: 16.0, color: colors.primary),
              const SizedBox(height: 4.0),
              Text(label,
                  style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      color: colors.primary)),
            ],
          ),
        ),
      ),
    );
  }
}

class _PhotoPreview extends StatelessWidget {
  final Uint8List bytes;
  final VoidCallback onRemove;

  const _PhotoPreview({required this.bytes, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    final colors = context.rxColors;
    return SizedBox(
      width: 64.0,
      height: 64.0,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12.0),
              child: Image.memory(bytes, fit: BoxFit.cover),
            ),
          ),
          PositionedDirectional(
            top: -5.0,
            end: -5.0,
            child: GestureDetector(
              onTap: onRemove,
              child: Container(
                width: 18.0,
                height: 18.0,
                decoration: BoxDecoration(
                  color: colors.textPrimary,
                  shape: BoxShape.circle,
                ),
                child: Icon(LucideIcons.x, size: 11.0, color: colors.surface),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool loading;
  final VoidCallback? onPressed;

  const _PrimaryButton({
    required this.label,
    this.icon,
    this.loading = false,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.rxColors;
    return Opacity(
      opacity: onPressed == null && !loading ? 0.6 : 1.0,
      child: Material(
        borderRadius: BorderRadius.circular(14.0),
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14.0),
          onTap: onPressed,
          child: Ink(
            height: 46.0,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14.0),
              gradient: LinearGradient(
                colors: [colors.primary.withValues(alpha: 0.88), colors.primaryPressed],
              ),
              boxShadow: [
                BoxShadow(
                  color: colors.primary.withValues(alpha: 0.28),
                  blurRadius: 12.0,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Center(
              child: loading
                  ? const SizedBox(
                      width: 18.0,
                      height: 18.0,
                      child: CircularProgressIndicator(
                          strokeWidth: 2.0, color: Colors.white))
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (icon != null) ...[
                          Icon(icon, size: 14.0, color: Colors.white),
                          const SizedBox(width: 7.0),
                        ],
                        Text(label,
                            style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: Colors.white)),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
