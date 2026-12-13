import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const JudicialStatsApp());
}

List asMapList(dynamic raw) {
  if (raw is! List) return const [];
  final result = [];
  for (final item in raw) {
    if (item is Map) {
      result.add(Map.from(item));
    }
  }
  return result;
}

const arabicMonths = [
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

  Map toJson() => {
        'count': count,
        'date': date,
        'type': type,
      };

  factory RolloverItem.fromJson(dynamic json) {
    final m = json is Map ? json : const {};
    return RolloverItem(
      count: (m['count'] as num?)?.toDouble() ?? 0,
      date: m['date']?.toString() ?? '',
      type: m['type']?.toString() ?? 'مرافعة',
    );
  }
}

class YearEntry {
  int year;
  Map incoming;
  Map simpleResults;
  Map rollovers;

  YearEntry({
    required this.year,
    Map? incoming,
    Map? simpleResults,
    Map? rollovers,
  })  : incoming = incoming ??
            {
              'jadid': 0.0,
              'tajdid': 0.0,
              'muajjal_radd': 0.0,
              'muajjal_jazai': 0.0,
              'muajjal_taliqi': 0.0,
              'muajjal_ittifaqi': 0.0,
              'muajjal_inqita': 0.0,
              'muad_istinaf': 0.0,
              'taqsir_count': 0.0,
              'ihala_from': 0.0,
              'ihala_to': 0.0,
              'fromOutside': 0.0,
            },
        simpleResults = simpleResults ??
            {
              'شطب': 0.0,
              'قطعي_شكلي': 0.0,
              'قطعي_موضوعي': 0.0,
              'قطعي_صلح': 0.0,
              'وقف_جزائي': 0.0,
              'وقف_تعليقي': 0.0,
              'وقف_اتفاقي': 0.0,
              'انقطاع_سير': 0.0,
              'وقف_لحين_الفصل_في_الرد': 0.0,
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

  double get totalIncoming {
    double s = 0.0;
    for (final v in incoming.values) {
      s += (v as num?)?.toDouble() ?? 0.0;
    }
    return s;
  }

  double get totalOutgoing {
    double s = 0.0;
    for (final v in simpleResults.values) {
      s += (v as num?)?.toDouble() ?? 0.0;
    }
    for (final list in rollovers.values) {
      if (list is List) {
        for (final item in list) {
          if (item is RolloverItem) {
            s += item.count;
          }
        }
      }
    }
    return s;
  }

  Map toJson() {
    final rollJson = {};
    rollovers.forEach((k, v) {
      if (v is List) {
        rollJson[k] = v.map((e) => e is RolloverItem ? e.toJson() : e).toList();
      } else {
        rollJson[k] = v;
      }
    });
    return {
      'year': year,
      'incoming': incoming,
      'simpleResults': simpleResults,
      'rollovers': rollJson,
    };
  }

  factory YearEntry.fromJson(dynamic json) {
    final m = json is Map ? json : const {};
    final rawRollovers =
        m['rollovers'] is Map ? m['rollovers'] as Map : const {};
    final parsedRollovers = {};
    rawRollovers.forEach((k, v) {
      parsedRollovers[k] =
          asMapList(v).map((e) => RolloverItem.fromJson(e)).toList();
    });

    final rawInc = m['incoming'] is Map ? m['incoming'] as Map : const {};
    final parsedInc = {};
    rawInc.forEach((k, v) {
      parsedInc[k] = (v as num?)?.toDouble() ?? 0.0;
    });

    final rawSim =
        m['simpleResults'] is Map ? m['simpleResults'] as Map : const {};
    final parsedSim = {};
    rawSim.forEach((k, v) {
      parsedSim[k] = (v as num?)?.toDouble() ?? 0.0;
    });

    return YearEntry(
      year: (m['year'] as num?)?.toInt() ?? DateTime.now().year,
      incoming: parsedInc,
      simpleResults: parsedSim,
      rollovers: parsedRollovers,
    );
  }
}

class CourtSession {
  String id;
  int day;
  int month;
  int year;
  String type;
  double manualTotalIncoming;
  List years;

  CourtSession({
    required this.id,
    required this.day,
    required this.month,
    required this.year,
    required this.type,
    this.manualTotalIncoming = 0,
    List? years,
  }) : years = years ?? [];

  Map toJson() => {
        'id': id,
        'day': day,
        'month': month,
        'year': year,
        'type': type,
        'manualTotalIncoming': manualTotalIncoming,
        'years': years.map((y) => y is YearEntry ? y.toJson() : y).toList(),
      };

  factory CourtSession.fromJson(dynamic json) {
    final m = json is Map ? json : const {};
    return CourtSession(
      id: m['id']?.toString() ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      day: (m['day'] as num?)?.toInt() ?? 1,
      month: (m['month'] as num?)?.toInt() ?? 1,
      year: (m['year'] as num?)?.toInt() ?? DateTime.now().year,
      type: m['type']?.toString() ?? 'مرافعة',
      manualTotalIncoming:
          (m['manualTotalIncoming'] as num?)?.toDouble() ?? 0.0,
      years: asMapList(m['years']).map((e) => YearEntry.fromJson(e)).toList(),
    );
  }
}

class AgendaModel {
  String id;
  String name;
  List sessions;

  AgendaModel({
    required this.id,
    required this.name,
    List? sessions,
  }) : sessions = sessions ?? [];

  Map toJson() => {
        'id': id,
        'name': name,
        'sessions':
            sessions.map((s) => s is CourtSession ? s.toJson() : s).toList(),
      };

