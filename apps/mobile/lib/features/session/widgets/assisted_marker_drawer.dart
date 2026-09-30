import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/models/models.dart';
import '../../../core/repositories/meeting_repository.dart';
import '../../../core/theme/app_theme.dart';

/// Tiroir / Console de marquage rapide en séance — Surface SCR-M03 (EXPERIENCE.md)
/// Fournit jusqu'à 5 actions rapides prioritaires candidates :
/// 1. Ordre du Jour
/// 2. Orateur (avec UNKNOWN_SPEAKER)
/// 3. Décision candidate
/// 4. Action candidate
/// 5. Note textuelle
///
/// Règle d'or : De simples indications candidates pour la réconciliation,
/// sans jamais devenir des prérequis pour la capture ni pour la vérité confirmée.
class AssistedMarkerDrawer extends StatefulWidget {
  final String sessionId;
  final String meetingId;
  final String tenantId;
  final MeetingRepository repository;
  final int Function() getCurrentTimestampMs;
  final List<String> agendaPoints;
  final List<String> participants;
  final VoidCallback? onMarkerAdded;
  final bool isRecording;
  final bool isInterrupted;

  const AssistedMarkerDrawer({
    super.key,
    required this.sessionId,
    required this.meetingId,
    required this.tenantId,
    required this.repository,
    required this.getCurrentTimestampMs,
    this.agendaPoints = const [],
    this.participants = const [],
    this.onMarkerAdded,
    this.isRecording = true,
    this.isInterrupted = false,
  });

  @override
  State<AssistedMarkerDrawer> createState() => _AssistedMarkerDrawerState();
}

class _AssistedMarkerDrawerState extends State<AssistedMarkerDrawer> {
  List<AssistedMarker> _markers = [];
  bool _isLoading = false;
  bool _isSyncing = false;
  String _activeAgendaPoint = 'Point 1 : Approbation du PV';
  String _activeSpeaker = MarkerSpeakerConstants.unknownSpeakerName;
  String? _activeSpeakerId = MarkerSpeakerConstants.unknownSpeakerId;

  late final StreamSubscription<bool>? _featureFlagSub;
  bool _isFeatureEnabled = true;

  @override
  void initState() {
    super.initState();
    _isFeatureEnabled = widget.repository.featureFlags.isAssistedMarkersEnabled;
    _featureFlagSub = widget.repository.featureFlags.onAssistedMarkersChanged.listen((enabled) {
      if (mounted) setState(() => _isFeatureEnabled = enabled);
    });
    if (widget.agendaPoints.isNotEmpty) {
      _activeAgendaPoint = widget.agendaPoints.first;
    }
    _loadMarkers();
  }

  @override
  void dispose() {
    _featureFlagSub?.cancel();
    super.dispose();
  }

