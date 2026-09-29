import 'package:flutter/material.dart';
import '../../../core/models/models.dart';
import '../../../core/theme/app_theme.dart';

class MyActionsScreen extends StatelessWidget {
  final List<ActionItem> actions;

  const MyActionsScreen({
    super.key,
    required this.actions,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mes Engagements (SCR-M04)'),
      ),
      body: actions.isEmpty
          ? const Center(
              child: Text(
                'Aucune action assignée pour le moment.',
                style: TextStyle(fontSize: 13, color: AppTheme.textMuted),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16.0),
              itemCount: actions.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final action = actions[index];
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            _buildPriorityChip(action.priority),
                            const Spacer(),
                            Text(
                              'Échéance : ${action.dueDate.day.toString().padLeft(2, '0')}/${action.dueDate.month.toString().padLeft(2, '0')}/${action.dueDate.year}',
                              style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          action.title,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(Icons.person_outline, size: 14, color: AppTheme.textMuted),
                            const SizedBox(width: 4),
                            Text(
                              action.assigneeName,
                              style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                            ),
                            const Spacer(),
                            _buildStatusBadge(action.status),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }

  Widget _buildPriorityChip(ActionPriority priority) {
    Color color;
    String label;
    switch (priority) {
      case ActionPriority.urgent:
        color = AppTheme.statusRed;
        label = 'URGENT';
        break;
      case ActionPriority.high:
        color = const Color(0xFFC2410C); // Deep rust/orange
        label = 'ÉLEVÉE';
        break;
      case ActionPriority.medium:
        color = AppTheme.statusAmber;
        label = 'MOYENNE';
        break;
      case ActionPriority.low:
        color = AppTheme.secondarySlate;
        label = 'BASSE';
        break;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(4), // Rectangular, No Pill
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: color, letterSpacing: 0.5),
      ),
    );
  }

  Widget _buildStatusBadge(ActionStatus status) {
    switch (status) {
      case ActionStatus.completed:
        return const Row(
          children: [
            Icon(Icons.check_circle_outline, size: 14, color: AppTheme.statusGreen),
            SizedBox(width: 4),
            Text('Terminé', style: TextStyle(fontSize: 11, color: AppTheme.statusGreen, fontWeight: FontWeight.w700)),
          ],
        );
      case ActionStatus.inProgress:
        return const Row(
          children: [
            Icon(Icons.timelapse_outlined, size: 14, color: AppTheme.accentBlue),
            SizedBox(width: 4),
            Text('En cours', style: TextStyle(fontSize: 11, color: AppTheme.accentBlue, fontWeight: FontWeight.w700)),
          ],
        );
      case ActionStatus.pending:
        return const Row(
          children: [
            Icon(Icons.schedule, size: 14, color: AppTheme.statusAmber),
            SizedBox(width: 4),
            Text('À faire', style: TextStyle(fontSize: 11, color: AppTheme.statusAmber, fontWeight: FontWeight.w700)),
          ],
        );
    }
  }
}
