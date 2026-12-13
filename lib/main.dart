import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const JudicialStatsApp());
}

const List<String> arabicMonths = [
  'يناير',
  'فبراير',
  'مارس',
  'أبريل',
  'مايو',
  'يونيو',
  'يوليو',
  'أغسطس',
  'سبتمبر',
  'أكتوبر',
  'نوفمبر',
  'ديسمبر',
];

class JudicialStatsApp extends StatelessWidget {
  const JudicialStatsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'الإحصائية القضائية',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar', 'EG'),
      supportedLocales: const [Locale('ar', 'EG')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        primaryColor: const Color(0xFF2C3E50),
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2980B9)),
        scaffoldBackgroundColor: const Color(0xFFF0F2F5),
        useMaterial3: true,
      ),
      home: const HomeShellScreen(),
    );
  }
}

class RolloverItem {
  double count;
  String date;
  String type;

  RolloverItem({this.count = 0, this.date = '', this.type = 'مرافعة'});

  Map<String, dynamic> toJson() => {
        'count': count,
        'date': date,
        'type': type,
      };

  factory RolloverItem.fromJson(Map<String, dynamic> json) => RolloverItem(
        count: (json['count'] as num?)?.toDouble() ?? 0,
        date: json['date']?.toString() ?? '',
        type: json['type']?.toString() ?? 'مرافعة',
      );
}

class YearEntry {
  int year;
  Map<String, double> incoming;
  Map<String, double> simpleResults;
  Map<String, List<RolloverItem>> rollovers;

  YearEntry({
    required this.year,
    Map<String, double>? incoming,
    Map<String, double>? simpleResults,
    Map<String, List<RolloverItem>>? rollovers,
  })  : incoming = incoming ??
            {
              'jadid': 0,
              'tajdid': 0,
              'muajjal_radd': 0,
              'muajjal_jazai': 0,
              'muajjal_taliqi': 0,
              'muajjal_ittifaqi': 0,
              'muajjal_inqita': 0,
              'muad_istinaf': 0,
              'taqsir_count': 0,
              'ihala_from': 0,
              'ihala_to': 0,
              'fromOutside': 0,
            },
        simpleResults = simpleResults ??
            {
              'شطب': 0,
              'قطعي_شكلي': 0,
              'قطعي_موضوعي': 0,
              'قطعي_صلح': 0,
              'وقف_جزائي': 0,
              'وقف_تعليقي': 0,
              'وقف_اتفاقي': 0,
              'انقطاع_سير': 0,
              'وقف_لحين_الفصل_في_الرد': 0,
            },
        rollovers = rollovers ??
            {
              'فرعي': [],
              'مؤجل_محجوز': [],
              'مؤجل_مد_أجل': [],
              'مؤجل_إعادة_مرافعة': [],
              'مؤجل_تقرير': [],
              'مؤجل_أخرى': [],
            };

  double get totalIncoming => incoming.values.fold(0.0, (a, b) => a + b);

  double get totalOutgoing {
    double s = simpleResults.values.fold(0.0, (a, b) => a + b);
    for (final list in rollovers.values) {
      for (final item in list) {
        s += item.count;
      }
    }
    return s;
  }

  Map<String, dynamic> toJson() => {
        'year': year,
        'incoming': incoming,
        'simpleResults': simpleResults,
        'rollovers': rollovers.map(
          (k, v) => MapEntry(k, v.map((e) => e.toJson()).toList()),
        ),
      };

  factory YearEntry.fromJson(Map<String, dynamic> json) {
    final rawRollovers = json['rollovers'] as Map<String, dynamic>? ?? {};
    final parsedRollovers = <String, List<RolloverItem>>{};
    rawRollovers.forEach((k, v) {
      if (v is List) {
        parsedRollovers[k] = v
            .where((e) => e is Map<String, dynamic>)
            .cast>()
            .map((e) => RolloverItem.fromJson(e))
            .toList();
      }
    });

    return YearEntry(
      year: (json['year'] as num?)?.toInt() ?? DateTime.now().year,
      incoming: ((json['incoming'] as Map<String, dynamic>?) ?? {})
          .map((k, v) => MapEntry(k, (v as num?)?.toDouble() ?? 0.0)),
      simpleResults: ((json['simpleResults'] as Map<String, dynamic>?) ?? {})
          .map((k, v) => MapEntry(k, (v as num?)?.toDouble() ?? 0.0)),
      rollovers: parsedRollovers,
    );
  }
}

