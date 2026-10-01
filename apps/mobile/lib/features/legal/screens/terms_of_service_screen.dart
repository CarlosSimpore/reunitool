import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';

class TermsOfServiceScreen extends StatelessWidget {
  const TermsOfServiceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Conditions Générales d\'Utilisation'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Conditions d\'Utilisation de la Plateforme Reunitool',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Régime de gouvernance et tenue des procès-verbaux statutaires',
              style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
            ),
            const Divider(height: 32),

            _buildSection(
              title: '1. Objet du Service',
              content:
                  'La plateforme Reunitool fournit aux entreprises et institutions un environnement sécurisé d\'enregistrement, de traçabilité, de transcription et de génération de procès-verbaux pour les réunions de leurs organes délibérants.',
            ),
            _buildSection(
              title: '2. Responsabilité du Secrétaire de Séance',
              content:
                  'Le secrétaire de séance ou l\'opérateur habilité est responsable de l\'information des participants quant à la tenue de l\'enregistrement audio. Il vérifie l\'exactitude des présences, du quorum et des résolutions avant toute soumission officielle.',
            ),
            _buildSection(
              title: '3. Valeur Probatoire & Intégrité des Documents',
              content:
                  'Chaque enregistrement et chaque projection documentaire fait l\'objet d\'une empreinte numérique d\'intégrité (hash SHA-256). Une fois un procès-verbal approuvé et signé par les autorités compétentes, le document devient immuable et ne peut être altéré rétroactivement.',
            ),
            _buildSection(
              title: '4. Non-substitution au Jugement Humain',
              content:
                  'Les fonctionnalités d\'assistance automatisée et de transcription ont un caractère strictement indicatif et préparatoire. Aucune décision, résolution ou vote ne peut être réputé adopté sans la validation explicite et souveraine des membres habilités.',
            ),
            _buildSection(
              title: '5. Piste d\'Audit et Traçabilité',
              content:
                  'Toute action relative à la création d\'une séance, au pointage d\'un vote, à la modification d\'un projet de texte ou à l\'approbation officielle est consignée de manière horodatée et inaltérable dans la piste d\'audit de l\'organisation.',
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.surfaceSubtle,
                border: Border.all(color: AppTheme.borderNeutral),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Row(
                children: [
                  Icon(Icons.gavel_outlined, size: 20, color: AppTheme.primaryNavy),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'En utilisant l\'application Reunitool Field, l\'utilisateur s\'engage à respecter les statuts de son organisation et les obligations légales applicables.',
                      style: TextStyle(fontSize: 12, color: AppTheme.textPrimary),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSection({required String title, required String content}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppTheme.primaryNavy,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            content,
            style: const TextStyle(
              fontSize: 13,
              height: 1.5,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