  factory AgendaModel.fromJson(dynamic json) {
    final m = json is Map ? json : const {};
    return AgendaModel(
      id: m['id']?.toString() ?? '',
      name: m['name']?.toString() ?? 'أجندة',
      sessions:
          asMapList(m['sessions']).map((e) => CourtSession.fromJson(e)).toList(),
    );
  }
}

class HomeShellScreen extends StatefulWidget {
  const HomeShellScreen({super.key});

  @override
  State createState() => _HomeShellScreenState();
}

class _HomeShellScreenState extends State {
  static const _storageKey = 'judicial_stats_agendas_v1';
  List agendas = [];
  String activeAgendaId = '';
  int selectedTabIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  AgendaModel get currentAgenda {
    return agendas.firstWhere(
      (a) => a is AgendaModel && a.id == activeAgendaId,
      orElse: () => agendas.first,
    );
  }

  Future _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      final decoded = jsonDecode(raw);
      final m = decoded is Map ? decoded : const {};
      final list =
          asMapList(m['agendas']).map((e) => AgendaModel.fromJson(e)).toList();
      if (list.isNotEmpty) {
        setState(() {
          agendas = list;
          activeAgendaId = m['activeAgendaId']?.toString().isNotEmpty == true
              ? m['activeAgendaId'].toString()
              : (list.first as AgendaModel).id;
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

  Future _saveData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey,
      jsonEncode({
        'activeAgendaId': activeAgendaId,
        'agendas':
            agendas.map((a) => a is AgendaModel ? a.toJson() : a).toList(),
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
                    child: DropdownButtonFormField(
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
                    child: DropdownButtonFormField(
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
              DropdownButtonFormField(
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
            ...agendas.map((item) {
              final a = item as AgendaModel;
              return ListTile(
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
              );
            }),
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
  final Future Function() onChanged;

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

    final sorted = [...agenda.sessions]..sort((a, b) {
        final sa = a as CourtSession;
        final sb = b as CourtSession;
        return sb.year != sa.year
            ? sb.year.compareTo(sa.year)
            : sb.month.compareTo(sa.month);
      });

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: sorted.length,
      itemBuilder: (ctx, i) {
        final s = sorted[i] as CourtSession;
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
  final Future Function() onSave;

  const SessionDetailScreen({
    super.key,
    required this.session,
    required this.onSave,
  });

  @override
  State createState() => _SessionDetailScreenState();
}

class _SessionDetailScreenState extends State {
  late TextEditingController _manualCtrl;

  @override
  void initState() {
    super.initState();
    final sWidget = widget as SessionDetailScreen;
    _manualCtrl = TextEditingController(
      text: sWidget.session.manualTotalIncoming.toStringAsFixed(0),
    );
  }

  void _addYear() {
    final sWidget = widget as SessionDetailScreen;
    final yrCtrl = TextEditingController(text: sWidget.session.year.toString());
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
              final y =
                  int.tryParse(yrCtrl.text.trim()) ?? sWidget.session.year;
              setState(() {
                sWidget.session.years.add(YearEntry(year: y));
              });
              Navigator.pop(ctx);
            },
            child: const Text('إضافة'),
          ),
        ],
      ),
    );
  }

  Future _saveSession() async {
    final sWidget = widget as SessionDetailScreen;
    sWidget.session.manualTotalIncoming =
        double.tryParse(_manualCtrl.text.trim()) ?? 0;
    await sWidget.onSave();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تم حفظ بيانات الجلسة بنجاح')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sWidget = widget as SessionDetailScreen;
    double totalYearsOutgoing = 0.0;
    for (final item in sWidget.session.years) {
      if (item is YearEntry) {
        totalYearsOutgoing += item.totalOutgoing;
      }
    }

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF2C3E50),
        foregroundColor: Colors.white,
        title: Text(
          'جلسة ${sWidget.session.type} (${sWidget.session.day}/${sWidget.session.month}/${sWidget.session.year})',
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
          ...sWidget.session.years.map((item) {
            final y = item as YearEntry;
            return Card(
              child: ListTile(
                title: Text('سنة ${y.year}'),
                subtitle: Text(
                  'الداخل: ${y.totalIncoming.toInt()} | الخارج: ${y.totalOutgoing.toInt()}',
                ),
              ),
            );
          }),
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
    final byYear = {};

    for (final sItem in agenda.sessions) {
      final s = sItem as CourtSession;
      for (final yItem in s.years) {
        final y = yItem as YearEntry;
        byYear.putIfAbsent(
          y.year,
          () => {'incoming': 0.0, 'shatb': 0.0, 'outgoing': 0.0},
        );
        final row = byYear[y.year] as Map;
        row['incoming'] = ((row['incoming'] as num?)?.toDouble() ?? 0.0) +
            y.totalIncoming;
        row['shatb'] = ((row['shatb'] as num?)?.toDouble() ?? 0.0) +
            ((y.simpleResults['شطب'] as num?)?.toDouble() ?? 0.0);
        row['outgoing'] = ((row['outgoing'] as num?)?.toDouble() ?? 0.0) +
            y.totalOutgoing;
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
            rows: years.map((yr) {
              final row = byYear[yr] as Map;
              final inc = ((row['incoming'] as num?)?.toDouble() ?? 0.0).toInt();
              final shatb = ((row['shatb'] as num?)?.toDouble() ?? 0.0).toInt();
              final out = ((row['outgoing'] as num?)?.toDouble() ?? 0.0).toInt();
              return DataRow(
                cells: [
                  DataCell(Text('$yr')),
                  DataCell(Text('$inc')),
                  DataCell(Text('$shatb')),
                  DataCell(Text('$out')),
                ],
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}
