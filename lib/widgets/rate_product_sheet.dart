// lib/widgets/rate_product_sheet.dart
import 'dart:io';

import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/core/result.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/camera_service.dart';
import 'package:beauty_rosha/widgets/common/apple_snackbar.dart';
import 'package:beauty_rosha/widgets/rate_product/rate_product_bonus_badge.dart';
import 'package:beauty_rosha/widgets/rate_product/rate_product_header.dart';
import 'package:beauty_rosha/widgets/rate_product/rate_product_helpers.dart';
import 'package:beauty_rosha/widgets/rate_product/rate_product_media_section.dart';
import 'package:beauty_rosha/widgets/rate_product/rate_product_rating_selector.dart';
import 'package:beauty_rosha/widgets/rate_product/rate_product_submit_button.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

/// Bottom-sheet оценки товара (звёзды + отзыв).
class RateProductSheet extends StatefulWidget {
  /// Создаёт [RateProductSheet].
  const RateProductSheet({
    required this.item,
    required this.onRated,
    super.key,
  });

  /// Данные покупки (product_id, name, image...).
  final Map<String, dynamic> item;

  /// Колбэк после успешной оценки.
  final VoidCallback onRated;

  /// Показывает sheet; возвращает true, если оценено.
  static Future<bool?> show(
    BuildContext context,
    Map<String, dynamic> item,
    VoidCallback onRated,
  ) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.5),
      builder: (ctx) => RateProductSheet(item: item, onRated: onRated),
    );
  }

  @override
  State<RateProductSheet> createState() => _RateProductSheetState();
}

class _RateProductSheetState extends State<RateProductSheet> {
  static const _logTag = 'RateProductSheet';

  int _rating = 5;
  final _prosController = TextEditingController();
  final _consController = TextEditingController();
  final _textController = TextEditingController();
  bool _isSending = false;

  final ImagePicker _picker = ImagePicker();
  final List<File> _photos = [];
  File? _video;
  final CameraService _cameraService = CameraService();

  bool get _isEdit => widget.item['is_edit'] == true;

  @override
  void initState() {
    super.initState();

    if (_isEdit) {
      _rating = (widget.item['existing_rating'] ?? 5) as int;
      _prosController.text = asString(widget.item['existing_pros']) ?? '';
      _consController.text = asString(widget.item['existing_cons']) ?? '';
      _textController.text = asString(widget.item['existing_text']) ?? '';
    } else {
      if (_getCommentBonus() == 0 &&
          _getPhotoBonus() == 0 &&
          _getVideoBonus() == 0) {
        _loadBonuses();
      }
    }

    _prosController.addListener(() {
      if (mounted) setState(() {});
    });
    _consController.addListener(() {
      if (mounted) setState(() {});
    });
    _textController.addListener(() {
      if (mounted) setState(() {});
    });
  }

