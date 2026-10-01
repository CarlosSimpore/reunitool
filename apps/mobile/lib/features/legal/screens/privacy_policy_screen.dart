import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Politique de Confidentialité'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Engagement de Confidentialité & Protection des Données',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Dernière mise à jour : Référence Architecture 2026-09-28',
              style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
            ),
            const Divider(height: 32),

            _buildSection(
              title: '1. Confidentialité des Débats Statutaires',
              content:
                  'Reunitool est conçu exclusivement pour la gouvernance d\'entreprise et les délibérations officielles (Conseils d\'Administration, Assemblées Générales, Comités de Direction). Toutes les prises de son, transcriptions et résolutions sont strictement confidentielles et demeurent la propriété exclusive de votre organisation.',
            ),
            _buildSection(
              title: '2. Chiffrement de Bout en Bout & Stockage Local',
              content:
                  'Les enregistrements capturés sur ce terminal sont stockés de manière chiffrée sur la mémoire locale. Aucun flux audio brut ne transite par des serveurs tiers non autorisés. Les téléversements s\'effectuent par canaux sécurisés TLS 1.3 vers un stockage dédié et partitionné par tenant.',
            ),
            _buildSection(
              title: '3. Politique Zéro Entraînement (Zero Data Retention)',
              content:
                  'Les données audio et textuelles de vos réunions ne sont jamais utilisées pour entraîner des modèles d\'intelligence artificielle publics ou privés. Les fournisseurs de traitement spécialisé sont assujettis à des accords stricts de non-conservation et de non-apprentissage.',
            ),
            _buildSection(
              title: '4. Cloisonnement Multi-Tenant & Rôle-Based Access',
              content:
                  'L\'accès aux procès-verbaux, pièces justificatives et pistes d\'audit est strictement cloisonné par organisation (RLS au niveau base de données) et subordonné aux habilitations attribuées à chaque membre.',
            ),
            _buildSection(
              title: '5. Rétention et Droit à l\'Oubli',
              content:
                  'Conformément aux exigences légales et statutaires, les données de séance sont conservées pendant la durée fixée par la politique de votre organisation. L\'administrateur de l\'organisation peut exiger la purge irréversible des enregistrements audio une fois le procès-verbal officiel validé.',
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.surfaceSubtle,
                border: Border.all(color: AppTheme.borderNeutral),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Row(
                children: [
                  Icon(Icons.verified_user_outlined, size: 20, color: AppTheme.primaryNavy),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Conforme aux dispositions de sécurité et de confidentialité de l\'Acte uniforme OHADA et aux standards de protection des données.',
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
