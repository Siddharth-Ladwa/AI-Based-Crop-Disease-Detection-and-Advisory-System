import 'package:flutter/material.dart';
import '../localization/app_localizations.dart';
import '../models/advisory_model.dart';
import '../widgets/audio_player_widget.dart';
import '../widgets/status_badge.dart';

class FarmerAdvisoryScreen extends StatelessWidget {
  final AdvisoryModel advisory;
  final String language;

  const FarmerAdvisoryScreen({
    super.key,
    required this.advisory,
    required this.language,
  });

  @override
  Widget build(BuildContext context) {
    final isKn = language.toLowerCase() == 'kn';
    final loc = AppLocalizations(Locale(language));

    return DefaultTabController(
      length: 4,
      child: Scaffold(
        backgroundColor: const Color(0xFFF7FAF7),
        appBar: AppBar(
          backgroundColor: const Color(0xFF2E7D32),
          elevation: 0,
          title: Text(
            loc.translate('advisory_title'),
            style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
          ),
          bottom: TabBar(
            isScrollable: true,
            indicatorColor: Colors.amberAccent,
            indicatorWeight: 3.5,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            tabs: [
              Tab(text: loc.translate('tab_overview')),
              Tab(text: loc.translate('tab_symptoms')),
              Tab(text: loc.translate('tab_causes')),
              Tab(text: loc.translate('tab_treatment')),
            ],
          ),
        ),
        body: Column(
          children: [
            // Top Audio & Status bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              color: Colors.white,
              child: Row(
                children: [
                  StatusBadge(
                    isHealthy: advisory.isHealthy,
                    text: advisory.isHealthy
                        ? loc.translate('status_healthy')
                        : loc.translate('status_diseased'),
                  ),
                  const Spacer(),
                  AudioPlayerWidget(
                    speechText: advisory.toSpeechText(language),
                    language: language,
                    label: loc.translate('listen_advisory'),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, thickness: 1, color: Color(0xFFE0E0E0)),

            Expanded(
              child: TabBarView(
                children: [
                  // Tab 1: Overview & Precautions
                  _buildTabContent([
                    _buildSectionCard(
                      icon: Icons.info_outline_rounded,
                      title: loc.translate('overview_heading'),
                      content: advisory.overview,
                      accentColor: const Color(0xFF1E88E5),
                      isKn: isKn,
                      speechText: advisory.toSectionSpeechText('overview', language),
                      loc: loc,
                    ),
                    _buildSectionCard(
                      icon: Icons.shield_outlined,
                      title: loc.translate('precautions_heading'),
                      content: advisory.precautions,
                      accentColor: const Color(0xFF00897B),
                      isKn: isKn,
                      speechText: advisory.toSectionSpeechText('precautions', language),
                      loc: loc,
                    ),
                  ]),

                  // Tab 2: Visible Symptoms
                  _buildTabContent([
                    _buildSectionCard(
                      icon: Icons.visibility_outlined,
                      title: loc.translate('symptoms_heading'),
                      content: advisory.symptoms,
                      accentColor: const Color(0xFFE53935),
                      isKn: isKn,
                      speechText: advisory.toSectionSpeechText('symptoms', language),
                      loc: loc,
                    ),
                  ]),

                  // Tab 3: Causes & Spread
                  _buildTabContent([
                    _buildSectionCard(
                      icon: Icons.biotech_outlined,
                      title: loc.translate('causes_heading'),
                      content: advisory.causes,
                      accentColor: const Color(0xFFFB8C00),
                      isKn: isKn,
                      speechText: advisory.toSectionSpeechText('causes', language),
                      loc: loc,
                    ),
                    _buildSectionCard(
                      icon: Icons.air_rounded,
                      title: loc.translate('spread_heading'),
                      content: advisory.spread,
                      accentColor: const Color(0xFF8E24AA),
                      isKn: isKn,
                      speechText: advisory.toSectionSpeechText('spread', language),
                      loc: loc,
                    ),
                  ]),

                  // Tab 4: Treatment & Prevention
                  _buildTabContent([
                    _buildSectionCard(
                      icon: Icons.medical_services_outlined,
                      title: loc.translate('treatment_heading'),
                      content: advisory.treatment,
                      accentColor: const Color(0xFF2E7D32),
                      isKn: isKn,
                      speechText: advisory.toSectionSpeechText('treatment', language),
                      loc: loc,
                    ),
                    _buildSectionCard(
                      icon: Icons.spa_outlined,
                      title: loc.translate('prevention_heading'),
                      content: advisory.prevention,
                      accentColor: const Color(0xFF43A047),
                      isKn: isKn,
                      speechText: advisory.toSectionSpeechText('prevention', language),
                      loc: loc,
                    ),
                  ]),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabContent(List<Widget> children) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(18.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }

  Widget _buildSectionCard({
    required IconData icon,
    required String title,
    required String content,
    required Color accentColor,
    required bool isKn,
    required String speechText,
    required AppLocalizations loc,
  }) {
    final lines = content.split('\n').where((l) => l.trim().isNotEmpty).toList();

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE0E0E0)),
        boxShadow: const [
          BoxShadow(color: Color(0x0A000000), blurRadius: 8, offset: Offset(0, 3)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: accentColor, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: accentColor,
                  ),
                ),
              ),
              // Mini audio button for this section
              AudioPlayerWidget(
                speechText: speechText,
                language: language,
                label: isKn ? "ಆಲಿಸಿ" : "Listen",
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (lines.isEmpty)
            Text(
              isKn ? "ಯಾವುದೇ ಮಾಹಿತಿ ದಾಖಲಾಗಿಲ್ಲ." : "No specific advisory notes recorded.",
              style: const TextStyle(fontSize: 14, color: Colors.grey),
            )
          else if (lines.length == 1)
            Text(
              lines.first,
              style: const TextStyle(
                fontSize: 14,
                height: 1.5,
                color: Color(0xFF37474F),
              ),
            )
          else
            ...lines.map((line) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      margin: const EdgeInsets.only(top: 6, right: 10),
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: accentColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        line,
                        style: const TextStyle(
                          fontSize: 14,
                          height: 1.45,
                          color: Color(0xFF37474F),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}