  Future<void> _loadMarkers() async {
    try {
      final markers = await widget.repository.getAssistedMarkers(widget.sessionId);
      if (mounted) {
        setState(() {
          _markers = markers;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _formatTimestamp(int ms) {
    final totalSeconds = ms ~/ 1000;
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  Future<void> _addMarker({
    required MarkerType type,
    String? label,
    String? speakerId,
    String? speakerName,
    String? agendaItemId,
    String? agendaItemTitle,
    String? actionTitle,
    String? actionAssignee,
    String? noteText,
  }) async {
    if (!_isFeatureEnabled) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Mode Assisted désactivé par feature flag.'),
          backgroundColor: AppTheme.textSecondary,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        ),
      );
      return;
    }

    final timestampMs = widget.getCurrentTimestampMs();
    final idempotencyKey = 'marker_${widget.sessionId}_${DateTime.now().microsecondsSinceEpoch}';

    final command = CreateMarkerCommand(
      sessionId: widget.sessionId,
      meetingId: widget.meetingId,
      tenantId: widget.tenantId,
      type: type,
      timestampMs: timestampMs,
      idempotencyKey: idempotencyKey,
      label: label,
      speakerId: speakerId,
      speakerName: speakerName,
      agendaItemId: agendaItemId,
      agendaItemTitle: agendaItemTitle,
      actionTitle: actionTitle,
      actionAssignee: actionAssignee,
      noteText: noteText,
    );

    try {
      await widget.repository.addAssistedMarker(command);
      await _loadMarkers();
      widget.onMarkerAdded?.call();

      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.bookmark_added_outlined, color: Colors.white, size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Marqueur posé [${_formatTimestamp(timestampMs)}] : ${label ?? type.toContractString()}',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            backgroundColor: AppTheme.primaryNavy,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 2),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
          ),
        );
      }
    } on FeatureFlagDisabledException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Erreur : Fonctionnalité marqueurs assistés désactivée.'),
            backgroundColor: AppTheme.statusRed,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
          ),
        );
      }
    } on UnauthorizedTenantException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message),
            backgroundColor: AppTheme.statusRed,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
          ),
        );
      }
    } catch (e) {
      // Règle d'or : L'enregistrement audio continue de manière totalement indemne
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Échec de la pose du marqueur (enregistrement audio préservé) : $e'),
            backgroundColor: AppTheme.statusRed,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
          ),
        );
      }
    }
  }

  Future<void> _onSyncMarkers() async {
    setState(() => _isSyncing = true);
    try {
      final result = await widget.repository.syncAssistedMarkers(widget.sessionId, tenantId: widget.tenantId);
      await _loadMarkers();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Marqueurs synchronisés : ${result.syncedMarkers}/${result.totalMarkers} transmis avec succès.',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
            backgroundColor: AppTheme.primaryNavy,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Synchronisation différée : serveur indisponible ($e). Données locales préservées.'),
            backgroundColor: AppTheme.statusAmber,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSyncing = false);
    }
  }

  // --- ACTIONS RAPIDES ---

  void _showAgendaSelector() {
    final points = widget.agendaPoints.isNotEmpty
        ? widget.agendaPoints
        : [
            'Point 1 : Approbation du PV',
            'Point 2 : Gouvernance et conformité OHADA',
            'Point 3 : Examen des résolutions d\'investissement Q3',
            'Point 4 : Questions diverses et clôture',
          ];

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(8)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'POINTER L\'ORDRE DU JOUR ACTIF',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                  color: AppTheme.primaryNavy,
                ),
              ),
              const SizedBox(height: 12),
              ...points.asMap().entries.map((entry) {
                final idx = entry.key + 1;
                final point = entry.value;
                return ListTile(
                  key: Key('item_agenda_$idx'),
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    radius: 12,
                    backgroundColor: AppTheme.surfaceSubtle,
                    child: Text('$idx', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppTheme.primaryNavy)),
                  ),
                  title: Text(point, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  onTap: () {
                    Navigator.pop(ctx);
                    setState(() => _activeAgendaPoint = point);
                    _addMarker(
                      type: MarkerType.agenda,
                      label: 'Changement de point : $point',
                      agendaItemId: 'agenda_point_$idx',
                      agendaItemTitle: point,
                    );
                  },
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  void _showSpeakerSelector() {
    final speakers = [
      {'id': MarkerSpeakerConstants.unknownSpeakerId, 'name': MarkerSpeakerConstants.unknownSpeakerName},
      if (widget.participants.isNotEmpty)
        ...widget.participants.map((p) => {'id': 'user_${p.hashCode}', 'name': p})
      else ...[
        {'id': 'user_001', 'name': 'Jean Dupont (Président)'},
        {'id': 'user_002', 'name': 'Mariam Ouedraogo (Secrétaire)'},
        {'id': 'user_003', 'name': 'Paul Martin (Commissaire aux comptes)'},
      ],
    ];

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(8)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'POINTER L\'ORATEUR EN COURS',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                  color: AppTheme.primaryNavy,
                ),
              ),
              const SizedBox(height: 12),
              ...speakers.map((s) {
                final isUnknown = s['id'] == MarkerSpeakerConstants.unknownSpeakerId;
                return ListTile(
                  key: Key('item_speaker_${s['id']}'),
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    isUnknown ? Icons.help_outline : Icons.person_outline,
                    size: 20,
                    color: isUnknown ? AppTheme.statusAmber : AppTheme.primaryNavy,
                  ),
                  title: Text(
                    s['name']!,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: isUnknown ? FontWeight.w700 : FontWeight.w600,
                      color: isUnknown ? AppTheme.statusAmber : AppTheme.textPrimary,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    setState(() {
                      _activeSpeaker = s['name']!;
                      _activeSpeakerId = s['id'];
                    });
                    _addMarker(
                      type: MarkerType.speaker,
                      label: 'Orateur : ${s['name']}',
                      speakerId: s['id'],
                      speakerName: s['name'],
                    );
                  },
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  void _showDecisionDialog() {
    final controller = TextEditingController(text: 'Adoption de la décision candidate');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        title: const Text('MARQUER UNE DÉCISION CANDIDATE', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
        content: TextField(
          key: const Key('input_marker_decision'),
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'Libellé de la décision',
            hintText: 'Ex : Approbation du budget prévisionnel',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            key: const Key('btn_confirm_decision'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryNavy,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
            ),
            onPressed: () {
              final text = controller.text.trim();
              Navigator.pop(ctx);
              if (text.isNotEmpty) {
                _addMarker(
                  type: MarkerType.decision,
                  label: 'Décision candidate : $text',
                );
              }
            },
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );
  }

  void _showActionDialog() {
    final titleController = TextEditingController();
    String selectedAssignee = widget.participants.isNotEmpty
        ? widget.participants.first
        : 'Mariam Ouedraogo (Secrétaire)';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          title: const Text('MARQUER UNE ACTION CANDIDATE', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                key: const Key('input_marker_action_title'),
                controller: titleController,
                decoration: const InputDecoration(
                  labelText: 'Libellé de l\'action',
                  hintText: 'Ex : Transmettre le relevé de décisions',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                key: const Key('select_marker_action_assignee'),
                initialValue: selectedAssignee,
                decoration: const InputDecoration(
                  labelText: 'Porteur de l\'action',
                  border: OutlineInputBorder(),
                ),
                items: (widget.participants.isNotEmpty
                        ? widget.participants
                        : [
                            'Mariam Ouedraogo (Secrétaire)',
                            'Jean Dupont (Président)',
                            'Paul Martin (Commissaire aux comptes)',
                          ])
                    .map((p) => DropdownMenuItem(value: p, child: Text(p, style: const TextStyle(fontSize: 12))))
                    .toList(),
                onChanged: (val) {
                  if (val != null) setDlgState(() => selectedAssignee = val);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Annuler'),
            ),
            ElevatedButton(
              key: const Key('btn_confirm_action'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryNavy,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
              ),
              onPressed: () {
                final text = titleController.text.trim();
                Navigator.pop(ctx);
                if (text.isNotEmpty) {
                  _addMarker(
                    type: MarkerType.action,
                    label: 'Action candidate : $text (Assigné : $selectedAssignee)',
                    actionTitle: text,
                    actionAssignee: selectedAssignee,
                  );
                }
              },
              child: const Text('Enregistrer'),
            ),
          ],
        ),
      ),
    );
  }

  void _showNoteDialog() {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        title: const Text('SAISIR UNE NOTE HORODATÉE', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
        content: TextField(
          key: const Key('input_marker_note'),
          controller: controller,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Note en séance',
            hintText: 'Remarque, contestation ou intervention clé...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            key: const Key('btn_confirm_note'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryNavy,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
            ),
            onPressed: () {
              final text = controller.text.trim();
              Navigator.pop(ctx);
              if (text.isNotEmpty) {
                _addMarker(
                  type: MarkerType.note,
                  label: 'Note : $text',
                  noteText: text,
                );
              }
            },
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('assisted_marker_drawer'),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.bgLight,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
        border: Border.all(color: AppTheme.borderNeutral),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // En-tête Console Assisted
          Row(
            children: [
              const Icon(Icons.tune_outlined, color: AppTheme.primaryNavy, size: 18),
              const SizedBox(width: 8),
              const Text(
                'CONSOLE ASSISTED (SCR-M03)',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                  color: AppTheme.primaryNavy,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: _isFeatureEnabled
                      ? AppTheme.statusGreen.withValues(alpha: 0.12)
                      : AppTheme.statusRed.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  _isFeatureEnabled ? 'FEATURE ACTIVE' : 'FEATURE DÉSACTIVÉE',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: _isFeatureEnabled ? AppTheme.statusGreen : AppTheme.statusRed,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Marquage rapide en direct • Indications candidates sans préemption de l\'arbitrage humain',
            style: TextStyle(fontSize: 11, color: AppTheme.textMuted),
          ),
          const SizedBox(height: 12),

          // Puces d'état en cours (Barre segmentée)
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppTheme.surfaceSubtle,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: AppTheme.borderNeutral),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      const Icon(Icons.list_alt_rounded, size: 14, color: AppTheme.textSecondary),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          _activeAgendaPoint,
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(height: 14, width: 1, color: AppTheme.borderNeutral),
                const SizedBox(width: 8),
                Expanded(
                  child: Row(
                    children: [
                      Icon(
                        _activeSpeakerId == MarkerSpeakerConstants.unknownSpeakerId
                            ? Icons.help_outline
                            : Icons.record_voice_over_outlined,
                        size: 14,
                        color: _activeSpeakerId == MarkerSpeakerConstants.unknownSpeakerId
                            ? AppTheme.statusAmber
                            : AppTheme.primaryNavy,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          _activeSpeaker,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: _activeSpeakerId == MarkerSpeakerConstants.unknownSpeakerId
                                ? AppTheme.statusAmber
                                : AppTheme.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Les 5 pilules d'action rapide (Rectangulaires, sobres)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildActionPill(
                  key: const Key('btn_action_agenda'),
                  label: 'Ordre du Jour',
                  icon: Icons.format_list_bulleted,
                  onTap: _isFeatureEnabled ? _showAgendaSelector : null,
                ),
                const SizedBox(width: 8),
                _buildActionPill(
                  key: const Key('btn_action_speaker'),
                  label: 'Orateur',
                  icon: Icons.person_pin_outlined,
                  onTap: _isFeatureEnabled ? _showSpeakerSelector : null,
                ),
                const SizedBox(width: 8),
                _buildActionPill(
                  key: const Key('btn_action_decision'),
                  label: 'Décision',
                  icon: Icons.gavel_outlined,
                  onTap: _isFeatureEnabled
                      ? () => _addMarker(
                            type: MarkerType.decision,
                            label: 'Décision candidate (Arbitrage séance)',
                          )
                      : null,
                  onLongPress: _isFeatureEnabled ? _showDecisionDialog : null,
                ),
                const SizedBox(width: 8),
                _buildActionPill(
                  key: const Key('btn_action_action'),
                  label: 'Action',
                  icon: Icons.assignment_turned_in_outlined,
                  onTap: _isFeatureEnabled ? _showActionDialog : null,
                ),
                const SizedBox(width: 8),
                _buildActionPill(
                  key: const Key('btn_action_note'),
                  label: 'Note',
                  icon: Icons.edit_note_outlined,
                  onTap: _isFeatureEnabled ? _showNoteDialog : null,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Liste des marqueurs posés en séance
          Row(
            children: [
              Text(
                'MARQUEURS HORODATÉS (${_markers.length})',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                  color: AppTheme.textSecondary,
                ),
              ),
              const Spacer(),
              if (_markers.isNotEmpty)
                TextButton.icon(
                  key: const Key('btn_sync_markers'),
                  onPressed: _isSyncing ? null : _onSyncMarkers,
                  icon: _isSyncing
                      ? const SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.sync, size: 14),
                  label: const Text('Synchroniser', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    visualDensity: VisualDensity.compact,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),

          _isLoading
              ? const Center(child: Padding(padding: EdgeInsets.all(8), child: CircularProgressIndicator()))
              : _markers.isEmpty
                  ? Container(
                      key: const Key('box_empty_markers'),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceSubtle,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: AppTheme.borderNeutral),
                      ),
                      child: const Text(
                        'Aucun marqueur posé. Utilisez les boutons ci-dessus pour poser des jalons candidats sans prérequis.',
                        style: TextStyle(fontSize: 11, color: AppTheme.textMuted),
                        textAlign: TextAlign.center,
                      ),
                    )
                  : Container(
                      key: const Key('list_assisted_markers'),
                      constraints: const BoxConstraints(maxHeight: 180),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: _markers.length,
                        separatorBuilder: (context, _) => const Divider(height: 8),
                        itemBuilder: (context, index) {
                          final m = _markers[index];
                          final isSynced = m.syncStatus == 'SYNCED';
                          return Row(
                            key: Key('item_marker_$index'),
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppTheme.surfaceSubtle,
                                  borderRadius: BorderRadius.circular(3),
                                  border: Border.all(color: AppTheme.borderNeutral),
                                ),
                                child: Text(
                                  _formatTimestamp(m.timestampMs),
                                  style: const TextStyle(fontSize: 10, fontFamily: 'monospace', fontWeight: FontWeight.w700),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                                decoration: BoxDecoration(
                                  color: AppTheme.primaryNavy.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(2),
                                ),
                                child: const Text(
                                  'CANDIDAT',
                                  style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: AppTheme.primaryNavy),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Icon(_getIconForMarker(m.type), size: 14, color: AppTheme.textSecondary),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  m.label ?? m.type.toContractString(),
                                  style: const TextStyle(fontSize: 11, color: AppTheme.textPrimary),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(
                                isSynced ? Icons.cloud_done_outlined : Icons.cloud_queue_outlined,
                                size: 14,
                                color: isSynced ? AppTheme.statusGreen : AppTheme.textMuted,
                              ),
                            ],
                          );
                        },
                      ),
                    ),
        ],
      ),
    );
  }

  Widget _buildActionPill({
    required Key key,
    required String label,
    required IconData icon,
    VoidCallback? onTap,
    VoidCallback? onLongPress,
  }) {
    final isEnabled = onTap != null;
    return OutlinedButton.icon(
      key: key,
      onPressed: onTap,
      onLongPress: onLongPress,
      icon: Icon(icon, size: 14, color: isEnabled ? AppTheme.primaryNavy : AppTheme.textMuted),
      label: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: isEnabled ? AppTheme.primaryNavy : AppTheme.textMuted,
        ),
      ),
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        side: BorderSide(color: isEnabled ? AppTheme.borderNeutral : AppTheme.surfaceSubtle),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        backgroundColor: isEnabled ? AppTheme.bgLight : AppTheme.surfaceSubtle,
      ),
    );
  }

  IconData _getIconForMarker(MarkerType type) {
    switch (type) {
      case MarkerType.speaker:
        return Icons.record_voice_over_outlined;
      case MarkerType.agenda:
        return Icons.format_list_bulleted;
      case MarkerType.decision:
        return Icons.gavel_outlined;
      case MarkerType.action:
        return Icons.assignment_turned_in_outlined;
      case MarkerType.note:
        return Icons.edit_note_outlined;
    }
  }
}
