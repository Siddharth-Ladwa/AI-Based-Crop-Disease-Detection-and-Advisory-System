import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../localization/app_localizations.dart';
import '../services/api_service.dart';
import '../services/locale_manager.dart';
import 'image_upload_screen.dart';
import 'history_screen.dart';
import 'about_screen.dart';
import 'language_selection_screen.dart';
import 'agritech_tools_screen.dart';
import '../widgets/responsive_container.dart';

class HomeDashboardScreen extends StatefulWidget {
  final Function(Locale)? onLocaleChange;
  final Locale? currentLocale;

  const HomeDashboardScreen({
    super.key,
    this.onLocaleChange,
    this.currentLocale,
  });

  @override
  State<HomeDashboardScreen> createState() => _HomeDashboardScreenState();
}

class _HomeDashboardScreenState extends State<HomeDashboardScreen> {
  bool _isBackendOnline = false;
  bool _isCheckingBackend = true;

  @override
  void initState() {
    super.initState();
    _checkBackendStatus();
  }

  Future<void> _checkBackendStatus() async {
    setState(() => _isCheckingBackend = true);
    final online = await ApiService.instance.checkHealth();
    if (mounted) {
      setState(() {
        _isBackendOnline = online;
        _isCheckingBackend = false;
      });
    }
  }

