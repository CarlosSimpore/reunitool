import 'package:flutter/material.dart';
import '../../../core/models/models.dart';
import '../../../core/repositories/meeting_repository.dart';
import '../../../core/theme/app_theme.dart';
import '../../actions/screens/my_actions_screen.dart';
import '../../session/screens/meeting_details_screen.dart';

enum InboxFilter {
  all,
  unreadOnly,
  actionsOnly,
  meetingsAndApprovals,
}

class InboxScreen extends StatefulWidget {
  final MeetingRepository repository;
  final String? tenantId;
  final String? userId;

  const InboxScreen({
    super.key,
    required this.repository,
    this.tenantId,
    this.userId,
  });

  @override
  State<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends State<InboxScreen> {
  List<InboxNotificationItem> _notifications = [];
  bool _isLoading = true;
  InboxFilter _activeFilter = InboxFilter.all;

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    setState(() => _isLoading = true);
    try {
      final items = await widget.repository.getInboxNotifications(
        tenantId: widget.tenantId,
        userId: widget.userId,
      );
      if (mounted) {
        setState(() {
          _notifications = items;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors du chargement de la boîte de réception : $e'),
            backgroundColor: AppTheme.statusRed,
          ),
        );
      }
    }
  }

  int get _unreadCount => _notifications.where((n) => !n.isRead).length;

  List<InboxNotificationItem> get _filteredNotifications {
    switch (_activeFilter) {
      case InboxFilter.all:
        return _notifications;
      case InboxFilter.unreadOnly:
        return _notifications.where((n) => !n.isRead).toList();
      case InboxFilter.actionsOnly:
        return _notifications
            .where((n) => n.eventType == NotificationEventType.actionAssigned)
            .toList();
      case InboxFilter.meetingsAndApprovals:
        return _notifications
            .where((n) =>
                n.eventType == NotificationEventType.approvalRequested ||
                n.eventType == NotificationEventType.transcriptionReady ||
                n.eventType == NotificationEventType.invitationReceived ||
                n.eventType == NotificationEventType.published)
            .toList();
    }
  }