  Future<void> _loadBonuses() async {
    final productId = widget.item['id'];
    if (productId == null) return;

    final result = await ApiService.get(
      '/api/products/bonuses',
      queryParams: {'product_id': productId},
      forceRefresh: true,
    );

    if (!mounted) return;

    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'loadBonuses failed: ${result.errorOrNull?.message}',
      );
      return;
    }

    final data = result.valueOrNull?['data'];
    if (data is! Map) return;

    setState(() {
      widget.item['max_bonus'] = data['max_bonus'] ?? 0;
      widget.item['comment_bonus'] = data['comment_bonus'] ?? 0;
      widget.item['photo_bonus'] = data['photo_bonus'] ?? 0;
      widget.item['video_bonus'] = data['video_bonus'] ?? 0;
    });
  }

  @override
  void dispose() {
    _prosController.dispose();
    _consController.dispose();
    _textController.dispose();
    super.dispose();
  }

  int _getCommentBonus() => parseRateProductBonus(widget.item['comment_bonus']);
  int _getPhotoBonus() => parseRateProductBonus(widget.item['photo_bonus']);
  int _getVideoBonus() => parseRateProductBonus(widget.item['video_bonus']);

  int get _totalTextLength =>
      _prosController.text.length +
      _consController.text.length +
      _textController.text.length;

  bool get _hasMinText => _totalTextLength >= 40;

  int get _charsRemaining => 40 - _totalTextLength;

  bool get _canAddPhotos => _hasMinText;
  bool get _canAddVideo => _hasMinText && _photos.isNotEmpty;

  Future<void> _pickVideo() async {
    if (!_canAddVideo) return;
    final video = await _picker.pickVideo(
      source: ImageSource.gallery,
      maxDuration: const Duration(minutes: 2),
    );
    if (video != null) {
      setState(() => _video = File(video.path));
    }
  }

  Future<void> _pickPhotos() async {
    if (!_canAddPhotos || _photos.length >= 5) return;
    final file = await _cameraService.pickImage(ImageSource.gallery);
    if (file != null) {
      setState(() => _photos.add(file.file));
    }
  }

  Future<void> _submit() async {
    setState(() => _isSending = true);

    try {
      final fields = <String, String>{
        'product_id': widget.item['id'].toString(),
        'rating': _rating.toString(),
        'pros': _prosController.text,
        'cons': _consController.text,
        'text': _textController.text,
      };

      if (_isEdit && widget.item['review_id'] != null) {
        fields['review_id'] = widget.item['review_id'].toString();
      }

      final photoPaths = _photos.map((f) => f.path).toList();
      final videoPath = _video?.path;

      final Result<Map<String, dynamic>> result;
      if (photoPaths.isNotEmpty || videoPath != null) {
        result = await ApiService.uploadMultipleFiles(
          '/api/reviews/save',
          filePaths: photoPaths,
          additionalFields: fields,
          videoPath: videoPath,
        );
      } else {
        result = await ApiService.post('/api/reviews/save', fields);
      }

      if (result.isFailure) {
        AppLogger.warning(
          _logTag,
          'submit failed: ${result.errorOrNull?.message}',
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                result.errorOrNull?.userMessage ?? 'Ошибка отправки',
              ),
              backgroundColor: context.colors.error,
            ),
          );
        }
        return;
      }

      final response = result.valueOrNull ?? const {};
      final data = response['data'];
      final bonusEarned = asInt(data is Map ? data['bonus_earned'] : null) ?? 0;
      final message = (response['message'] as String?) ?? '';

      widget.onRated();

      if (!mounted) return;

      Navigator.pop(context, true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEdit
                ? (message.isNotEmpty
                      ? message
                      : 'Отзыв отправлен на модерацию')
                : (bonusEarned > 0
                      ? 'Спасибо за отзыв! Начислено: $bonusEarned бонусов 🎁'
                      : 'Спасибо за отзыв! Отправлен на модерацию.'),
          ),
          backgroundColor: context.colors.brand,
        ),
      );
    } on Exception catch (e, st) {
      AppLogger.error(_logTag, 'submit unexpected error', e, st);
      if (mounted) {
        showAppleSnackBar(context, 'Ошибка соединения', type: SnackType.error);
      }
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final item = widget.item;

    final existingPhotos =
        asList<String>(item['existing_photos']) ?? <String>[];
    final existingVideo = (_isEdit && item['existing_video'] is String)
        ? item['existing_video'] as String
        : null;

    return GestureDetector(
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: Container(
        height: MediaQuery.of(context).size.height * 0.85,
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.symmetric(vertical: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: context.colors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            RateProductHeader(item: item, isEdit: _isEdit),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
                children: [
                  RateProductRatingSelector(
                    rating: _rating,
                    isEdit: _isEdit,
                    onChanged: (value) => setState(() => _rating = value),
                  ),
                  const SizedBox(height: 28),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Что понравилось',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: context.colors.textPrimary,
                          ),
                        ),
                      ),
                      if (_getCommentBonus() > 0)
                        RateProductBonusBadge(
                          bonus: _getCommentBonus(),
                          isActive: _hasMinText,
                        ),
                    ],
                  ),
                  if (_getCommentBonus() > 0) ...[
                    const SizedBox(height: 4),
                    Text(
                      _hasMinText
                          ? 'Бонус активирован! 🎉'
                          : 'Осталось $_charsRemaining символов для бонуса',
                      style: TextStyle(
                        fontSize: 12,
                        color: _hasMinText
                            ? context.colors.successText
                            : context.colors.textMuted,
                        fontWeight: _hasMinText
                            ? FontWeight.w600
                            : FontWeight.normal,
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  _buildTextField(
                    _prosController,
                    'Что понравилось',
                    maxLines: 3,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Что не так',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: context.colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _buildTextField(_consController, 'Что не так', maxLines: 3),
                  const SizedBox(height: 20),
                  Text(
                    'Комментарий',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: context.colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _buildTextField(_textController, 'Комментарий', maxLines: 4),
                  _buildCharCounter(_textController),
                  const SizedBox(height: 28),
                  RateProductMediaSection(
                    title: 'Загрузите до 5 фото',
                    icon: Icons.photo_library,
                    isVideo: false,
                    onTap: _pickPhotos,
                    bonus: _getPhotoBonus(),
                    isActive: _canAddPhotos,
                    hasFiles: _photos.isNotEmpty || existingPhotos.isNotEmpty,
                    photos: _photos,
                    isEdit: _isEdit,
                    existingPhotos: existingPhotos,
                  ),
                  if (!_hasMinText) ...[
                    const SizedBox(height: 12),
                    Center(
                      child: Text(
                        'Напишите минимум 40 символов, чтобы прикрепить фото',
                        style: TextStyle(
                          fontSize: 12,
                          color: context.colors.textMuted,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 28),
                  RateProductMediaSection(
                    title: 'Загрузите видео до 2 минут',
                    icon: Icons.videocam,
                    isVideo: true,
                    onTap: _pickVideo,
                    bonus: _getVideoBonus(),
                    isActive: _canAddVideo,
                    hasFiles: _video != null || existingVideo != null,
                    photos: _photos,
                    isEdit: _isEdit,
                  ),
                  if (_isEdit) ...[
                    const SizedBox(height: 12),
                    Center(
                      child: Text(
                        'После редактирования отзыв снова уйдет на модерацию',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.orange[700],
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                ],
              ),
            ),
            RateProductSubmitBar(
              isSending: _isSending,
              isEdit: _isEdit,
              onSubmit: _submit,
              bottomPadding: bottomPadding,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String hint, {
    int maxLines = 2,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: context.colors.surfaceAlt,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.colors.border),
      ),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        onChanged: (_) => setState(() {}),
        style: TextStyle(fontSize: 16, color: context.colors.textPrimary),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: context.colors.textDisabled),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.all(16),
        ),
      ),
    );
  }

  Widget _buildCharCounter(TextEditingController controller) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Align(
        alignment: Alignment.centerRight,
        child: Text(
          '${controller.text.length} / 500',
          style: TextStyle(fontSize: 12, color: context.colors.textMuted),
        ),
      ),
    );
  }
}