class CourtSession {
  String id;
  int day;
  int month;
  int year;
  String type; // مرافعة أو أحكام
  double manualTotalIncoming;
  List<YearEntry> years;

  CourtSession({
    required this.id,
    required this.day,
    required this.month,
    required this.year,
    required this.type,
    this.manualTotalIncoming = 0,
    List<YearEntry>? years,
  }) : years = years ?? [];

  Map<String, dynamic> toJson() => {
        'id': id,
        'day': day,
        'month': month,
        'year': year,
        'type': type,
        'manualTotalIncoming': manualTotalIncoming,
        'years': years.map((y) => y.toJson()).toList(),
      };

  factory CourtSession.fromJson(Map<String, dynamic> json) => CourtSession(
        id: json['id']?.toString() ??
            DateTime.now().millisecondsSinceEpoch.toString(),
        day: (json['day'] as num?)?.toInt() ?? 1,
        month: (json['month'] as num?)?.toInt() ?? 1,
        year: (json['year'] as num?)?.toInt() ?? DateTime.now().year,
        type: json['type']?.toString() ?? 'مرافعة',
        manualTotalIncoming:
            (json['manualTotalIncoming'] as num?)?.toDouble() ?? 0.0,
        years: ((json['years'] as List<dynamic>?) ?? [])
            .where((e) => e is Map<String, dynamic>)
            .cast>()
            .map((e) => YearEntry.fromJson(e))
            .toList(),
      );
}

class AgendaModel {
  String id;
  String name;
  List<CourtSession> sessions;

  AgendaModel({
    required this.id,
    required this.name,
    List<CourtSession>? sessions,
  }) : sessions = sessions ?? [];

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'sessions': sessions.map((s) => s.toJson()).toList(),
      };

  factory AgendaModel.fromJson(Map<String, dynamic> json) => AgendaModel(
        id: json['id']?.toString() ?? '',
        name: json['name']?.toString() ?? 'أجندة',
        sessions: ((json['sessions'] as List<dynamic>?) ?? [])
            .where((e) => e is Map<String, dynamic>)
            .cast>()
            .map((e) => CourtSession.fromJson(e))
            .toList(),
      );
}

class HomeShellScreen extends StatefulWidget {
  const HomeShellScreen({super.key});

  @override
  State<HomeShellScreen> createState() => _HomeShellScreenState();
}

class _HomeShellScreenState extends State<HomeShellScreen> {
  static const String _storageKey = 'judicial_stats_agendas_v1';
  List<AgendaModel> agendas = [];
  String activeAgendaId = '';
  int selectedTabIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  AgendaModel get currentAgenda {
    return agendas.firstWhere(
      (a) => a.id == activeAgendaId,
      orElse: () => agendas.first,
    );
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final list = ((decoded['agendas'] as List<dynamic>?) ?? [])
          .where((e) => e is Map<String, dynamic>)
          .cast>()
          .map((e) => AgendaModel.fromJson(e))
          .toList();
      if (list.isNotEmpty) {
        setState(() {
          agendas = list;
          activeAgendaId =
              decoded['activeAgendaId']?.toString().isNotEmpty == true
                  ? decoded['activeAgendaId'].toString()
                  : list.first.id;
        });
        return;
      }
    }

