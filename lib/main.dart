import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const JudicialStatsApp());
}

class JudicialStatsApp extends StatelessWidget {
  const JudicialStatsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'الإحصائية القضائية',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1B4332)),
        useMaterial3: true,
      ),
      home: const Directionality(
        textDirection: TextDirection.rtl,
        child: StatsHomePage(),
      ),
    );
  }
}

class StatsHomePage extends StatefulWidget {
  const StatsHomePage({super.key});

  @override
  State<StatsHomePage> createState() => _StatsHomePageState();
}

class _StatsHomePageState extends State<StatsHomePage> {
  final TextEditingController _incomingCtrl = TextEditingController(text: '0');
  final TextEditingController _outgoingCtrl = TextEditingController(text: '0');
  final TextEditingController _carriedCtrl = TextEditingController(text: '0');

  bool _showStatsPanel = true;
  String _statusMessage = 'جاهز للعمل — لا يوجد WebView';

  int get _incoming => int.tryParse(_incomingCtrl.text.trim()) ?? 0;
  int get _outgoing => int.tryParse(_outgoingCtrl.text.trim()) ?? 0;
  int get _carried => int.tryParse(_carriedCtrl.text.trim()) ?? 0;

  // تحقق توازن بسيط: الوارد = المنصرف + المتداول/المتبقي (قابل للتعديل حسب قاعدتك)
  bool get _isBalanced => _incoming == (_outgoing + _carried);

  Future<File> _backupFile() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/judicial_stats_backup.json');
    final payload = {
      'app': 'judicial_stats',
      'package': 'com.hazem.judicialstats',
      'exported_at': DateTime.now().toIso8601String(),
      'incoming': _incoming,
      'outgoing': _outgoing,
      'carried': _carried,
    };
    return file.writeAsString(const JsonEncoder.withIndent('  ').convert(payload));
  }

  Future<void> _exportBackup() async {
    try {
      final file = await _backupFile();
      await Share.shareXFiles([XFile(file.path)], text: 'نسخة احتياطية - الإحصائية القضائية');
      setState(() => _statusMessage = 'تم إنشاء ومشاركة النسخة الاحتياطية بنجاح.');
    } catch (e) {
      setState(() => _statusMessage = 'تعذر التصدير: $e');
    }
  }

  Future<void> _restoreBackup() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json', 'txt'],
      );
      if (result == null || result.files.single.path == null) {
        setState(() => _statusMessage = 'تم إلغاء اختيار الملف.');
        return;
      }

      final raw = await File(result.files.single.path!).readAsString();
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        setState(() => _statusMessage = 'صيغة ملف النسخة الاحتياطية غير صالحة.');
        return;
      }

      setState(() {
        _incomingCtrl.text = '${decoded['incoming'] ?? 0}';
        _outgoingCtrl.text = '${decoded['outgoing'] ?? 0}';
        _carriedCtrl.text = '${decoded['carried'] ?? 0}';
        _statusMessage = 'تمت استعادة النسخة الاحتياطية من ${result.files.single.name}.';
      });
    } catch (e) {
      setState(() => _statusMessage = 'فشلت الاستعادة: $e');
    }
  }

  Future<void> _openGuide() async {
    final uri = Uri.parse('https://alhelm2500-cell.github.io/judicial-fees-app/guide.html');
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      setState(() => _statusMessage = 'تعذر فتح الرابط الخارجي.');
    }
  }

  @override
  void dispose() {
    _incomingCtrl.dispose();
    _outgoingCtrl.dispose();
    _carriedCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('الإحصائية القضائية'),
        actions: [
          IconButton(
            tooltip: 'طي/فتح الإحصاءات',
            onPressed: () => setState(() => _showStatsPanel = !_showStatsPanel),
            icon: Icon(_showStatsPanel ? Icons.expand_less : Icons.expand_more),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_showStatsPanel)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('ملخص التوازن', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 8),
                    Text('الوارد: $_incoming | المنصرف: $_outgoing | المتبقي: $_carried'),
                    const SizedBox(height: 6),
                    Text(
                      _isBalanced ? 'الحالة: متوازن' : 'تنبيه: يوجد فرق في الموازنة',
                      style: TextStyle(
                        color: _isBalanced ? Colors.green.shade800 : Colors.red.shade800,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 12),
          TextField(
            controller: _incomingCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'الوارد', border: OutlineInputBorder()),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _outgoingCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'المنصرف', border: OutlineInputBorder()),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _carriedCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'المتبقي / المتداول', border: OutlineInputBorder()),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              ElevatedButton.icon(
                onPressed: _restoreBackup,
                icon: const Icon(Icons.upload_file),
                label: const Text('استعادة نسخة احتياطية'),
              ),
              OutlinedButton.icon(
                onPressed: _exportBackup,
                icon: const Icon(Icons.ios_share),
                label: const Text('تصدير ومشاركة نسخة'),
              ),
              TextButton.icon(
                onPressed: _openGuide,
                icon: const Icon(Icons.open_in_new),
                label: const Text('الدليل'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(_statusMessage),
        ],
      ),
    );
  }
}
