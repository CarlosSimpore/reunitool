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
              child: Text('Aucune action assignée pour le moment.'),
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
                              'Échéance : ${action.dueDate.day}/${action.dueDate.month}/${action.dueDate.year}',
                              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          action.title,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(Icons.person_outline, size: 16, color: Colors.grey),
                            const SizedBox(width: 4),
                            Text(
                              action.assigneeName,
                              style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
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
        color = Colors.red;
        label = 'URGENT';
        break;
      case ActionPriority.high:
        color = Colors.deepOrange;
        label = 'ÉLEVÉE';
        break;
      case ActionPriority.medium:
        color = Colors.amber.shade800;
        label = 'MOYENNE';
        break;
      case ActionPriority.low:
        color = Colors.blueGrey;
        label = 'BASSE';
        break;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: color),
      ),
    );
  }

  Widget _buildStatusBadge(ActionStatus status) {
    switch (status) {
      case ActionStatus.completed:
        return const Row(
          children: [
            Icon(Icons.check_circle, size: 16, color: AppTheme.statusGreen),
            SizedBox(width: 4),
            Text('Terminé', style: TextStyle(fontSize: 12, color: AppTheme.statusGreen, fontWeight: FontWeight.w600)),
          ],
        );
      case ActionStatus.inProgress:
        return const Row(
          children: [
            Icon(Icons.timelapse, size: 16, color: AppTheme.accentIndigo),
            SizedBox(width: 4),
            Text('En cours', style: TextStyle(fontSize: 12, color: AppTheme.accentIndigo, fontWeight: FontWeight.w600)),
          ],
        );
      case ActionStatus.pending:
        return const Row(
          children: [
            Icon(Icons.schedule, size: 16, color: AppTheme.statusAmber),
            SizedBox(width: 4),
            Text('À faire', style: TextStyle(fontSize: 12, color: AppTheme.statusAmber, fontWeight: FontWeight.w600)),
          ],
        );
    }
  }
}
