import 'package:flutter/material.dart';
import '../models/history_item.dart';
import '../services/api_service.dart';
import '../services/database_helper.dart';
import '../services/locale_manager.dart';
import '../widgets/responsive_container.dart';

class AgritechToolsScreen extends StatefulWidget {
  final int initialTab;
  final bool? initialHealthy;
  final String? initialSeverityLevel;

  const AgritechToolsScreen({
    super.key,
    this.initialTab = 0,
    this.initialHealthy,
    this.initialSeverityLevel,
  });

  @override
  State<AgritechToolsScreen> createState() => _AgritechToolsScreenState();
}

class _AgritechToolsScreenState extends State<AgritechToolsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Weather state
  String _selectedDistrict = 'bengaluru';
  Map<String, dynamic>? _weatherData;
  bool _loadingWeather = false;

  // Dosage calculator state
  final TextEditingController _areaController = TextEditingController(text: '1.0');
  final TextEditingController _tankController = TextEditingController(text: '15');
  String _areaUnit = 'acre';
  late bool _isHealthy;
  late String _severityLevel;
  Map<String, dynamic>? _dosageResult;
  bool _calculatingDosage = false;

  // Recovery tracker state
  List<HistoryItem> _history = [];
  bool _loadingHistory = true;

  // Encyclopedia state
  List<Map<String, dynamic>> _classes = [];
  String _searchQuery = '';
  bool _loadingClasses = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this, initialIndex: widget.initialTab);
    _isHealthy = widget.initialHealthy ?? false;
    _severityLevel = widget.initialSeverityLevel ?? 'moderate';
    _loadWeather();
    _calculateDosage();
    _loadHistory();
    _loadClasses();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _areaController.dispose();
    _tankController.dispose();
    super.dispose();
  }

  Future<void> _loadWeather() async {
    setState(() => _loadingWeather = true);
    final res = await ApiService.instance.fetchWeatherRisk(
      district: _selectedDistrict,
      isHealthy: _isHealthy,
      language: LocaleManager.instance.languageCode,
    );
    if (mounted) {
      setState(() {
        _weatherData = res;
        _loadingWeather = false;
      });
    }
  }

  Future<void> _calculateDosage() async {
    final area = double.tryParse(_areaController.text.trim()) ?? 1.0;
    final tank = double.tryParse(_tankController.text.trim()) ?? 15.0;
    setState(() => _calculatingDosage = true);
    final res = await ApiService.instance.calculateDosage(
      isHealthy: _isHealthy,
      severityLevel: _severityLevel,
      areaValue: area,
      areaUnit: _areaUnit,
      tankLiters: tank,
      language: LocaleManager.instance.languageCode,
    );
    if (mounted) {
      setState(() {
        _dosageResult = res;
        _calculatingDosage = false;
      });
    }
  }

  Future<void> _loadHistory() async {
    final items = await DatabaseHelper.instance.getAllHistory();
    if (mounted) {
      setState(() {
        _history = items;
        _loadingHistory = false;
      });
    }
  }

  Future<void> _loadClasses() async {
    final list = await ApiService.instance.fetchClasses(LocaleManager.instance.languageCode);
    if (mounted) {
      setState(() {
        _classes = list;
        _loadingClasses = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isKn = LocaleManager.instance.isKannada;

    return Scaffold(
      backgroundColor: const Color(0xFFF7FAF7),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2E7D32),
        title: Text(
          isKn ? "ಸ್ಮಾರ್ಟ್ ಕೃಷಿ ಸಾಧನಗಳು" : "Smart Agritech Tools",
          style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          indicatorColor: Colors.amberAccent,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: [
            Tab(icon: const Icon(Icons.cloud_outlined, size: 18), text: isKn ? "ಹವಾಮಾನ ಅಪಾಯ" : "Weather Risk"),
            Tab(icon: const Icon(Icons.calculate_outlined, size: 18), text: isKn ? "ಔಷಧಿ ಪ್ರಮಾಣ" : "Spray Dosage"),
            Tab(icon: const Icon(Icons.trending_up_rounded, size: 18), text: isKn ? "ಚೇತರಿಕೆ ಟ್ರ್ಯಾಕರ್" : "Recovery Tracker"),
            Tab(icon: const Icon(Icons.menu_book_rounded, size: 18), text: isKn ? "ಬೆಳೆ ರೋಗ ಕೋಶ" : "Crop Guide (38)"),
          ],
        ),
      ),
      body: ResponsiveContainer(
        child: TabBarView(
          controller: _tabController,
          children: [
            _buildWeatherTab(isKn),
            _buildDosageTab(isKn),
            _buildRecoveryTab(isKn),
            _buildEncyclopediaTab(isKn),
          ],
        ),
      ),
    );
  }

  Widget _buildWeatherTab(bool isKn) {
    final districts = (_weatherData?['available_districts'] as List<dynamic>?) ??
        [
          {'key': 'bengaluru', 'name': isKn ? 'ಬೆಂಗಳೂರು' : 'Bengaluru'},
          {'key': 'mysuru', 'name': isKn ? 'ಮೈಸೂರು' : 'Mysuru'},
          {'key': 'mandya', 'name': isKn ? 'ಮಂಡ್ಯ' : 'Mandya'},
          {'key': 'hassan', 'name': isKn ? 'ಹಾಸನ' : 'Hassan'},
          {'key': 'shivamogga', 'name': isKn ? 'ಶಿವಮೊಗ್ಗ' : 'Shivamogga'},
          {'key': 'hubballi', 'name': isKn ? 'ಹುಬ್ಬಳ್ಳಿ-ಧಾರವಾಡ' : 'Hubballi-Dharwad'},
          {'key': 'belagavi', 'name': isKn ? 'ಬೆಳಗಾವಿ' : 'Belagavi'},
          {'key': 'kalaburagi', 'name': isKn ? 'ಕಲಬುರಗಿ' : 'Kalaburagi'},
        ];

    final riskLevel = _weatherData?['risk_level'] ?? 'moderate';
    final Color riskColor = riskLevel == 'high'
        ? const Color(0xFFC62828)
        : (riskLevel == 'low' ? const Color(0xFF2E7D32) : const Color(0xFFEF6C00));

    return SingleChildScrollView(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isKn ? "ಜಿಲ್ಲೆಯನ್ನು ಆಯ್ಕೆಮಾಡಿ" : "Select District / Region",
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF1B5E20)),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: _selectedDistrict,
                  decoration: InputDecoration(
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  ),
                  items: districts
                      .map((d) => DropdownMenuItem<String>(
                            value: d['key'].toString(),
                            child: Text(d['name'].toString()),
                          ))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) {
                      _selectedDistrict = val;
                      _loadWeather();
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (_loadingWeather)
            const Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator()))
          else if (_weatherData == null)
            _card(
              child: Text(
                isKn ? "ಬ್ಯಾಕೆಂಡ್ ಸರ್ವರ್ ಸಂಪರ್ಕದಲ್ಲಿಲ್ಲ." : "Backend server unreachable for weather analysis.",
                style: const TextStyle(color: Colors.red),
              ),
            )
          else ...[
            _card(
              borderColor: riskColor.withOpacity(0.4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.shield_outlined, color: riskColor, size: 28),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _weatherData!['risk_label'] ?? '',
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: riskColor),
                        ),
                      ),
                      Chip(
                        label: Text("${_weatherData!['risk_score']}/100"),
                        backgroundColor: riskColor.withOpacity(0.12),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 12,
                    runSpacing: 10,
                    children: [
                      _metricChip(Icons.thermostat, isKn ? "ತಾಪಮಾನ" : "Temp", "${_weatherData!['temperature_c']} °C"),
                      _metricChip(Icons.water_drop_outlined, isKn ? "ತೇವಾಂಶ" : "Humidity", "${_weatherData!['humidity_pct']}%"),
                      _metricChip(Icons.air, isKn ? "ಗಾಳಿ" : "Wind", "${_weatherData!['wind_kmh']} km/h"),
                      _metricChip(Icons.umbrella_outlined, isKn ? "ಮಳೆ ಸಾಧ್ಯತೆ" : "Rain (24h)", "${_weatherData!['rain_prob_24h']}%"),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8F5E9),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.schedule_rounded, color: Color(0xFF2E7D32)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _weatherData!['spray_window_advice'] ?? '',
                            style: const TextStyle(fontSize: 13.5, height: 1.45, color: Color(0xFF1B5E20)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDosageTab(bool isKn) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isKn ? "ಜಮೀನು ಮತ್ತು ಸಿಂಪಡಣೆ ವಿವರ" : "Farm Area & Sprayer Inputs",
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF1B5E20)),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: _areaController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(
                          labelText: isKn ? "ವಿಸ್ತೀರ್ಣ" : "Farm Area",
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: DropdownButtonFormField<String>(
                        value: _areaUnit,
                        decoration: InputDecoration(
                          labelText: isKn ? "ಘಟಕ" : "Unit",
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        items: [
                          DropdownMenuItem(value: 'acre', child: Text(isKn ? 'ಎಕರೆ (Acre)' : 'Acre')),
                          DropdownMenuItem(value: 'gunta', child: Text(isKn ? 'ಗುಂಟೆ (Gunta)' : 'Gunta (1/40 Ac)')),
                          DropdownMenuItem(value: 'hectare', child: Text(isKn ? 'ಹೆಕ್ಟೇರ್ (Hectare)' : 'Hectare')),
                        ],
                        onChanged: (v) => setState(() => _areaUnit = v ?? 'acre'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _tankController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(
                          labelText: isKn ? "ಟ್ಯಾಂಕ್ ಗಾತ್ರ (ಲೀಟರ್)" : "Tank Capacity (Liters)",
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _isHealthy ? 'healthy' : _severityLevel,
                        decoration: InputDecoration(
                          labelText: isKn ? "ರೋಗದ ಹಂತ" : "Crop Stage",
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        items: [
                          DropdownMenuItem(value: 'healthy', child: Text(isKn ? 'ಆರೋಗ್ಯಕರ (ತಡೆಗಟ್ಟುವಿಕೆ)' : 'Healthy (Preventive)')),
                          DropdownMenuItem(value: 'mild', child: Text(isKn ? 'ಪ್ರಾಥಮಿಕ (<10%)' : 'Mild (<10%)')),
                          DropdownMenuItem(value: 'moderate', child: Text(isKn ? 'ಮಧ್ಯಮ (10-30%)' : 'Moderate (10-30%)')),
                          DropdownMenuItem(value: 'severe', child: Text(isKn ? 'ತೀವ್ರ (>30%)' : 'Severe (>30%)')),
                        ],
                        onChanged: (v) {
                          setState(() {
                            if (v == 'healthy') {
                              _isHealthy = true;
                              _severityLevel = 'healthy';
                            } else {
                              _isHealthy = false;
                              _severityLevel = v ?? 'moderate';
                            }
                          });
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _calculatingDosage ? null : _calculateDosage,
                    icon: const Icon(Icons.calculate_rounded, color: Colors.white),
                    label: Text(
                      isKn ? "ಪ್ರಮಾಣ ಲೆಕ್ಕ ಹಾಕಿ" : "Calculate Dosage & Cost",
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2E7D32),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (_dosageResult != null)
            _card(
              borderColor: const Color(0xFFA5D6A7),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _dosageResult!['product_guidance'] ?? '',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF1B5E20)),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 12,
                    runSpacing: 10,
                    children: [
                      _metricChip(Icons.water, isKn ? "ಒಟ್ಟು ನೀರು" : "Total Water", "${_dosageResult!['total_water_liters']} L"),
                      _metricChip(Icons.local_drink_outlined, isKn ? "ಟ್ಯಾಂಕ್‌ಗಳು" : "Tanks Needed", "${_dosageResult!['tanks_needed']}"),
                      _metricChip(Icons.science_outlined, isKn ? "ಪ್ರತಿ ಟ್ಯಾಂಕ್‌ಗೆ" : "Per Tank", "${_dosageResult!['per_tank_dose_ml']} ml"),
                      _metricChip(Icons.currency_rupee, isKn ? "ಅಂದಾಜು ವೆಚ್ಚ" : "Est. Cost", "${_dosageResult!['estimated_cost_inr']}"),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _dosageResult!['safety_note'] ?? '',
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade700, height: 1.4),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildRecoveryTab(bool isKn) {
    if (_loadingHistory) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_history.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            isKn
                ? "ಚೇತರಿಕೆ ಟ್ರ್ಯಾಕ್ ಮಾಡಲು ಕನಿಷ್ಠ 2 ಎಲೆಗಳನ್ನು ಸ್ಕ್ಯಾನ್ ಮಾಡಿ."
                : "Scan leaves over time to track crop recovery and severity trends here.",
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey.shade700, fontSize: 15),
          ),
        ),
      );
    }

    // Group by crop to show progression
    final Map<String, List<HistoryItem>> grouped = {};
    for (final item in _history) {
      grouped.putIfAbsent(item.crop, () => []).add(item);
    }

    return ListView(
      padding: const EdgeInsets.all(18),
      children: grouped.entries.map((entry) {
        final scans = entry.value;
        final latest = scans.first;
        final oldest = scans.last;
        final delta = latest.severityPercentage - oldest.severityPercentage;
        String trendText;
        Color trendColor;
        if (scans.length < 2) {
          trendText = isKn ? "ಮೊದಲ ದಾಖಲೆ" : "Baseline scan";
          trendColor = Colors.blueGrey;
        } else if (delta < -2.0) {
          trendText = isKn
              ? "ಚೇತರಿಕೆ ಕಾಣುತ್ತಿದೆ (${delta.toStringAsFixed(1)}%)"
              : "Improving (${delta.toStringAsFixed(1)}% severity)";
          trendColor = const Color(0xFF2E7D32);
        } else if (delta > 2.0) {
          trendText = isKn
              ? "ಹೆಚ್ಚಾಗುತ್ತಿದೆ (+${delta.toStringAsFixed(1)}%)"
              : "Worsening (+${delta.toStringAsFixed(1)}% severity)";
          trendColor = const Color(0xFFC62828);
        } else {
          trendText = isKn ? "ಸ್ಥಿರವಾಗಿದೆ" : "Stable";
          trendColor = const Color(0xFFEF6C00);
        }

        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        entry.key,
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Color(0xFF1B5E20)),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: trendColor.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(trendText, style: TextStyle(color: trendColor, fontWeight: FontWeight.bold, fontSize: 12)),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ...scans.take(4).map((s) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Icon(
                            s.isHealthy ? Icons.check_circle_outline : Icons.warning_amber_rounded,
                            size: 16,
                            color: s.isHealthy ? const Color(0xFF2E7D32) : const Color(0xFFEF6C00),
                          ),
                          const SizedBox(width: 8),
                          Expanded(child: Text("${s.disease} (${s.dateTime})", style: const TextStyle(fontSize: 13))),
                          Text(
                            "${s.severityPercentage.toStringAsFixed(1)}%",
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                        ],
                      ),
                    )),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildEncyclopediaTab(bool isKn) {
    final filtered = _classes.where((c) {
      final q = _searchQuery.trim().toLowerCase();
      if (q.isEmpty) return true;
      return c['crop'].toString().toLowerCase().contains(q) ||
          c['disease'].toString().toLowerCase().contains(q);
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
          child: TextField(
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: isKn ? "ಬೆಳೆ ಅಥವಾ ರೋಗವನ್ನು ಹುಡುಕಿ..." : "Search crop or disease...",
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
            onChanged: (v) => setState(() => _searchQuery = v),
          ),
        ),
        Expanded(
          child: _loadingClasses
              ? const Center(child: CircularProgressIndicator())
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                  itemCount: filtered.length,
                  itemBuilder: (_, idx) {
                    final c = filtered[idx];
                    final healthy = c['is_healthy'] == true;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: healthy ? const Color(0xFFE8F5E9) : const Color(0xFFFFF3E0),
                          child: Icon(
                            healthy ? Icons.eco_rounded : Icons.coronavirus_outlined,
                            color: healthy ? const Color(0xFF2E7D32) : const Color(0xFFE65100),
                          ),
                        ),
                        title: Text(c['crop'].toString(), style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text(c['disease'].toString()),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _card({required Widget child, Color borderColor = const Color(0xFFE0E0E0)}) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
        boxShadow: const [BoxShadow(color: Color(0x0A000000), blurRadius: 8, offset: Offset(0, 3))],
      ),
      child: child,
    );
  }

  Widget _metricChip(IconData icon, String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F9F5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFC8E6C9)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: const Color(0xFF2E7D32)),
          const SizedBox(width: 6),
          Text("$label: ", style: TextStyle(fontSize: 12, color: Colors.grey.shade700)),
          Text(value, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: Color(0xFF1B5E20))),
        ],
      ),
    );
  }
}
