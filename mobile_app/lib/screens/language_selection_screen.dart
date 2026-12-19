import 'package:flutter/material.dart';
import '../localization/app_localizations.dart';
import '../services/locale_manager.dart';
import 'home_dashboard_screen.dart';

class LanguageSelectionScreen extends StatefulWidget {
  final Function(Locale)? onLocaleChange;
  final Locale? currentLocale;
  final bool isFromSettings;

  const LanguageSelectionScreen({
    super.key,
    this.onLocaleChange,
    this.currentLocale,
    this.isFromSettings = false,
  });

  @override
  State<LanguageSelectionScreen> createState() => _LanguageSelectionScreenState();
}

class _LanguageSelectionScreenState extends State<LanguageSelectionScreen> {
  late String _selectedCode;

  @override
  void initState() {
    super.initState();
    _selectedCode = (widget.currentLocale?.languageCode ?? LocaleManager.instance.languageCode).toLowerCase().startsWith('kn') ? 'kn' : 'en';
  }

  void _onSelect(String code) {
    setState(() {
      _selectedCode = code;
    });
    final newLoc = code == 'kn' ? const Locale('kn', 'IN') : const Locale('en', 'US');
    LocaleManager.instance.setLocale(newLoc);
    if (widget.onLocaleChange != null) {
      widget.onLocaleChange!(newLoc);
    }
  }

  void _proceed() {
    final chosenLocale = _selectedCode == 'kn' ? const Locale('kn', 'IN') : const Locale('en', 'US');
    LocaleManager.instance.setLocale(chosenLocale);
    if (widget.onLocaleChange != null) {
      widget.onLocaleChange!(chosenLocale);
    }

    if (widget.isFromSettings) {
      Navigator.of(context).pop();
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => const HomeDashboardScreen(),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations(Locale(_selectedCode));

    return Scaffold(
      backgroundColor: const Color(0xFFF7FAF7),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2E7D32),
        elevation: 0,
        title: Text(
          loc.translate('select_language'),
          style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 16.0),
              Container(
                padding: const EdgeInsets.all(16.0),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F5E9),
                  borderRadius: BorderRadius.circular(12.0),
                  border: Border.all(color: const Color(0xFFA5D6A7)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.language_rounded, color: Color(0xFF2E7D32), size: 30),
                    const SizedBox(width: 12.0),
                    Expanded(
                      child: Text(
                        loc.translate('choose_lang_prompt'),
                        style: const TextStyle(
                          color: Color(0xFF1B5E20),
                          fontSize: 14.0,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32.0),

              // Kannada Selection Card
              _buildLanguageCard(
                title: "ಕನ್ನಡ",
                subtitle: "Kannada (ಕನ್ನಡ ಕೃಷಿ ಸಲಹೆಗಳು)",
                nativeGreeting: "ನಮಸ್ಕಾರ ರೈತ ಬಂಧು!",
                code: "kn",
                isSelected: _selectedCode == 'kn',
              ),
              const SizedBox(height: 18.0),

              // English Selection Card
              _buildLanguageCard(
                title: "English",
                subtitle: "English (Scientific Crop Advisory)",
                nativeGreeting: "Welcome Farmer Friend!",
                code: "en",
                isSelected: _selectedCode == 'en',
              ),

              const Spacer(),

              ElevatedButton(
                onPressed: _proceed,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2E7D32),
                  padding: const EdgeInsets.symmetric(vertical: 16.0),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14.0)),
                  elevation: 2,
                ),
                child: Text(
                  loc.translate('continue_btn'),
                  style: const TextStyle(
                    fontSize: 18.0,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 16.0),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLanguageCard({
    required String title,
    required String subtitle,
    required String nativeGreeting,
    required String code,
    required bool isSelected,
  }) {
    return InkWell(
      onTap: () => _onSelect(code),
      borderRadius: BorderRadius.circular(16.0),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(20.0),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFE8F5E9) : Colors.white,
          borderRadius: BorderRadius.circular(16.0),
          border: Border.all(
            color: isSelected ? const Color(0xFF2E7D32) : const Color(0xFFE0E0E0),
            width: isSelected ? 2.2 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: isSelected ? const Color(0x1F2E7D32) : const Color(0x0A000000),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Radio<String>(
              value: code,
              groupValue: _selectedCode,
              activeColor: const Color(0xFF2E7D32),
              onChanged: (val) {
                if (val != null) _onSelect(val);
              },
            ),
            const SizedBox(width: 8.0),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 20.0,
                      fontWeight: FontWeight.bold,
                      color: isSelected ? const Color(0xFF1B5E20) : const Color(0xFF212121),
                    ),
                  ),
                  const SizedBox(height: 4.0),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 13.0,
                      color: Colors.grey.shade700,
                    ),
                  ),
                  const SizedBox(height: 2.0),
                  Text(
                    nativeGreeting,
                    style: const TextStyle(
                      fontSize: 12.0,
                      color: Color(0xFF388E3C),
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              const Icon(
                Icons.check_circle_rounded,
                color: Color(0xFF2E7D32),
                size: 26.0,
              ),
          ],
        ),
      ),
    );
  }
}