    final defaultId = 'agenda_${DateTime.now().millisecondsSinceEpoch}';
    setState(() {
      agendas = [AgendaModel(id: defaultId, name: 'الأجندة الرئيسية')];
      activeAgendaId = defaultId;
    });
    await _saveData();
  }

  Future<void> _saveData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey,
      jsonEncode({
        'activeAgendaId': activeAgendaId,
        'agendas': agendas.map((a) => a.toJson()).toList(),
      }),
    );
    setState(() {});
  }

  void _addAgendaDialog() {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إنشاء أجندة جديدة'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(hintText: 'اكتب اسم الأجندة'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () async {
              final name = ctrl.text.trim();
              if (name.isEmpty) return;
              final id = 'agenda_${DateTime.now().millisecondsSinceEpoch}';
              agendas.add(AgendaModel(id: id, name: name));
              activeAgendaId = id;
              await _saveData();
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('إنشاء'),
          ),
        ],
      ),
    );
  }

  void _addSessionDialog() {
    final now = DateTime.now();
    int day = now.day;
    int month = now.month;
    int year = now.year;
    String type = 'مرافعة';
    final yearCtrl = TextEditingController(text: year.toString());

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('إنشاء جلسة جديدة'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      value: day,
                      decoration: const InputDecoration(labelText: 'اليوم'),
                      items: List.generate(31, (i) => i + 1)
                          .map((d) => DropdownMenuItem(value: d, child: Text('$d')))
                          .toList(),
                      onChanged: (v) => setLocal(() => day = v ?? 1),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: DropdownButtonFormField<int>(
                      value: month,
                      decoration: const InputDecoration(labelText: 'الشهر'),
                      items: List.generate(12, (i) => i + 1)
                          .map(
                            (m) => DropdownMenuItem(
                              value: m,
                              child: Text(arabicMonths[m - 1]),
                            ),
                          )
                          .toList(),
                      onChanged: (v) => setLocal(() => month = v ?? 1),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                controller: yearCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'السنة'),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: type,
                decoration: const InputDecoration(labelText: 'نوع الجلسة'),
                items: const [
                  DropdownMenuItem(value: 'مرافعة', child: Text('مرافعة')),
                  DropdownMenuItem(value: 'أحكام', child: Text('أحكام')),
                ],
                onChanged: (v) => setLocal(() => type = v ?? 'مرافعة'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () async {
                final y = int.tryParse(yearCtrl.text.trim()) ?? now.year;
                final session = CourtSession(
                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                  day: day,
                  month: month,
                  year: y,
                  type: type,
                );
                currentAgenda.sessions.add(session);
                await _saveData();
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (agendas.isEmpty) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF2C3E50),
        foregroundColor: Colors.white,
        title: Text(
          '⚖️ ${currentAgenda.name}',
          style: const TextStyle(fontSize: 16),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.note_add),
            tooltip: 'أجندة جديدة',
            onPressed: _addAgendaDialog,
          ),
        ],
      ),
      drawer: Drawer(
        child: ListView(
          children: [
            const DrawerHeader(
              decoration: BoxDecoration(color: Color(0xFF2C3E50)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    'الإحصائية القضائية',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'تطبيق موبايل أصلي (Flutter)',
                    style: TextStyle(color: Colors.amber, fontSize: 12),
                  ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Text(
                'الأجندات المحفوظة',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            ...agendas.map(
              (a) => ListTile(
                leading: Icon(
                  a.id == activeAgendaId
                      ? Icons.check_circle
                      : Icons.folder_open,
                ),
                title: Text(a.name),
                subtitle: Text('${a.sessions.length} جلسة'),
                onTap: () async {
                  activeAgendaId = a.id;
                  await _saveData();
                  if (context.mounted) Navigator.pop(context);
                },
              ),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.add),
              title: const Text('إنشاء أجندة جديدة'),
              onTap: () {
                Navigator.pop(context);
                _addAgendaDialog();
              },
            ),
          ],
        ),
      ),
      body: selectedTabIndex == 0
          ? SessionsTabView(
              agenda: currentAgenda,
              onChanged: _saveData,
            )
          : StatsTabView(agenda: currentAgenda),
      floatingActionButton: selectedTabIndex == 0
          ? FloatingActionButton.extended(
              onPressed: _addSessionDialog,
              icon: const Icon(Icons.add),
              label: const Text('إضافة جلسة'),
            )
          : null,
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: selectedTabIndex,
        onTap: (idx) => setState(() => selectedTabIndex = idx),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.calendar_month),
            label: 'الجلسات',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bar_chart),
            label: 'الإحصائيات',
          ),
        ],
      ),
    );
  }
}

class SessionsTabView extends StatelessWidget {
  final AgendaModel agenda;
  final Future<void> Function() onChanged;