  void _navigateToUpload([ImageSource? source]) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ImageUploadScreen(
          initialSource: source,
          currentLocale: LocaleManager.instance.currentLocale,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final isKn = LocaleManager.instance.isKannada;

    return Scaffold(
      backgroundColor: const Color(0xFFF7FAF7),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2E7D32),
        elevation: 0,
        title: Row(
          children: [
            const Icon(Icons.eco_rounded, color: Colors.white, size: 28),
            const SizedBox(width: 8),
            Text(
              loc.translate('app_name'),
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 22, color: Colors.white),
            ),
          ],
        ),
        actions: [
          // Instant One-Tap Language Switch Pill
          Container(
            margin: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.18),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withOpacity(0.35)),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () {
                LocaleManager.instance.toggleLocale();
                setState(() {});
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.language_rounded, color: Colors.white, size: 16),
                    const SizedBox(width: 4),
                    Text(
                      isKn ? "ಕನ್ನಡ" : "English",
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                    const SizedBox(width: 4),
                    const Icon(Icons.swap_horiz_rounded, color: Colors.white70, size: 16),
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined, color: Colors.white),
            tooltip: loc.translate('switch_lang'),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => LanguageSelectionScreen(
                    onLocaleChange: widget.onLocaleChange,
                    currentLocale: LocaleManager.instance.currentLocale,
                    isFromSettings: true,
                  ),
                ),
              ).then((_) => setState(() {}));
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Colors.white),
            tooltip: "Check Backend Health",
            onPressed: _checkBackendStatus,
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: ResponsiveContainer(
          child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header Hero Banner
            Container(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              decoration: const BoxDecoration(
                color: Color(0xFF2E7D32),
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(28),
                  bottomRight: Radius.circular(28),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    loc.translate('welcome_farmer'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    loc.translate('app_tagline'),
                    style: TextStyle(
                      color: Colors.green.shade100,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Backend status chip
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _isBackendOnline ? const Color(0xFF00E676) : Colors.orangeAccent,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _isCheckingBackend
                              ? loc.translate('backend_checking')
                              : (_isBackendOnline ? loc.translate('backend_online') : loc.translate('backend_offline')),
                          style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(18.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Advisory Tip Card
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFDE7),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFFFF59D)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.lightbulb_outline_rounded, color: Color(0xFFF57F17), size: 24),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            loc.translate('banner_tip'),
                            style: const TextStyle(
                              color: Color(0xFF5D4037),
                              fontSize: 13,
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Quick Action Buttons
                  Text(
                    loc.translate('quick_actions'),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1B5E20),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Main Scan / Camera Card
                  _buildHeroActionCard(
                    icon: Icons.camera_alt_rounded,
                    title: loc.translate('take_photo'),
                    subtitle: loc.translate('camera_desc'),
                    gradientColors: [const Color(0xFF2E7D32), const Color(0xFF43A047)],
                    onTap: () => _navigateToUpload(ImageSource.camera),
                  ),
                  const SizedBox(height: 14),

                  Row(
                    children: [
                      Expanded(
                        child: _buildSecondaryActionCard(
                          icon: Icons.photo_library_rounded,
                          title: loc.translate('upload_gallery'),
                          color: const Color(0xFF1E88E5),
                          onTap: () => _navigateToUpload(ImageSource.gallery),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: _buildSecondaryActionCard(
                          icon: Icons.history_rounded,
                          title: loc.translate('view_history'),
                          color: const Color(0xFFFB8C00),
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => const HistoryScreen()),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Smart Agritech Tools Hub (Weather Risk, Dosage, Recovery Tracker, Encyclopedia)
                  _buildHeroActionCard(
                    icon: Icons.auto_awesome_rounded,
                    title: isKn ? "ಸ್ಮಾರ್ಟ್ ಕೃಷಿ ಸಾಧನಗಳು (ಹವಾಮಾನ, ಔಷಧಿ, ಚೇತರಿಕೆ)" : "Smart Agritech Tools (Weather, Dosage, Recovery)",
                    subtitle: isKn
                        ? "ಹವಾಮಾನ ರೋಗ ಅಪಾಯ, ಎಕರೆ ಔಷಧಿ ಲೆಕ್ಕಾಚಾರ, ಚೇತರಿಕೆ ಟ್ರ್ಯಾಕರ್ ಮತ್ತು 38 ಬೆಳೆಗಳ ಕೋಶ"
                        : "Live outbreak risk, spray dosage & ₹ cost calculator, recovery tracker & 38-crop guide",
                    gradientColors: [const Color(0xFF00695C), const Color(0xFF00897B)],
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const AgritechToolsScreen()),
                      );
                    },
                  ),
                  const SizedBox(height: 14),

                  // About App Card
                  _buildSecondaryActionCard(
                    icon: Icons.info_outline_rounded,
                    title: loc.translate('about_app'),
                    color: const Color(0xFF546E7A),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const AboutScreen()),
                      );
                    },
                  ),
                  const SizedBox(height: 24),

                  // Supported Crops Section
                  Text(
                    loc.translate('supported_crops'),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF2E7D32),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildCropsGrid(isKn),
                ],
              ),
            ),
          ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeroActionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required List<Color> gradientColors,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: gradientColors),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: gradientColors[0].withOpacity(0.35),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: Colors.white, size: 32),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.85),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSecondaryActionCard({
    required IconData icon,
    required String title,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE0E0E0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: color, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: Color(0xFF263238),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCropsGrid(bool isKn) {
    final crops = [
      {'name_en': 'Tomato', 'name_kn': 'ಟೊಮ್ಯಾಟೊ', 'icon': '🍅'},
      {'name_en': 'Potato', 'name_kn': 'ಆಲೂಗಡ್ಡೆ', 'icon': '🥔'},
      {'name_en': 'Corn', 'name_kn': 'ಮೆಕ್ಕೆಜೋಳ', 'icon': '🌽'},
      {'name_en': 'Apple', 'name_kn': 'ಸೇಬು', 'icon': '🍎'},
      {'name_en': 'Grape', 'name_kn': 'ದ್ರಾಕ್ಷಿ', 'icon': '🍇'},
      {'name_en': 'Pepper', 'name_kn': 'ಕ್ಯಾಪ್ಸಿಕಂ', 'icon': '🫑'},
      {'name_en': 'Orange', 'name_kn': 'ಕಿತ್ತಳೆ', 'icon': '🍊'},
      {'name_en': 'Strawberry', 'name_kn': 'ಸ್ಟ್ರಾಬೆರಿ', 'icon': '🍓'},
      {'name_en': 'Peach', 'name_kn': 'ಪೀಚ್', 'icon': '🍑'},
      {'name_en': 'Cherry', 'name_kn': 'ಚೆರ್ರಿ', 'icon': '🍒'},
      {'name_en': 'Soybean', 'name_kn': 'ಸೋಯಾಬೀನ್', 'icon': '🌱'},
      {'name_en': 'Squash', 'name_kn': 'ಕುಂಬಳ', 'icon': '🎃'},
      {'name_en': 'Blueberry', 'name_kn': 'ಬ್ಲೂಬೆರ್ರಿ', 'icon': '🫐'},
      {'name_en': 'Raspberry', 'name_kn': 'ರಾಸ್ಪ್ಬೆರ್ರಿ', 'icon': '🍇'},
    ];

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: crops.map((crop) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFC8E6C9)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(crop['icon']!, style: const TextStyle(fontSize: 16)),
              const SizedBox(width: 6),
              Text(
                isKn ? crop['name_kn']! : crop['name_en']!,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF2E7D32)),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
