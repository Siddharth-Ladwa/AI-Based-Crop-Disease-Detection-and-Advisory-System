import 'dart:convert';
import 'dart:io' show File;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../localization/app_localizations.dart';
import '../services/database_helper.dart';
import '../models/history_item.dart';
import '../models/advisory_model.dart';
import 'farmer_advisory_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<HistoryItem> _historyList = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() => _isLoading = true);
    final list = await DatabaseHelper.instance.getAllHistory();
    if (mounted) {
      setState(() {
        _historyList = list;
        _isLoading = false;
      });
    }
  }

  Future<void> _deleteItem(int id) async {
    await DatabaseHelper.instance.deleteHistory(id);
    _loadHistory();
  }

  Future<void> _clearAll() async {
    final loc = AppLocalizations.of(context);
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(loc.translate('clear_all')),
        content: Text(loc.translate('confirm_clear')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(loc.translate('cancel')),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(loc.translate('confirm')),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await DatabaseHelper.instance.clearAllHistory();
      _loadHistory();
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: const Color(0xFFF7FAF7),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2E7D32),
        elevation: 0,
        title: Text(
          loc.translate('history_title'),
          style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        actions: [
          if (_historyList.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep_rounded, color: Colors.white),
              tooltip: loc.translate('clear_all'),
              onPressed: _clearAll,
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF2E7D32)))
          : _historyList.isEmpty
              ? _buildEmptyState(loc)
              : _buildList(loc),
    );
  }

  Widget _buildEmptyState(AppLocalizations loc) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.history_toggle_off_rounded, size: 80, color: Colors.grey.shade400),
          const SizedBox(height: 16),
          Text(
            loc.translate('no_history'),
            style: TextStyle(fontSize: 16, color: Colors.grey.shade600, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Widget _buildList(AppLocalizations loc) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _historyList.length,
      itemBuilder: (context, index) {
        final item = _historyList[index];
        final fileExists = !kIsWeb && File(item.imagePath).existsSync();

        return Dismissible(
          key: Key(item.id.toString()),
          direction: DismissDirection.endToStart,
          background: Container(
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 20),
            decoration: BoxDecoration(
              color: Colors.red.shade400,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.delete_rounded, color: Colors.white),
          ),
          onDismissed: (_) {
            if (item.id != null) _deleteItem(item.id!);
          },
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE0E0E0)),
              boxShadow: const [
                BoxShadow(color: Color(0x08000000), blurRadius: 6, offset: Offset(0, 2)),
              ],
            ),
            child: ListTile(
              contentPadding: const EdgeInsets.all(12),
              leading: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: fileExists
                    ? Image.file(File(item.imagePath), width: 60, height: 60, fit: BoxFit.cover)
                    : Container(
                        width: 60,
                        height: 60,
                        color: Colors.green.shade50,
                        child: const Icon(Icons.eco_rounded, color: Color(0xFF2E7D32)),
                      ),
              ),
              title: Text(
                "${item.crop} - ${item.disease}",
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: item.isHealthy ? const Color(0xFFE8F5E9) : const Color(0xFFFFEBEE),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          item.isHealthy ? loc.translate('status_healthy') : loc.translate('status_diseased'),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: item.isHealthy ? const Color(0xFF2E7D32) : const Color(0xFFC62828),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        "${item.confidence}%",
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF2E7D32)),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        "[${item.language.toUpperCase()}]",
                        style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.dateTime,
                    style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                  ),
                ],
              ),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline_rounded, color: Colors.grey),
                onPressed: () {
                  if (item.id != null) _deleteItem(item.id!);
                },
              ),
              onTap: () {
                if (item.advisoryJson.isNotEmpty) {
                  try {
                    final dynamic decoded = jsonDecode(item.advisoryJson);
                    final adv = AdvisoryModel.fromJson(Map<String, dynamic>.from(decoded));
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => FarmerAdvisoryScreen(
                          advisory: adv,
                          language: item.language,
                        ),
                      ),
                    );
                  } catch (_) {
                    final isKn = item.language.toLowerCase() == 'kn';
                    final adv = AdvisoryModel(
                      crop: item.crop,
                      disease: item.disease,
                      isHealthy: item.isHealthy,
                      overview: isKn ? "${item.crop} ಬೆಳೆಯ ಹಿಂದಿನ ತಪಾಸಣಾ ದಾಖಲೆ." : "Previous diagnosis record for ${item.crop}.",
                      symptoms: isKn ? "ದಾಖಲೆ ಸಂಖ್ಯೆ #${item.id} ರಲ್ಲಿ ಉಳಿಸಲಾಗಿದೆ." : "Saved in record #${item.id}.",
                      causes: isKn ? "ಕೃತಕ ಬುದ್ಧಿಮತ್ತೆ ಮಾದರಿಯ ಮೂಲಕ ಗುರುತಿಸಲಾಗಿದೆ." : "Identified via MobileNetV2 inference.",
                      spread: isKn ? "ಕೃಷಿ ಸಲಹೆಗಳನ್ನು ಪರಿಶೀಲಿಸಿ." : "Consult advisory guidance.",
                      prevention: isKn ? "ಮುನ್ನೆಚ್ಚರಿಕೆ ಕೃಷಿ ಪದ್ಧತಿಗಳನ್ನು ಅನುಸರಿಸಿ." : "Practice preventative crop management.",
                      treatment: isKn ? "ಶಿಫಾರಸು ಮಾಡಿದ ಕೃಷಿ ಚಿಕಿತ್ಸೆಯನ್ನು ಅನುಸರಿಸಿ." : "Follow recommended agricultural treatment.",
                      precautions: isKn ? "ತೋಟವನ್ನು ಸದಾ ಸ್ವಚ್ಛವಾಗಿಡಿ." : "Maintain field sanitation.",
                    );
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => FarmerAdvisoryScreen(
                          advisory: adv,
                          language: item.language,
                        ),
                      ),
                    );
                  }
                }
              },
            ),
          ),
        );
      },
    );
  }
}
