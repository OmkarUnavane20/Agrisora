import 'package:flutter/material.dart';
import '../core/api_client.dart';
import '../core/theme.dart';
import '../l10n/app_localizations.dart';
import '../utils/notification_helper.dart';
import '../widgets/error_view.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  bool _isLoading = true;
  bool _showUnreadOnly = false;
  String? _errorMessage;
  List<Map<String, dynamic>> _notifications = [];
  int _unreadCount = 0;

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final res = await ApiClient.get('/api/notifications');
      if (!mounted) return;
      final data = res['data'] as Map<String, dynamic>? ?? {};
      final rawList = data['notifications'] as List<dynamic>? ?? [];
      setState(() {
        _notifications = rawList.whereType<Map<String, dynamic>>().toList();
        _unreadCount = (data['unread_count'] as num?)?.toInt() ?? 0;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _toggleRead(Map<String, dynamic> item) async {
    final id = item['id'];
    final nextRead = !(item['is_read'] == true);
    try {
      await ApiClient.patch('/api/notifications/$id/read', {'is_read': nextRead});
      if (!mounted) return;
      setState(() {
        item['is_read'] = nextRead;
        _unreadCount = _notifications.where((n) => n['is_read'] != true).length;
      });
    } catch (e) {
      if (!mounted) return;
      NotificationHelper.show(context, e.toString(), isError: true);
    }
  }

  Future<void> _markAllRead() async {
    final l10n = AppLocalizations.of(context)!;
    try {
      await ApiClient.post('/api/notifications/read-all', {});
      if (!mounted) return;
      setState(() {
        for (final item in _notifications) {
          item['is_read'] = true;
        }
        _unreadCount = 0;
      });
      NotificationHelper.show(context, l10n.allNotificationsReadMsg);
    } catch (e) {
      if (!mounted) return;
      NotificationHelper.show(context, e.toString(), isError: true);
    }
  }

  Future<void> _deleteNotification(int id) async {
    try {
      await ApiClient.delete('/api/notifications/$id');
      if (!mounted) return;
      setState(() {
        _notifications.removeWhere((n) => n['id'] == id);
        _unreadCount = _notifications.where((n) => n['is_read'] != true).length;
      });
    } catch (e) {
      if (!mounted) return;
      NotificationHelper.show(context, e.toString(), isError: true);
    }
  }

  IconData _categoryIcon(String category) {
    switch (category) {
      case 'watering':
        return Icons.water_drop_outlined;
      case 'weather':
        return Icons.wb_sunny_outlined;
      default:
        return Icons.notifications_active_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppTheme.colors(context);
    final visible = _showUnreadOnly
        ? _notifications.where((n) => n['is_read'] != true).toList()
        : _notifications;

    return Scaffold(
      appBar: AppBar(
        title: Text('${l10n.notifications}${_unreadCount > 0 ? ' ($_unreadCount)' : ''}'),
        actions: [
          if (_unreadCount > 0)
            IconButton(
              icon: const Icon(Icons.done_all),
              tooltip: l10n.markAllRead,
              onPressed: _markAllRead,
            ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: l10n.retry,
            onPressed: _loadNotifications,
          ),
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: colors.primary))
          : _errorMessage != null
              ? ErrorView(message: _errorMessage!, onRetry: _loadNotifications, retryLabel: l10n.retry)
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                      child: Row(
                        children: [
                          FilterChip(
                            label: Text('${l10n.allFilter} (${_notifications.length})'),
                            selected: !_showUnreadOnly,
                            onSelected: (_) => setState(() => _showUnreadOnly = false),
                          ),
                          const SizedBox(width: 8),
                          FilterChip(
                            label: Text('${l10n.unreadFilter} ($_unreadCount)'),
                            selected: _showUnreadOnly,
                            onSelected: (_) => setState(() => _showUnreadOnly = true),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: visible.isEmpty
                          ? Center(
                              child: Padding(
                                padding: const EdgeInsets.all(24),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.notifications_none_rounded,
                                      size: 64,
                                      color: colors.secondaryText.withValues(alpha: 0.7),
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      _showUnreadOnly
                                          ? l10n.noUnreadNotifications
                                          : l10n.allCaughtUp,
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                        color: colors.primaryText,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          : RefreshIndicator(
                              onRefresh: _loadNotifications,
                              child: ListView.separated(
                                padding: const EdgeInsets.all(16),
                                itemCount: visible.length,
                                separatorBuilder: (_, _) => const SizedBox(height: 10),
                                itemBuilder: (context, index) {
                                  final item = visible[index];
                                  final isRead = item['is_read'] == true;
                                  final category = item['category']?.toString() ?? 'general';
                                  final id = item['id'] as int;

                                  return Card(
                                    color: isRead ? colors.surface : colors.softGreen,
                                    child: ListTile(
                                      contentPadding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 8,
                                      ),
                                      leading: CircleAvatar(
                                        backgroundColor: colors.primary.withValues(alpha: 0.14),
                                        child: Icon(_categoryIcon(category), color: colors.primary),
                                      ),
                                      title: Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              item['title']?.toString() ?? '',
                                              style: TextStyle(
                                                fontWeight: isRead ? FontWeight.w500 : FontWeight.bold,
                                                color: colors.primaryText,
                                              ),
                                            ),
                                          ),
                                          if (!isRead)
                                            Container(
                                              width: 9,
                                              height: 9,
                                              decoration: BoxDecoration(
                                                color: colors.primary,
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                        ],
                                      ),
                                      subtitle: Padding(
                                        padding: const EdgeInsets.only(top: 4),
                                        child: Text(
                                          item['body']?.toString() ?? '',
                                          style: TextStyle(fontSize: 13, color: colors.secondaryText),
                                        ),
                                      ),
                                      trailing: PopupMenuButton<String>(
                                        onSelected: (value) {
                                          if (value == 'toggle') {
                                            _toggleRead(item);
                                          } else if (value == 'delete') {
                                            _deleteNotification(id);
                                          }
                                        },
                                        itemBuilder: (_) => [
                                          PopupMenuItem(
                                            value: 'toggle',
                                            child: Text(isRead ? l10n.markAsUnread : l10n.markAsRead),
                                          ),
                                          PopupMenuItem(
                                            value: 'delete',
                                            child: Text(l10n.deleteLabel),
                                          ),
                                        ],
                                      ),
                                      onTap: () => _toggleRead(item),
                                    ),
                                  );
                                },
                              ),
                            ),
                    ),
                  ],
                ),
    );
  }
}
