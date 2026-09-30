import 'package:flutter/material.dart';
import '../../../core/models/models.dart';
import '../../../core/repositories/meeting_repository.dart';
import '../../../core/theme/app_theme.dart';

/// Screen SCR-M04: "Mes Engagements"
/// Implements personal commitments tracking, status transitions, evidence playback,
/// and bounded progress notes according to Reunitool UX & Architecture specifications.
class MyActionsScreen extends StatefulWidget {
  final List<ActionItem>? actions;
  final MeetingRepository? repository;
  final String? tenantId;
  final String? currentUserId;

  const MyActionsScreen({
    super.key,
    this.actions,
    this.repository,
    this.tenantId,
    this.currentUserId,
  });

  @override
  State<MyActionsScreen> createState() => _MyActionsScreenState();
}

class _MyActionsScreenState extends State<MyActionsScreen> {
  late List<ActionItem> _allActions;
  ActionStatus? _selectedStatusFilter; // null means 'Tous'
  String _searchQuery = '';
  bool _isLoading = false;
  String? _updatingActionId;

  @override
  void initState() {
    super.initState();
    _allActions = List<ActionItem>.from(widget.actions ?? []);
    if (_allActions.isEmpty && widget.repository != null) {
      _loadActions();
    }
  }

  Future<void> _loadActions() async {
    if (widget.repository == null) return;
    setState(() => _isLoading = true);
    try {
      final items = await widget.repository!.getMyActions(tenantId: widget.tenantId);
      if (mounted) {
        setState(() {
          _allActions = List<ActionItem>.from(items);
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors du chargement des engagements : $e'),
            backgroundColor: AppTheme.statusRed,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  List<ActionItem> get _filteredActions {
    return _allActions.where((action) {
      if (_selectedStatusFilter != null && action.status != _selectedStatusFilter) {
        return false;
      }
      if (_searchQuery.trim().isNotEmpty) {
        final query = _searchQuery.toLowerCase().trim();
        final matchTitle = action.title.toLowerCase().contains(query);
        final matchMeeting = action.meetingTitle.toLowerCase().contains(query);
        final matchNote = action.progressNote?.toLowerCase().contains(query) ?? false;
        if (!matchTitle && !matchMeeting && !matchNote) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  Future<void> _onStatusChanged(ActionItem action, ActionStatus newStatus) async {
    if (action.status == newStatus) return;

    if (widget.repository == null) {
      // Local-only update when no repository provided
      final idx = _allActions.indexWhere((a) => a.id == action.id);
      if (idx != -1) {
        setState(() {
          _allActions[idx] = action.copyWith(
            status: newStatus,
            revision: action.revision + 1,
            updatedAt: DateTime.now(),
          );
        });
      }
      return;
    }

    setState(() => _updatingActionId = action.id);
    final previousAction = action;

    // Optimistic UI update
    final idx = _allActions.indexWhere((a) => a.id == action.id);
    if (idx != -1) {
      setState(() {
        _allActions[idx] = action.copyWith(
          status: newStatus,
          revision: action.revision + 1,
          updatedAt: DateTime.now(),
        );
      });
    }

    try {
      final cmd = UpdateActionStatusCommand(
        actionId: action.id,
        tenantId: action.tenantId,
        actorId: widget.currentUserId ?? action.assigneeId,
        newStatus: newStatus,
        expectedRevision: action.revision,
      );
      final updated = await widget.repository!.updateActionStatus(cmd);
      if (mounted) {
        setState(() {
          final targetIdx = _allActions.indexWhere((a) => a.id == action.id);
          if (targetIdx != -1) {
            _allActions[targetIdx] = updated;
          }
          _updatingActionId = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Statut mis à jour : ${newStatus.label} (Rév. ${updated.revision})',
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
            backgroundColor: AppTheme.primaryNavy,
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      // Rollback on failure
      if (mounted) {
        setState(() {
          final targetIdx = _allActions.indexWhere((a) => a.id == action.id);
          if (targetIdx != -1) {
            _allActions[targetIdx] = previousAction;
          }
          _updatingActionId = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Impossible de modifier le statut : $e'),
            backgroundColor: AppTheme.statusRed,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _openEditProgressNoteDialog(ActionItem action) async {
    final controller = TextEditingController(text: action.progressNote ?? '');
    String? errorMessage;

    final updatedNote = await showDialog<String>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Row(
                children: const [
                  Icon(Icons.edit_note_outlined, color: AppTheme.primaryNavy, size: 20),
                  SizedBox(width: 8),
                  Text('Note d\'avancement', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      action.title,
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textSecondary),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      key: const Key('input_progress_note'),
                      controller: controller,
                      maxLength: 500,
                      maxLines: 4,
                      style: const TextStyle(fontSize: 13),
                      decoration: InputDecoration(
                        hintText: 'Ex: Devis prestataires validés, comparatif transmis...',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(4)),
                        errorText: errorMessage,
                        contentPadding: const EdgeInsets.all(12),
                      ),
                      onChanged: (val) {
                        setDialogState(() {
                          errorMessage = null;
                        });
                      },
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Périmètre MVP : note factuelle concise (500 car. max). Fils de discussion exclus.',
                      style: TextStyle(fontSize: 10, color: AppTheme.textMuted, fontStyle: FontStyle.italic),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('ANNULER', style: TextStyle(color: AppTheme.textSecondary)),
                ),
                ElevatedButton(
                  key: const Key('btn_save_progress_note'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryNavy,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                  ),
                  onPressed: () {
                    final text = controller.text.trim();
                    // Validate control characters
                    final controlRegex = RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F]');
                    if (controlRegex.hasMatch(text)) {
                      setDialogState(() {
                        errorMessage = 'Caractères de contrôle non autorisés.';
                      });
                      return;
                    }
                    Navigator.of(context).pop(text);
                  },
                  child: const Text('ENREGISTRER'),
                ),
              ],
            );
          },
        );
      },
    );

    if (updatedNote == null) return;

    if (widget.repository == null) {
      final idx = _allActions.indexWhere((a) => a.id == action.id);
      if (idx != -1) {
        setState(() {
          _allActions[idx] = action.copyWith(
            progressNote: updatedNote.isEmpty ? null : updatedNote,
            revision: action.revision + 1,
            updatedAt: DateTime.now(),
          );
        });
      }
      return;
    }

    setState(() => _updatingActionId = action.id);
    final previousAction = action;

    try {
      final cmd = UpdateActionProgressNoteCommand(
        actionId: action.id,
        tenantId: action.tenantId,
        actorId: widget.currentUserId ?? action.assigneeId,
        progressNote: updatedNote,
        expectedRevision: action.revision,
      );
      final updated = await widget.repository!.updateActionProgressNote(cmd);
      if (mounted) {
        setState(() {
          final targetIdx = _allActions.indexWhere((a) => a.id == action.id);
          if (targetIdx != -1) {
            _allActions[targetIdx] = updated;
          }
          _updatingActionId = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Note d\'avancement enregistrée (Rév. ${updated.revision})',
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
            backgroundColor: AppTheme.primaryNavy,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          final targetIdx = _allActions.indexWhere((a) => a.id == action.id);
          if (targetIdx != -1) {
            _allActions[targetIdx] = previousAction;
          }
          _updatingActionId = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors de l\'enregistrement de la note : $e'),
            backgroundColor: AppTheme.statusRed,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _openAudioEvidenceDialog(ActionItem action) {
    showDialog(
      context: context,
      builder: (context) {
        return _AudioEvidenceModal(action: action);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredActions;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Mes Engagements (SCR-M04)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            Text(
              '${_allActions.where((a) => a.status != ActionStatus.completed && a.status != ActionStatus.cancelled).length} engagement(s) actif(s)',
              style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
            ),
          ],
        ),
        actions: [
          IconButton(
            key: const Key('btn_refresh_actions'),
            icon: const Icon(Icons.refresh, size: 20),
            tooltip: 'Actualiser la liste',
            onPressed: _loadActions,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadActions,
        color: AppTheme.primaryNavy,
        child: Column(
          children: [
            _buildSearchBar(),
            _buildStatusFilterTabs(),
            const Divider(height: 1),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator(color: AppTheme.primaryNavy))
                  : filtered.isEmpty
                      ? _buildEmptyState()
                      : ListView.separated(
                          padding: const EdgeInsets.all(16.0),
                          itemCount: filtered.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final action = filtered[index];
                            return _buildActionCard(action);
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: TextField(
        key: const Key('input_search_actions'),
        decoration: InputDecoration(
          hintText: 'Rechercher par titre, réunion...',
          hintStyle: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
          prefixIcon: const Icon(Icons.search, size: 18, color: AppTheme.textMuted),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear, size: 16),
                  onPressed: () => setState(() => _searchQuery = ''),
                )
              : null,
          filled: true,
          fillColor: AppTheme.surfaceSubtle,
          contentPadding: const EdgeInsets.symmetric(vertical: 8),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(4),
            borderSide: const BorderSide(color: AppTheme.borderNeutral),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(4),
            borderSide: const BorderSide(color: AppTheme.borderNeutral),
          ),
        ),
        onChanged: (val) => setState(() => _searchQuery = val),
      ),
    );
  }

  Widget _buildStatusFilterTabs() {
    final filters = [
      _FilterOption(label: 'Tous', status: null, count: _allActions.length),
      _FilterOption(
        label: 'À faire',
        status: ActionStatus.pending,
        count: _allActions.where((a) => a.status == ActionStatus.pending).length,
      ),
      _FilterOption(
        label: 'En cours',
        status: ActionStatus.inProgress,
        count: _allActions.where((a) => a.status == ActionStatus.inProgress).length,
      ),
      _FilterOption(
        label: 'Bloqué',
        status: ActionStatus.blocked,
        count: _allActions.where((a) => a.status == ActionStatus.blocked).length,
      ),
      _FilterOption(
        label: 'Terminé',
        status: ActionStatus.completed,
        count: _allActions.where((a) => a.status == ActionStatus.completed).length,
      ),
    ];

    return Container(
      height: 44,
      color: Colors.white,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        scrollDirection: Axis.horizontal,
        itemCount: filters.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final filter = filters[index];
          final isSelected = _selectedStatusFilter == filter.status;
          return InkWell(
            key: Key('filter_status_${filter.status?.toSerializedString() ?? "ALL"}'),
            onTap: () => setState(() => _selectedStatusFilter = filter.status),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: isSelected ? AppTheme.primaryNavy : AppTheme.surfaceSubtle,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(
                  color: isSelected ? AppTheme.primaryNavy : AppTheme.borderNeutral,
                ),
              ),
              child: Row(
                children: [
                  Text(
                    filter.label,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: isSelected ? Colors.white : AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(
                      color: isSelected ? Colors.white.withValues(alpha: 0.25) : Colors.black.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${filter.count}',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: isSelected ? Colors.white : AppTheme.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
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
              child: const Icon(Icons.assignment_turned_in_outlined, size: 36, color: AppTheme.textMuted),
            ),
            const SizedBox(height: 16),
            const Text(
              'Aucun engagement trouvé',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
            ),
            const SizedBox(height: 6),
            Text(
              _searchQuery.isNotEmpty || _selectedStatusFilter != null
                  ? 'Aucune action ne correspond aux critères de filtre appliqués.'
                  : 'Aucune action assignée pour le moment.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
            ),
            if (_searchQuery.isNotEmpty || _selectedStatusFilter != null) ...[
              const SizedBox(height: 12),
              OutlinedButton(
                key: const Key('btn_clear_filters'),
                onPressed: () {
                  setState(() {
                    _searchQuery = '';
                    _selectedStatusFilter = null;
                  });
                },
                child: const Text('RÉINITIALISER LES FILTRES', style: TextStyle(fontSize: 11)),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildActionCard(ActionItem action) {
    final isMutating = _updatingActionId == action.id;

    return Card(
      key: Key('card_action_${action.id}'),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: BorderSide(
          color: action.status == ActionStatus.blocked
              ? AppTheme.statusRed.withValues(alpha: 0.3)
              : AppTheme.borderNeutral,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Row 1: Priority + Origin Meeting + Due date
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildPriorityChip(action.priority),
                const SizedBox(width: 8),
                Expanded(
                  child: Row(
                    children: [
                      const Icon(Icons.event_note, size: 13, color: AppTheme.textMuted),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          'Issu de : ${action.meetingTitle}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppTheme.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                _buildDueDateBadge(action),
              ],
            ),
            const SizedBox(height: 10),

            // Row 2: Title
            Text(
              action.title,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
                height: 1.3,
              ),
            ),

            if (action.description != null && action.description!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                action.description!,
                style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
              ),
            ],

            const SizedBox(height: 12),

            // Row 3: Audio Evidence Button (Section 12.1 / P0-W4)
            if (action.evidence != null) ...[
              Container(
                decoration: BoxDecoration(
                  color: AppTheme.surfaceSubtle,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: AppTheme.borderNeutral),
                ),
                child: InkWell(
                  key: Key('btn_audio_evidence_${action.id}'),
                  onTap: () => _openAudioEvidenceDialog(action),
                  borderRadius: BorderRadius.circular(4),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.volume_up, size: 14, color: AppTheme.primaryNavy),
                        const SizedBox(width: 6),
                        Text(
                          action.audioEvidenceLabel ?? 'Extrait source',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.primaryNavy,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Text(
                          '• Preuve orale',
                          style: TextStyle(fontSize: 10, color: AppTheme.textMuted),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],

            // Row 4: Progress Note (AC-05 / Ticket 12.8)
            _buildProgressNoteSection(action),

            const Divider(height: 20),

            // Row 5: Assignee + Status segmented control + Revision badge
            Row(
              children: [
                const Icon(Icons.person_outline, size: 14, color: AppTheme.textMuted),
                const SizedBox(width: 4),
                Text(
                  action.assigneeName,
                  style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                ),
                const Spacer(),
                Text(
                  'Rév. ${action.revision}',
                  style: const TextStyle(fontSize: 10, fontFamily: 'monospace', color: AppTheme.textMuted),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Segmented Status Selector
            isMutating
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 4),
                      child: SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.primaryNavy),
                      ),
                    ),
                  )
                : _buildStatusSelector(action),
          ],
        ),
      ),
    );
  }

  Widget _buildDueDateBadge(ActionItem action) {
    final now = DateTime.now();
    final isOverdue = action.isOverdue;
    final diffDays = action.dueDate.difference(now).inDays;

    String text;
    Color color;

    if (action.status == ActionStatus.completed) {
      text = 'Terminé';
      color = AppTheme.statusGreen;
    } else if (isOverdue) {
      text = 'En retard (${diffDays.abs()} j)';
      color = AppTheme.statusRed;
    } else if (diffDays == 0) {
      text = 'Aujourd\'hui';
      color = AppTheme.statusAmber;
    } else if (diffDays <= 3) {
      text = 'Dans $diffDays j';
      color = AppTheme.statusAmber;
    } else {
      text = '${action.dueDate.day.toString().padLeft(2, '0')}/${action.dueDate.month.toString().padLeft(2, '0')}';
      color = AppTheme.textMuted;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: color),
      ),
    );
  }

  Widget _buildProgressNoteSection(ActionItem action) {
    final hasNote = action.progressNote != null && action.progressNote!.trim().isNotEmpty;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: hasNote ? const Color(0xFFF8FAFC) : Colors.transparent,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: hasNote ? const Color(0xFFE2E8F0) : Colors.transparent),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            hasNote ? Icons.notes_outlined : Icons.add_comment_outlined,
            size: 14,
            color: hasNote ? AppTheme.primaryNavy : AppTheme.textMuted,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: hasNote
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Note d\'avancement :',
                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppTheme.textSecondary),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        action.progressNote!,
                        style: const TextStyle(fontSize: 11, color: AppTheme.textPrimary),
                      ),
                    ],
                  )
                : const Text(
                    'Aucune note d\'avancement consignée.',
                    style: TextStyle(fontSize: 11, color: AppTheme.textMuted, fontStyle: FontStyle.italic),
                  ),
          ),
          InkWell(
            key: Key('btn_edit_note_${action.id}'),
            onTap: () => _openEditProgressNoteDialog(action),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: Text(
                hasNote ? 'Modifier' : '+ Ajouter',
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppTheme.primaryNavy),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusSelector(ActionItem action) {
    final statuses = [
      ActionStatus.pending,
      ActionStatus.inProgress,
      ActionStatus.blocked,
      ActionStatus.completed,
    ];

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surfaceSubtle,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: AppTheme.borderNeutral),
      ),
      child: Row(
        children: statuses.map((status) {
          final isSelected = action.status == status;
          Color activeBg;
          Color activeText;

          switch (status) {
            case ActionStatus.pending:
              activeBg = AppTheme.statusAmber.withValues(alpha: 0.15);
              activeText = const Color(0xFFB45309);
              break;
            case ActionStatus.inProgress:
              activeBg = AppTheme.accentBlue.withValues(alpha: 0.15);
              activeText = AppTheme.accentBlue;
              break;
            case ActionStatus.blocked:
              activeBg = AppTheme.statusRed.withValues(alpha: 0.15);
              activeText = AppTheme.statusRed;
              break;
            case ActionStatus.completed:
              activeBg = AppTheme.statusGreen.withValues(alpha: 0.15);
              activeText = AppTheme.statusGreen;
              break;
            case ActionStatus.cancelled:
              activeBg = AppTheme.secondarySlate.withValues(alpha: 0.15);
              activeText = AppTheme.secondarySlate;
              break;
          }

          return Expanded(
            child: InkWell(
              key: Key('btn_status_${action.id}_${status.toSerializedString()}'),
              onTap: () => _onStatusChanged(action, status),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 6),
                decoration: BoxDecoration(
                  color: isSelected ? activeBg : Colors.transparent,
                  borderRadius: BorderRadius.circular(3),
                  border: isSelected
                      ? Border.all(color: activeText.withValues(alpha: 0.4))
                      : null,
                ),
                alignment: Alignment.center,
                child: Text(
                  status.label,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
                    color: isSelected ? activeText : AppTheme.textMuted,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildPriorityChip(ActionPriority priority) {
    Color color;
    String label = priority.label;
    switch (priority) {
      case ActionPriority.urgent:
        color = AppTheme.statusRed;
        break;
      case ActionPriority.high:
        color = const Color(0xFFC2410C);
        break;
      case ActionPriority.medium:
        color = AppTheme.statusAmber;
        break;
      case ActionPriority.low:
        color = AppTheme.secondarySlate;
        break;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: color, letterSpacing: 0.5),
      ),
    );
  }
}

class _FilterOption {
  final String label;
  final ActionStatus? status;
  final int count;
  const _FilterOption({required this.label, required this.status, required this.count});
}

/// Modal dialog providing playback simulation of oral source evidence anchor.
class _AudioEvidenceModal extends StatefulWidget {
  final ActionItem action;
  const _AudioEvidenceModal({required this.action});

  @override
  State<_AudioEvidenceModal> createState() => _AudioEvidenceModalState();
}

class _AudioEvidenceModalState extends State<_AudioEvidenceModal> {
  bool _isPlaying = false;
  double _playbackPosition = 0.0; // 0.0 to 1.0

  @override
  Widget build(BuildContext context) {
    final evidence = widget.action.evidence;
    final durationSec = evidence?.audioDurationSeconds ?? 18;

    return AlertDialog(
      key: const Key('modal_audio_evidence'),
      title: Row(
        children: [
          const Icon(Icons.volume_up, color: AppTheme.primaryNavy, size: 20),
          const SizedBox(width: 8),
          const Text('Preuve Orale Contextuelle', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          const Spacer(),
          IconButton(
            icon: const Icon(Icons.close, size: 18),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.surfaceSubtle,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: AppTheme.borderNeutral),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.action.meetingTitle,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.primaryNavy),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Engagement oral de ${widget.action.assigneeName}',
                    style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                  ),
                ],
              ),
            ),
            if (evidence?.transcriptSnippet != null) ...[
              const SizedBox(height: 12),
              const Text('Extrait transcript réconcilié :', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: const Color(0xFFCBD5E1)),
                ),
                child: Text(
                  '« ${evidence!.transcriptSnippet} »',
                  style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic, height: 1.3),
                ),
              ),
            ],
            const SizedBox(height: 16),
            // Player controls
            Row(
              children: [
                IconButton(
                  key: const Key('btn_modal_play_pause'),
                  icon: Icon(
                    _isPlaying ? Icons.pause_circle_filled : Icons.play_circle_filled,
                    size: 36,
                    color: AppTheme.primaryNavy,
                  ),
                  onPressed: () {
                    setState(() {
                      _isPlaying = !_isPlaying;
                      if (_isPlaying && _playbackPosition >= 1.0) {
                        _playbackPosition = 0.0;
                      }
                    });
                  },
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      LinearProgressIndicator(
                        value: _playbackPosition,
                        backgroundColor: AppTheme.borderNeutral,
                        color: AppTheme.primaryNavy,
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '00:${(_playbackPosition * durationSec).toInt().toString().padLeft(2, '0')}',
                            style: const TextStyle(fontSize: 10, fontFamily: 'monospace', color: AppTheme.textMuted),
                          ),
                          Text(
                            '00:${durationSec.toString().padLeft(2, '0')}',
                            style: const TextStyle(fontSize: 10, fontFamily: 'monospace', color: AppTheme.textMuted),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('FERMER', style: TextStyle(color: AppTheme.primaryNavy)),
        ),
      ],
    );
  }
}