  const SessionsTabView({
    super.key,
    required this.agenda,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    if (agenda.sessions.isEmpty) {
      return const Center(
        child: Text('لا توجد جلسات بعد. اضغط على "إضافة جلسة" للبدء.'),
      );
    }

    final sorted = [...agenda.sessions]
      ..sort(
        (a, b) => b.year != a.year
            ? b.year.compareTo(a.year)
            : b.month.compareTo(a.month),
      );

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: sorted.length,
      itemBuilder: (ctx, i) {
        final s = sorted[i];
        final isJudgments = s.type == 'أحكام';
        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: isJudgments ? Colors.purple : Colors.blue,
              child: Text(
                isJudgments ? 'ح' : 'م',
                style: const TextStyle(color: Colors.white),
              ),
            ),
            title: Text(
              'جلسة ${s.type} - ${s.day} ${arabicMonths[s.month - 1]} ${s.year}',
            ),
            subtitle: Text(
              'جملة المقدم: ${s.manualTotalIncoming.toInt()} | السنوات: ${s.years.length}',
            ),
            trailing: const Icon(Icons.chevron_left),
            onTap: () async {
              await Navigator.push(
                ctx,
                MaterialPageRoute(
                  builder: (_) => SessionDetailScreen(
                    session: s,
                    onSave: onChanged,
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class SessionDetailScreen extends StatefulWidget {
  final CourtSession session;
  final Future<void> Function() onSave;

  const SessionDetailScreen({
    super.key,
    required this.session,
    required this.onSave,
  });

  @override
  State<SessionDetailScreen> createState() => _SessionDetailScreenState();
}

class _SessionDetailScreenState extends State<SessionDetailScreen> {
  late TextEditingController _manualCtrl;

  @override
  void initState() {
    super.initState();
    _manualCtrl = TextEditingController(
      text: widget.session.manualTotalIncoming.toStringAsFixed(0),
    );
  }

  void _addYear() {
    final yrCtrl = TextEditingController(text: widget.session.year.toString());
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إضافة سنة للجلسة'),
        content: TextField(
          controller: yrCtrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'السنة القضائية'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () {
              final y = int.tryParse(yrCtrl.text.trim()) ?? widget.session.year;
              setState(() {
                widget.session.years.add(YearEntry(year: y));
              });
              Navigator.pop(ctx);
            },
            child: const Text('إضافة'),
          ),
        ],
      ),
    );
  }

  Future<void> _saveSession() async {
    widget.session.manualTotalIncoming =
        double.tryParse(_manualCtrl.text.trim()) ?? 0;
    await widget.onSave();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تم حفظ بيانات الجلسة بنجاح')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final totalYearsOutgoing = widget.session.years.fold(
      0.0,
      (sum, y) => sum + y.totalOutgoing,
    );

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF2C3E50),
        foregroundColor: Colors.white,
        title: Text(
          'جلسة ${widget.session.type} (${widget.session.day}/${widget.session.month}/${widget.session.year})',
        ),
        actions: [
          IconButton(icon: const Icon(Icons.save), onPressed: _saveSession),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'جملة المقدم للجلسة (يدوياً)',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _manualCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 8),
                  Text('إجمالي الخارج من السنوات: ${totalYearsOutgoing.toInt()}'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          ElevatedButton.icon(
            onPressed: _addYear,
            icon: const Icon(Icons.add),
            label: const Text('إضافة سنة جديدة'),
          ),
          const SizedBox(height: 8),
          ...widget.session.years.map(
            (y) => Card(
              child: ListTile(
                title: Text('سنة ${y.year}'),
                subtitle: Text(
                  'الداخل: ${y.totalIncoming.toInt()} | الخارج: ${y.totalOutgoing.toInt()}',
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class StatsTabView extends StatelessWidget {
  final AgendaModel agenda;
  const StatsTabView({super.key, required this.agenda});

  @override
  Widget build(BuildContext context) {
    final Map<int, Map<String, double>> byYear = {};

    for (final s in agenda.sessions) {
      for (final y in s.years) {
        byYear.putIfAbsent(
          y.year,
          () => {'incoming': 0, 'shatb': 0, 'outgoing': 0},
        );
        byYear[y.year]!['incoming'] =
            (byYear[y.year]!['incoming'] ?? 0) + y.totalIncoming;
        byYear[y.year]!['shatb'] =
            (byYear[y.year]!['shatb'] ?? 0) + (y.simpleResults['شطب'] ?? 0);
        byYear[y.year]!['outgoing'] =
            (byYear[y.year]!['outgoing'] ?? 0) + y.totalOutgoing;
      }
    }

    final years = byYear.keys.toList()..sort();

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        const Text(
          'كشف الإنتاج الأساسي حسب السنة',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            columns: const [
              DataColumn(label: Text('السنة')),
              DataColumn(label: Text('إجمالي الداخل')),
              DataColumn(label: Text('الشطب')),
              DataColumn(label: Text('إجمالي الخارج')),
            ],
            rows: years
                .map(
                  (yr) => DataRow(
                    cells: [
                      DataCell(Text('$yr')),
                      DataCell(Text('${byYear[yr]!['incoming']!.toInt()}')),
                      DataCell(Text('${byYear[yr]!['shatb']!.toInt()}')),
                      DataCell(Text('${byYear[yr]!['outgoing']!.toInt()}')),
                    ],
                  ),
                )
                .toList(),
          ),
        ),
      ],
    );
  }
}