  Future<void> _toggleReadStatus(InboxNotificationItem item) async {
    try {
      final effectiveTenantId = widget.tenantId ?? item.tenantId;
      final command = MarkNotificationReadCommand(
        notificationId: item.id,
        tenantId: effectiveTenantId,
        userId: widget.userId ?? item.recipientId,
        isRead: !item.isRead,
      );
      final updated = await widget.repository.markNotificationRead(command);
      if (mounted) {
        setState(() {
          final index = _notifications.indexWhere((n) => n.id == item.id);
          if (index != -1) {
            _notifications[index] = updated;
          }
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Impossible de modifier l\'état de lecture : $e'),
            backgroundColor: AppTheme.statusRed,
          ),
        );
      }
    }
  }

  Future<void> _markAllAsRead() async {
    if (_unreadCount == 0) return;
    try {
      final activeOrg = await widget.repository.getActiveOrganization();
      final effectiveTenantId = widget.tenantId ?? activeOrg?.id ?? 'org-001';
      final command = MarkAllNotificationsReadCommand(
        tenantId: effectiveTenantId,
        userId: widget.userId ?? 'usr-001',
      );
      final count = await widget.repository.markAllNotificationsRead(command);
      await _loadNotifications();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '$count notification(s) marquée(s) comme lue(s).',
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
            backgroundColor: AppTheme.primaryNavy,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur : $e'),
            backgroundColor: AppTheme.statusRed,
          ),
        );
      }
    }
  }

  Future<void> _handleDeepLinkNavigation(InboxNotificationItem item) async {
    // 1. Mark as read immediately on interaction
    if (!item.isRead) {
      await _toggleReadStatus(item);
    }

    if (!mounted) return;

    final deepLink = item.deepLink;

    // A. Action Item Deep Link
    if (deepLink.startsWith('reunitool://app/actions/') ||
        item.actionId != null ||
        item.eventType == NotificationEventType.actionAssigned) {
      try {
        final actions = await widget.repository.getMyActions(tenantId: widget.tenantId);
        if (!mounted) return;
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => MyActionsScreen(
              actions: actions,
              repository: widget.repository,
              tenantId: widget.tenantId,
            ),
          ),
        ).then((_) => _loadNotifications());
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Impossible d\'ouvrir l\'engagement : $e'),
              backgroundColor: AppTheme.statusRed,
            ),
          );
        }
      }
      return;
    }

    // B. Meeting Session Deep Link
    if (deepLink.startsWith('reunitool://app/meetings/') || item.meetingId.isNotEmpty) {
      final org = await widget.repository.getActiveOrganization();
      if (org != null) {
        final meetings = await widget.repository.getMeetings(org.id);
        final found = meetings.where((m) => m.id == item.meetingId).toList();
        if (found.isNotEmpty) {
          if (!mounted) return;
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => MeetingDetailsScreen(meeting: found.first),
            ),
          ).then((_) => _loadNotifications());
          return;
        }
      }

      // Safe fallback for revoked access, deleted draft, or stale deep link
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Séance introuvable ou accès révoqué (${item.meetingId}).'),
            backgroundColor: AppTheme.statusRed,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    }

    // C. Generic fallback
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Lien profond non reconnu ou cible archivée : $deepLink'),
          backgroundColor: AppTheme.primaryNavy,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredNotifications;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Icon(Icons.inbox_outlined, color: AppTheme.primaryNavy, size: 20),
            const SizedBox(width: 8),
            const Text(
              'Boîte de Réception',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.3,
              ),
            ),
            const SizedBox(width: 8),
            if (_unreadCount > 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: AppTheme.statusRed,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$_unreadCount',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
        actions: [
          IconButton(
            key: const Key('btn_mark_all_read'),
            icon: const Icon(Icons.done_all_outlined, size: 20),
            tooltip: 'Tout marquer comme lu',
            onPressed: _unreadCount > 0 ? _markAllAsRead : null,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          _buildFilterBar(),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: _loadNotifications,
                    child: filtered.isEmpty
                        ? _buildEmptyState()
                        : ListView.separated(
                            padding: const EdgeInsets.all(16.0),
                            itemCount: filtered.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final item = filtered[index];
                              return _buildNotificationCard(item);
                            },
                          ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: const BoxDecoration(
        color: AppTheme.surfaceCard,
        border: Border(
          bottom: BorderSide(color: AppTheme.borderNeutral, width: 1),
        ),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _buildFilterChip('Toutes', InboxFilter.all, _notifications.length),
            const SizedBox(width: 8),
            _buildFilterChip('Non lues', InboxFilter.unreadOnly, _unreadCount),
            const SizedBox(width: 8),
            _buildFilterChip(
              'Actions',
              InboxFilter.actionsOnly,
              _notifications.where((n) => n.eventType == NotificationEventType.actionAssigned).length,
            ),
            const SizedBox(width: 8),
            _buildFilterChip(
              'Séances & Visas',
              InboxFilter.meetingsAndApprovals,
              _notifications
                  .where((n) =>
                      n.eventType == NotificationEventType.approvalRequested ||
                      n.eventType == NotificationEventType.transcriptionReady ||
                      n.eventType == NotificationEventType.invitationReceived ||
                      n.eventType == NotificationEventType.published)
                  .length,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, InboxFilter filter, int count) {
    final isSelected = _activeFilter == filter;
    return InkWell(
      key: Key('filter_${filter.name}'),
      onTap: () => setState(() => _activeFilter = filter),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primaryNavy : AppTheme.surfaceSubtle,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppTheme.primaryNavy : AppTheme.borderNeutral,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                color: isSelected ? Colors.white : AppTheme.textSecondary,
              ),
            ),
            if (count > 0) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: isSelected ? Colors.white.withValues(alpha: 0.2) : AppTheme.borderNeutral,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$count',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: isSelected ? Colors.white : AppTheme.textPrimary,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildNotificationCard(InboxNotificationItem item) {
    final eventConfig = _getEventConfig(item.eventType);

    return Card(
      key: Key('notification_card_${item.id}'),
      elevation: item.isRead ? 0 : 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(
          color: item.isRead ? AppTheme.borderNeutral : AppTheme.primaryNavy.withValues(alpha: 0.4),
          width: item.isRead ? 1 : 1.5,
        ),
      ),
      color: item.isRead ? AppTheme.surfaceCard : const Color(0xFFF8FAFC),
      child: InkWell(
        onTap: () => _handleDeepLinkNavigation(item),
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(14.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header row: Icon, Type pill, Unread dot, Time ago, and Toggle button
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: eventConfig.color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Icon(eventConfig.icon, size: 16, color: eventConfig.color),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: eventConfig.color.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      item.eventType.label.toUpperCase(),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: eventConfig.color,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                  if (!item.isRead) ...[
                    const SizedBox(width: 6),
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: AppTheme.statusRed,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                  const Spacer(),
                  Text(
                    _formatTimeAgo(item.createdAt),
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppTheme.textMuted,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    key: Key('btn_toggle_read_${item.id}'),
                    icon: Icon(
                      item.isRead ? Icons.mark_email_read_outlined : Icons.mark_email_unread_outlined,
                      size: 18,
                      color: item.isRead ? AppTheme.textMuted : AppTheme.primaryNavy,
                    ),
                    tooltip: item.isRead ? 'Marquer comme non lu' : 'Marquer comme lu',
                    onPressed: () => _toggleReadStatus(item),
                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                    padding: EdgeInsets.zero,
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Title
              Text(
                item.title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: item.isRead ? FontWeight.w600 : FontWeight.w800,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 6),

              // Confidentiality-safe Preview Body
              Text(
                item.body,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppTheme.textSecondary,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 10),

              // Metadata tags and action row
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  // Origin meeting tag
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceSubtle,
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: AppTheme.borderNeutral),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.meeting_room_outlined, size: 12, color: AppTheme.textMuted),
                        const SizedBox(width: 4),
                        Text(
                          item.meetingTitle,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.primaryNavy,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Actor tag if available
                  if (item.actorName != null)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceSubtle,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: AppTheme.borderNeutral),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.person_outline, size: 12, color: AppTheme.textMuted),
                          const SizedBox(width: 4),
                          Text(
                            item.actorName!,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),

                  // Action Priority if available
                  if (item.actionPriority != null)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: _getPriorityColor(item.actionPriority!).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        item.actionPriority!.label,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: _getPriorityColor(item.actionPriority!),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),

              // Deep link navigation call to action
              Align(
                alignment: Alignment.centerRight,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _getDeepLinkActionLabel(item),
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primaryNavy,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(Icons.arrow_forward_rounded, size: 14, color: AppTheme.primaryNavy),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.surfaceSubtle,
                shape: BoxShape.circle,
                border: Border.all(color: AppTheme.borderNeutral),
              ),
              child: const Icon(Icons.notifications_off_outlined, size: 36, color: AppTheme.textMuted),
            ),
            const SizedBox(height: 16),
            const Text(
              'Boîte de réception vide',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Vos convocations, visas d\'approbation et actions assignées apparaîtront ici avec des aperçus sécurisés.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: AppTheme.textSecondary, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }

  String _getDeepLinkActionLabel(InboxNotificationItem item) {
    if (item.eventType == NotificationEventType.actionAssigned || item.actionId != null) {
      return 'Ouvrir l\'engagement';
    }
    if (item.eventType == NotificationEventType.approvalRequested) {
      return 'Examiner le visa';
    }
    if (item.eventType == NotificationEventType.published) {
      return 'Consulter le PV';
    }
    return 'Voir la séance';
  }

  Color _getPriorityColor(ActionPriority priority) {
    switch (priority) {
      case ActionPriority.low:
        return const Color(0xFF64748B);
      case ActionPriority.medium:
        return const Color(0xFF0284C7);
      case ActionPriority.high:
        return const Color(0xFFD97706);
      case ActionPriority.urgent:
        return AppTheme.statusRed;
    }
  }

  _EventConfig _getEventConfig(NotificationEventType type) {
    switch (type) {
      case NotificationEventType.actionAssigned:
        return const _EventConfig(Icons.assignment_outlined, Color(0xFFB45309));
      case NotificationEventType.approvalRequested:
        return const _EventConfig(Icons.rate_review_outlined, Color(0xFFC2410C));
      case NotificationEventType.transcriptionReady:
        return const _EventConfig(Icons.graphic_eq_outlined, Color(0xFF2563EB));
      case NotificationEventType.invitationReceived:
        return const _EventConfig(Icons.event_available_outlined, Color(0xFF0F766E));
      case NotificationEventType.published:
        return const _EventConfig(Icons.verified_outlined, Color(0xFF047857));
    }
  }

  String _formatTimeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'À l\'instant';
    if (diff.inMinutes < 60) return 'Il y a ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'Il y a ${diff.inHours} h';
    if (diff.inDays == 1) return 'Hier';
    return 'Il y a ${diff.inDays} j';
  }
}

class _EventConfig {
  final IconData icon;
  final Color color;
  const _EventConfig(this.icon, this.color);
}
