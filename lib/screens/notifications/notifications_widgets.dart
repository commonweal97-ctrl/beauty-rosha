// lib/screens/notifications/notifications_widgets.dart
part of 'notifications_screen.dart';

extension _NotificationsWidgets on _NotificationsScreenState {
  Widget _buildBody(double bottomPadding) {
    if (_isLoading && _notifications.isEmpty) {
      return Center(
        child: CircularProgressIndicator(color: context.colors.brand),
      );
    }

    if (!_isLoading && _notifications.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: context.colors.brand.withValues(alpha: 0.06),
              ),
              child: Icon(
                Icons.notifications_outlined,
                size: 28,
                color: context.colors.textMuted,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Уведомлений пока нет',
              style: TextStyle(
                color: context.colors.textSecondary,
                fontSize: 18,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Здесь будут появляться уведомления\n'
              'о заказах, акциях и новостях',
              style: TextStyle(
                color: context.colors.textMuted,
                fontSize: 15,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _refreshNotifications,
      color: context.colors.brand,
      child: ListView.builder(
        controller: _scrollController,
        padding: EdgeInsets.only(top: 6, bottom: 100 + bottomPadding),
        itemCount: _notifications.length + (_isLoading ? 1 : 0),
        itemBuilder: (context, index) {
          if (index >= _notifications.length) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: CircularProgressIndicator(color: context.colors.brand),
              ),
            );
          }
          return _buildNotificationCard(_notifications[index]);
        },
      ),
    );
  }

  Widget _buildNotificationCard(Map<String, dynamic> notification) {
    final notificationId = _getNotificationId(notification);
    final isDeleting = _deletingIds.contains(notificationId);
    final isUnread = notification['is_read'] != true;
    final date = _formatDate(asString(notification['created_at']) ?? '');
    final title = asString(notification['title']) ?? '';
    final message = asString(notification['message']) ?? '';
    final type = asString(notification['type']) ?? 'system';
    final hasLink = (notification['link'] as String?)?.isNotEmpty ?? false;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      padding: const EdgeInsets.fromLTRB(16, 20, 12, 20),
      decoration: BoxDecoration(
        color: isDeleting
            ? context.colors.errorBg
            : (isUnread ? context.colors.brandLight : context.colors.surface),
        borderRadius: BorderRadius.circular(14),
        border: isDeleting
            ? Border.all(color: context.colors.error.withValues(alpha: 0.3))
            : (isUnread
                  ? Border.all(
                      color: context.colors.brand.withValues(alpha: 0.15),
                    )
                  : null),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 2,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isUnread)
              Container(
                width: 8,
                height: 8,
                margin: const EdgeInsets.only(right: 12, top: 4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: context.colors.brand,
                ),
              )
            else
              const SizedBox(width: 20),
            Expanded(
              child: GestureDetector(
                onTap: hasLink
                    ? () => _handleNotificationTap(notification)
                    : null,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          _getTypeLabel(type),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: context.colors.textMuted,
                            letterSpacing: 0.8,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          date,
                          style: TextStyle(
                            fontSize: 13,
                            color: context.colors.textMuted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: isUnread
                            ? FontWeight.w700
                            : FontWeight.w600,
                        color: context.colors.textPrimary,
                        height: 1.4,
                      ),
                    ),
                    if (message.isNotEmpty && message != title) ...[
                      const SizedBox(height: 6),
                      Text(
                        message,
                        style: TextStyle(
                          fontSize: 15,
                          color: context.colors.textSecondary,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 6, top: 8),
              child: GestureDetector(
                onTap: () => _startDelete(notificationId),
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isDeleting
                        ? context.colors.error.withValues(alpha: 0.1)
                        : context.colors.surfaceAlt,
                  ),
                  child: isDeleting
                      ? const _DeleteProgressIndicator()
                      : Icon(
                          Icons.close,
                          size: 16,
                          color: context.colors.textDisabled,
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUndoToast(double bottomPadding) {
    final count = _deletingIds.length;
    return Positioned(
      bottom: 20 + bottomPadding,
      left: 20,
      right: 20,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: context.colors.inverseSurface,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.25),
              blurRadius: 24,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Icon(
              Icons.check_circle_outline,
              color: context.colors.onInverseSurface.withValues(alpha: 0.6),
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                count == 1
                    ? 'Уведомление удаляется'
                    : 'Удалено $count уведомления',
                style: TextStyle(
                  color: context.colors.onInverseSurface,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            GestureDetector(
              onTap: _undoAll,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: context.colors.onInverseSurface.withValues(
                    alpha: 0.15,
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Отменить',
                  style: TextStyle(
                    color: context.colors.onInverseSurface,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DeleteProgressIndicator extends StatefulWidget {
  const _DeleteProgressIndicator();

  @override
  State<_DeleteProgressIndicator> createState() =>
      _DeleteProgressIndicatorState();
}

class _DeleteProgressIndicatorState extends State<_DeleteProgressIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    )..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return SizedBox(
          width: 32,
          height: 32,
          child: CircularProgressIndicator(
            value: 1.0 - _controller.value,
            strokeWidth: 2.5,
            backgroundColor: Colors.transparent,
            valueColor: AlwaysStoppedAnimation<Color>(context.colors.error),
          ),
        );
      },
    );
  }
}
