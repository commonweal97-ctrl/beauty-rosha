// lib/screens/profile/support_chat_screen.dart
import 'dart:async';

import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/models/support_message.dart';
import 'package:beauty_rosha/models/support_ticket.dart';
import 'package:beauty_rosha/screens/profile/support_chat/attach_sheet.dart';
import 'package:beauty_rosha/screens/profile/support_chat/chat_app_bar.dart';
import 'package:beauty_rosha/screens/profile/support_chat/chat_body.dart';
import 'package:beauty_rosha/screens/profile/support_chat/chat_send_mixin.dart';
import 'package:beauty_rosha/screens/profile/support_chat/input_area.dart';
import 'package:beauty_rosha/screens/profile/support_chat/upload_banner.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/camera_service.dart';
import 'package:beauty_rosha/services/support_service.dart';
import 'package:beauty_rosha/widgets/common/apple_snackbar.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

/// Чат поддержки по тикету.
class SupportChatScreen extends StatefulWidget {
  /// Создаёт экран.
  const SupportChatScreen({required this.ticket, super.key});

  /// Тикет.
  final SupportTicket ticket;

  @override
  State<SupportChatScreen> createState() => _SupportChatScreenState();
}

class _SupportChatScreenState extends State<SupportChatScreen>
    with SupportChatSendMixin<SupportChatScreen> {
  static const _logTag = 'SupportChatScreen';

  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();

  late final CameraService _cameraService;

  List<SupportMessage> _messages = [];
  bool _isLoading = true;
  bool _isUploading = false;
  String _currentStatus = '';

  Timer? _pollTimer;
  String? _lastMessageId;

  final Map<int, bool> _showDateCache = {};

  @override
  String get chatLogTag => _logTag;

  @override
  int get chatTicketId => widget.ticket.id;

  @override
  TextEditingController get chatMessageController => _messageController;

  @override
  FocusNode get chatFocusNode => _focusNode;

  @override
  List<SupportMessage> get chatMessages => _messages;

  @override
  String get chatStatus => _currentStatus;

  @override
  set chatStatus(String value) => _currentStatus = value;

  @override
  void clearChatDateCache() => _showDateCache.clear();

  @override
  void scrollChatToBottom() => _scrollToBottom();

  @override
  void updateLastChatMessageId(int id) => _lastMessageId = id.toString();

  @override
  void showChatErrorSnackBar(
    String text, {
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    showAppleSnackBar(
      context,
      text,
      type: SnackType.error,
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }

  @override
  void initState() {
    super.initState();
    _cameraService = CameraService();
    _currentStatus = widget.ticket.status;
    _loadMessages();
    _pollTimer = Timer.periodic(
      const Duration(seconds: 3),
      (_) => _pollNewMessages(),
    );
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _messageController.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _loadMessages() async {
    final result = await ApiService.get(
      '/api/support/messages?ticket_id=${widget.ticket.id}',
    );

    if (!mounted) return;

    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'loadMessages failed: ${result.errorOrNull?.message}',
      );
      setState(() => _isLoading = false);
      return;
    }

    final data = result.valueOrNull?['data'];
    final messagesData = data is List ? data : const <dynamic>[];

    final serverMessages = messagesData
        .whereType<Map<String, dynamic>>()
        .map(SupportMessage.fromJson)
        .toList();

    setState(() {
      _messages = _mergeWithLocal(serverMessages);
      _isLoading = false;
      _showDateCache.clear();

      if (serverMessages.isNotEmpty) {
        _lastMessageId = serverMessages.last.id.toString();
      }
    });
    _scrollToBottom();
  }

  Future<void> _pollNewMessages() async {
    if (_isUploading) return;

    var path = '/api/support/messages?ticket_id=${widget.ticket.id}';
    if (_lastMessageId != null) {
      path += '&after_id=$_lastMessageId';
    }

    final result = await ApiService.get(path, forceRefresh: true);

    if (!mounted) return;

    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'pollNewMessages failed: ${result.errorOrNull?.message}',
      );
      return;
    }

    final data = result.valueOrNull?['data'];
    final messagesData = data is List ? data : const <dynamic>[];

    if (messagesData.isEmpty) return;

    final serverMessages = messagesData
        .whereType<Map<String, dynamic>>()
        .map(SupportMessage.fromJson)
        .toList();

    setState(() {
      _messages = _mergeWithLocal(serverMessages);
      _showDateCache.clear();

      if (serverMessages.isNotEmpty) {
        _lastMessageId = serverMessages.last.id.toString();
      }
    });
    _scrollToBottom();
  }

  List<SupportMessage> _mergeWithLocal(List<SupportMessage> serverMessages) {
    final merged = <SupportMessage>[];
    final seenTexts = <String>{};

    for (final sm in serverMessages) {
      merged.add(sm);
      if (sm.message != null) seenTexts.add(sm.message!);
    }

    for (final local in _messages) {
      if (local.id == 0 && local.message != null) {
        if (!seenTexts.contains(local.message)) {
          merged.add(local);
        }
      }
    }

    merged.sort((a, b) => a.createdAt.compareTo(b.createdAt));

    return merged;
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients &&
          _scrollController.position.maxScrollExtent > 0) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _attachFile() async {
    if (_currentStatus == 'closed') {
      final statusResult = await SupportService.toggleStatus(widget.ticket.id);

      if (!mounted) return;

      if (statusResult.isFailure) {
        AppLogger.warning(
          _logTag,
          'attachFile/toggle-status failed: '
          '${statusResult.errorOrNull?.message}',
        );
        return;
      }
      _currentStatus = 'open';
    }

    final hasCamera = await _cameraService.isCameraAvailable;
    if (!mounted) return;

    await showSupportAttachSheet(
      context: context,
      hasCamera: hasCamera,
      onCamera: () => _handleImagePick(ImageSource.camera),
      onGallery: () => _handleImagePick(ImageSource.gallery),
    );
  }

  Future<void> _handleImagePick(ImageSource source) async {
    try {
      final fileWithMeta = await _cameraService.pickImage(source);
      if (fileWithMeta == null) return;

      if (!mounted) return;

      if (fileWithMeta.isTooLarge) {
        _showError(
          const CameraException(
            code: CameraErrorCode.tooLarge,
            message: 'Файл слишком большой',
          ),
        );
        return;
      }

      final tempId = 'temp_${DateTime.now().millisecondsSinceEpoch}';
      final localMsg = SupportMessage(
        id: 0,
        userId: 1,
        message: '',
        attachmentUrl: fileWithMeta.file.path,
        attachmentName: fileWithMeta.name,
        createdAt: DateTime.now().toIso8601String(),
        isMine: true,
        isPending: true,
        tempId: tempId,
      );

      setState(() {
        _messages.add(localMsg);
        _showDateCache.clear();
        _isUploading = true;
      });
      _scrollToBottom();

      final response = await ApiService.uploadFile(
        '/api/support/upload-file',
        filePath: fileWithMeta.file.path,
        fileName: fileWithMeta.name,
        additionalFields: {'ticket_id': widget.ticket.id.toString()},
      );

      if (!mounted) return;

      if (response.isFailure) {
        AppLogger.warning(
          _logTag,
          'uploadFile failed: ${response.errorOrNull?.message}',
        );
        _markFileFailed(tempId);
        return;
      }

      final data = response.valueOrNull?['data'];
      if (data is! Map) {
        _markFileFailed(tempId);
        return;
      }

      _currentStatus = (data['status'] as String?) ?? 'open';

      setState(() {
        final index = _messages.indexWhere((m) => m.tempId == tempId);
        if (index != -1) {
          _messages[index] = SupportMessage(
            id: (data['file_id'] as num?)?.toInt() ?? 0,
            userId: 1,
            message: '',
            attachmentUrl: (data['file_path'] as String?) ?? '',
            attachmentName: (data['file_name'] as String?) ?? '',
            createdAt: _messages[index].createdAt,
            isMine: true,
            isSent: true,
          );
        }
      });

      final fileId = data['file_id'];
      if (fileId != null) {
        _lastMessageId = fileId.toString();
      }

      await _loadMessages();
    } on CameraException catch (e) {
      if (mounted) _showError(e);
    } on Exception catch (e, st) {
      AppLogger.error(_logTag, 'handleImagePick failed', e, st);
      if (mounted) {
        _showError(
          const CameraException(
            code: CameraErrorCode.unknown,
            message: 'Ошибка загрузки',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  void _markFileFailed(String tempId) {
    setState(() {
      final index = _messages.indexWhere((m) => m.tempId == tempId);
      if (index != -1) {
        _messages[index] = _messages[index].copyWith(
          isPending: false,
          isFailed: true,
        );
      }
    });
  }

  void _showError(CameraException error) {
    showAppleSnackBar(
      context,
      error.userFriendlyMessage,
      type: SnackType.error,
    );
  }

  String _formatTime(String dateStr) {
    if (dateStr.isEmpty) return '';
    try {
      final date = DateTime.parse(dateStr.replaceFirst(' ', 'T'));
      return '${date.hour.toString().padLeft(2, '0')}:'
          '${date.minute.toString().padLeft(2, '0')}';
    } on Exception catch (_) {
      return '';
    }
  }

  bool _isDifferentDay(String date1, String date2) {
    try {
      final d1 = DateTime.parse(date1.replaceFirst(' ', 'T'));
      final d2 = DateTime.parse(date2.replaceFirst(' ', 'T'));
      return d1.day != d2.day || d1.month != d2.month || d1.year != d2.year;
    } on Exception catch (_) {
      return false;
    }
  }

  bool _shouldShowDate(int index) {
    if (_showDateCache.containsKey(index)) {
      return _showDateCache[index]!;
    }

    final showDate =
        index == 0 ||
        _isDifferentDay(
          _messages[index - 1].createdAt,
          _messages[index].createdAt,
        );

    _showDateCache[index] = showDate;
    return showDate;
  }

  @override
  Widget build(BuildContext context) {
    final isClosed = _currentStatus == 'closed';

    return Scaffold(
      backgroundColor: context.colors.surfaceAlt,
      appBar: buildSupportChatAppBar(
        context: context,
        ticket: widget.ticket,
        isClosed: isClosed,
        onBack: () => Navigator.of(context).pop(),
      ),
      body: GestureDetector(
        onTap: _focusNode.unfocus,
        child: Column(
          children: [
            if (_isUploading) const UploadBanner(),
            Expanded(
              child: ChatBody(
                messages: _messages,
                isLoading: _isLoading,
                formatTime: _formatTime,
                shouldShowDate: _shouldShowDate,
                onRetry: (m) => retryChatMessage(m.message ?? ''),
                scrollController: _scrollController,
              ),
            ),
            InputArea(
              controller: _messageController,
              focusNode: _focusNode,
              isClosed: isClosed,
              isUploading: _isUploading,
              onAttach: _attachFile,
              onSend: sendChatMessage,
              onChanged: () => setState(() {}),
            ),
          ],
        ),
      ),
    );
  }
}
