import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';

const red = Color(0xFFC1272D);
const green = Color(0xFF006233);

void main() => runApp(const MoroccoPlusApp());

class MoroccoPlusApp extends StatefulWidget {
  const MoroccoPlusApp({super.key});
  @override
  State<MoroccoPlusApp> createState() => _MoroccoPlusAppState();
}

class _MoroccoPlusAppState extends State<MoroccoPlusApp> {
  bool dark = false;
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'المغرب+',
    locale: const Locale('ar'),
    supportedLocales: const [Locale('ar'), Locale('en')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: ThemeData(
      useMaterial3: true, colorScheme: ColorScheme.fromSeed(seedColor: red),
      scaffoldBackgroundColor: const Color(0xFFF5F6F8),
      fontFamily: 'Roboto',
      appBarTheme: const AppBarTheme(backgroundColor: Colors.white, foregroundColor: Color(0xFF20242A), centerTitle: false),
      cardTheme: CardTheme(color: Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18))),
    ),
    darkTheme: ThemeData(
      useMaterial3: true, brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(seedColor: red, brightness: Brightness.dark),
      cardTheme: CardTheme(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18))),
    ),
    themeMode: dark ? ThemeMode.dark : ThemeMode.light,
    home: MainShell(onTheme: () => setState(() => dark = !dark)),
  );
}

class TeamCategory {
  final String id, name;
  const TeamCategory(this.id, this.name);
}
const categories = [
  TeamCategory('senior_m', 'الأول رجال'),
  TeamCategory('senior_w', 'الأول سيدات'),
  TeamCategory('u23', 'الأولمبي U23'),
  TeamCategory('u20_m', 'U20 رجال'),
  TeamCategory('u20_w', 'U20 سيدات'),
  TeamCategory('u17_m', 'U17 رجال'),
  TeamCategory('u17_w', 'U17 سيدات'),
  TeamCategory('u15', 'U15'),
  TeamCategory('futsal_m', 'الفوتسال رجال'),
  TeamCategory('futsal_w', 'الفوتسال سيدات'),
  TeamCategory('beach_m', 'كرة الشاطئ رجال'),
  TeamCategory('beach_w', 'كرة الشاطئ سيدات'),
];

class ApiService {
  static const host = 'v3.football.api-sports.io';
  Future<List<dynamic>> fixtures(DateTime date, String key) async {
    if (key.trim().isEmpty) throw Exception('أضف مفتاح API-Football من الإعدادات أولاً.');
    final day = DateFormat('yyyy-MM-dd').format(date);
    final uri = Uri.https(host, '/fixtures', {'date': day, 'team': '31'});
    final response = await http.get(uri, headers: {'x-apisports-key': key}).timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) throw Exception('تعذر جلب البيانات (HTTP ${response.statusCode}). تحقق من المفتاح وحدود الباقة.');
    final decoded = jsonDecode(response.body);
    if (decoded['errors'] is Map && (decoded['errors'] as Map).isNotEmpty) {
      throw Exception((decoded['errors'] as Map).values.join('، '));
    }
    return (decoded['response'] as List?) ?? [];
  }
}

class MainShell extends StatefulWidget {
  final VoidCallback onTheme;
  const MainShell({super.key, required this.onTheme});
  @override
  State<MainShell> createState() => _MainShellState();
}
class _MainShellState extends State<MainShell> {
  int index = 0;
  String apiKey = '';
  final Set<String> favorites = {};
  final Set<String> selected = {'senior_m', 'u23', 'u20_m'};
  bool alerts = false;
  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      apiKey = p.getString('api_key') ?? '';
      favorites.addAll(p.getStringList('favorites') ?? []);
      selected
        ..clear()
        ..addAll(p.getStringList('selected') ?? ['senior_m', 'u23', 'u20_m']);
      alerts = p.getBool('alerts') ?? false;
    });
  }
  Future<void> saveKey(String value) async {
    final p = await SharedPreferences.getInstance();
    await p.setString('api_key', value);
    setState(() => apiKey = value);
  }
  Future<void> toggleFav(String id) async {
    setState(() { favorites.contains(id) ? favorites.remove(id) : favorites.add(id); });
    final p = await SharedPreferences.getInstance(); await p.setStringList('favorites', favorites.toList());
  }
  @override
  Widget build(BuildContext context) {
    final pages = [
      HomePage(apiKey: apiKey, favorites: favorites, onFav: toggleFav, selected: selected),
      MatchesPage(apiKey: apiKey),
      TeamsPage(selected: selected, onChanged: (s) async { setState(() { selected..clear()..addAll(s); }); final p = await SharedPreferences.getInstance(); await p.setStringList('selected', s.toList()); }),
      const NewsPage(),
      SettingsPage(apiKey: apiKey, onSave: saveKey, alerts: alerts, onAlerts: (v) async { final p = await SharedPreferences.getInstance(); await p.setBool('alerts', v); setState(() => alerts = v); }, onTheme: widget.onTheme),
    ];
    return Directionality(textDirection: ui.TextDirection.rtl, child: Scaffold(
      appBar: AppBar(
        title: Row(children: [Container(width: 34, height: 34, decoration: BoxDecoration(color: red, borderRadius: BorderRadius.circular(10)), child: const Center(child: Text('★', style: TextStyle(color: Colors.white, fontSize: 23)))), const SizedBox(width: 10), const Text('المغرب+', style: TextStyle(fontWeight: FontWeight.w900))]),
        actions: [IconButton(onPressed: widget.onTheme, icon: const Icon(Icons.dark_mode_outlined))],
      ),
      body: IndexedStack(index: index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) => setState(() => index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'الرئيسية'),
          NavigationDestination(icon: Icon(Icons.calendar_month_outlined), label: 'المباريات'),
          NavigationDestination(icon: Icon(Icons.flag_outlined), label: 'المنتخبات'),
          NavigationDestination(icon: Icon(Icons.newspaper_outlined), label: 'الأخبار'),
          NavigationDestination(icon: Icon(Icons.notifications_outlined), label: 'التنبيهات'),
        ],
      ),
    ));
  }
}

class HomePage extends StatefulWidget {
  final String apiKey; final Set<String> favorites, selected; final ValueChanged<String> onFav;
  const HomePage({super.key, required this.apiKey, required this.favorites, required this.onFav, required this.selected});
  @override
  State<HomePage> createState() => _HomePageState();
}
class _HomePageState extends State<HomePage> {
  DateTime day = DateTime.now();
  late Future<List<dynamic>> future;
  @override
  void initState() { super.initState(); future = ApiService().fixtures(day, widget.apiKey); }
  @override
  void didUpdateWidget(covariant HomePage old) { super.didUpdateWidget(old); if (old.apiKey != widget.apiKey) _refresh(); }
  void _refresh() => setState(() => future = ApiService().fixtures(day, widget.apiKey));
  @override
  Widget build(BuildContext context) => RefreshIndicator(onRefresh: () async => _refresh(), child: ListView(padding: const EdgeInsets.all(16), children: [
    Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(gradient: const LinearGradient(colors: [red, Color(0xFF8E1B22)]), borderRadius: BorderRadius.circular(22)), child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('ديما مغرب 🇲🇦', style: TextStyle(color: Colors.white, fontSize: 23, fontWeight: FontWeight.w900)),
      SizedBox(height: 6), Text('كل منتخبات الوطن في مكان واحد', style: TextStyle(color: Colors.white70)),
    ])),
    const SizedBox(height: 20),
    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text('مباريات اليوم', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)), TextButton(onPressed: () { setState(() => day = day.add(const Duration(days: 1))); _refresh(); }, child: const Text('غداً ←'))]),
    FutureBuilder<List<dynamic>>(future: future, builder: (context, snap) {
      if (snap.connectionState == ConnectionState.waiting) return const LoadingCard();
      if (snap.hasError) return ErrorCard(message: snap.error.toString(), retry: _refresh);
      final data = snap.data ?? [];
      if (data.isEmpty) return const EmptyCard(message: 'لا توجد مباريات مسجلة لهذا اليوم في مصدر البيانات.');
      return Column(children: data.map((m) => FixtureCard(match: m, favorite: widget.favorites.contains('${m['fixture']?['id']}'), onFav: () => widget.onFav('${m['fixture']?['id']}'))).toList());
    }),
    const SizedBox(height: 18),
    const Text('تابع منتخباتك', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
    const SizedBox(height: 10),
    Wrap(spacing: 8, runSpacing: 8, children: categories.where((c) => widget.selected.contains(c.id)).map((c) => Chip(avatar: const Icon(Icons.flag, size: 16, color: green), label: Text(c.name))).toList()),
    const SizedBox(height: 20),
    const Text('تنويه: تغطية الفئات غير المتاحة في مزود المباريات لن تُعرض كبيانات مؤكدة.', style: TextStyle(color: Colors.grey, fontSize: 12)),
  ]));
}

class MatchesPage extends StatefulWidget {
  final String apiKey;
  const MatchesPage({super.key, required this.apiKey});
  @override
  State<MatchesPage> createState() => _MatchesPageState();
}
class _MatchesPageState extends State<MatchesPage> {
  DateTime date = DateTime.now();
  late Future<List<dynamic>> future;
  @override
  void initState() { super.initState(); future = ApiService().fixtures(date, widget.apiKey); }
  @override
  void didUpdateWidget(covariant MatchesPage old) { super.didUpdateWidget(old); if (old.apiKey != widget.apiKey) _load(); }
  void _load() => setState(() => future = ApiService().fixtures(date, widget.apiKey));
  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(16), children: [
    const Text('تقويم المباريات', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
    const SizedBox(height: 12),
    OutlinedButton.icon(onPressed: () async { final d = await showDatePicker(context: context, initialDate: date, firstDate: DateTime(2020), lastDate: DateTime(2035)); if (d != null) { date = d; _load(); } }, icon: const Icon(Icons.date_range), label: Text(DateFormat('dd/MM/yyyy').format(date))),
    const SizedBox(height: 12),
    FutureBuilder<List<dynamic>>(future: future, builder: (context, s) {
      if (s.connectionState == ConnectionState.waiting) return const LoadingCard();
      if (s.hasError) return ErrorCard(message: s.error.toString(), retry: _load);
      if ((s.data ?? []).isEmpty) return const EmptyCard(message: 'لا توجد مباريات لهذا التاريخ.');
      return Column(children: s.data!.map((m) => FixtureCard(match: m, favorite: false, onFav: () {}, showFavorite: false)).toList());
    })
  ]);
}

class FixtureCard extends StatelessWidget {
  final dynamic match; final bool favorite; final VoidCallback onFav; final bool showFavorite;
  const FixtureCard({super.key, required this.match, required this.favorite, required this.onFav, this.showFavorite = true});
  @override
  Widget build(BuildContext context) {
    final teams = match['teams'] ?? {};
    final home = teams['home'] ?? {}; final away = teams['away'] ?? {};
    final goals = match['goals'] ?? {};
    final status = match['fixture']?['status']?['short'] ?? '';
    final live = ['1H','2H','HT','ET','P','LIVE'].contains(status);
    final date = DateTime.tryParse(match['fixture']?['date'] ?? '')?.toLocal();
    return Card(margin: const EdgeInsets.only(bottom: 10), child: Padding(padding: const EdgeInsets.all(14), child: Column(children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(match['league']?['name'] ?? 'مباراة دولية', style: const TextStyle(color: Colors.grey, fontSize: 12)),
        Row(children: [if (live) const Text('● مباشر  ', style: TextStyle(color: red, fontWeight: FontWeight.bold)), Text(live ? '${match['fixture']?['status']?['elapsed'] ?? ''}′' : (date == null ? '—' : DateFormat('HH:mm').format(date)), style: const TextStyle(fontWeight: FontWeight.bold))]),
      ]),
      const SizedBox(height: 14),
      Row(children: [
        Expanded(child: _team(home)), Column(children: [Text('${goals['home'] ?? '-'}  :  ${goals['away'] ?? '-'}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)), const Text('النتيجة', style: TextStyle(fontSize: 10, color: Colors.grey))]), Expanded(child: _team(away)),
      ]),
      if (showFavorite) Align(alignment: Alignment.centerLeft, child: IconButton(onPressed: onFav, tooltip: favorite ? 'إزالة من المفضلة' : 'إضافة للمفضلة', icon: Icon(favorite ? Icons.star : Icons.star_border, color: favorite ? Colors.amber : Colors.grey))),
    ])));
  }
  Widget _team(dynamic team) => Column(children: [
    if ((team['logo'] ?? '').toString().isNotEmpty) Image.network(team['logo'], width: 34, height: 34, errorBuilder: (_, __, ___) => const Icon(Icons.flag, size: 30)) else const Icon(Icons.flag, size: 30),
    const SizedBox(height: 5), Text(team['name'] ?? '—', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
  ]);
}

class TeamsPage extends StatelessWidget {
  final Set<String> selected; final ValueChanged<Set<String>> onChanged;
  const TeamsPage({super.key, required this.selected, required this.onChanged});
  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(16), children: [
    const Text('منتخبات المغرب', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
    const SizedBox(height: 6), const Text('اختر الفئات التي تريد متابعتها.', style: TextStyle(color: Colors.grey)),
    const SizedBox(height: 12),
    ...categories.map((c) => Card(child: CheckboxListTile(value: selected.contains(c.id), activeColor: green, title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w600)), secondary: const Icon(Icons.shield_outlined, color: red), onChanged: (v) { final s = {...selected}; v == true ? s.add(c.id) : s.remove(c.id); onChanged(s); }))),
    const Padding(padding: EdgeInsets.all(8), child: Text('قائمة الفئات ثابتة حالياً. إضافة فئة جديدة تلقائياً تتطلب تغذية رسمية قابلة للقراءة أو واجهة FRMF.', style: TextStyle(color: Colors.grey, fontSize: 12))),
  ]);
}

class NewsPage extends StatelessWidget {
  const NewsPage({super.key});
  @override
  Widget build(BuildContext context) => const Center(child: Padding(padding: EdgeInsets.all(28), child: Column(mainAxisSize: MainAxisSize.min, children: [
    Icon(Icons.verified_outlined, size: 54, color: green), SizedBox(height: 12),
    Text('الأخبار الرسمية', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
    SizedBox(height: 8), Text('لم يتم ربط موجز FRMF وCAF وFIFA بعد. لن نعرض أخباراً غير موثقة أو محتوى تجريبياً.', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)),
  ])));
}

class SettingsPage extends StatefulWidget {
  final String apiKey; final ValueChanged<String> onSave; final bool alerts; final ValueChanged<bool> onAlerts; final VoidCallback onTheme;
  const SettingsPage({super.key, required this.apiKey, required this.onSave, required this.alerts, required this.onAlerts, required this.onTheme});
  @override
  State<SettingsPage> createState() => _SettingsPageState();
}
class _SettingsPageState extends State<SettingsPage> {
  late final TextEditingController controller;
  @override
  void initState() { super.initState(); controller = TextEditingController(text: widget.apiKey); }
  @override
  void didUpdateWidget(covariant SettingsPage oldWidget) { super.didUpdateWidget(oldWidget); if (oldWidget.apiKey != widget.apiKey && controller.text != widget.apiKey) controller.text = widget.apiKey; }
  @override
  void dispose() { controller.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(16), children: [
    const Text('الإعدادات والتنبيهات', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
    const SizedBox(height: 12),
    Card(child: SwitchListTile(value: widget.alerts, onChanged: widget.onAlerts, title: const Text('تفعيل التنبيهات'), subtitle: const Text('حالة التفعيل محلية؛ يلزم إعداد Firebase لتلقي Push.'))),
    Card(child: ListTile(leading: const Icon(Icons.dark_mode_outlined), title: const Text('الوضع الليلي'), onTap: widget.onTheme)),
    const SizedBox(height: 12),
    const Text('مصدر بيانات المباريات', style: TextStyle(fontWeight: FontWeight.bold)),
    const SizedBox(height: 6),
    TextFormField(controller: controller, obscureText: true, decoration: const InputDecoration(border: OutlineInputBorder(), labelText: 'API-Football API Key', helperText: 'يُحفظ المفتاح على هذا الجهاز فقط.'), onFieldSubmitted: widget.onSave),
    const SizedBox(height: 8),
    FilledButton(onPressed: () { widget.onSave(controller.text.trim()); FocusScope.of(context).unfocus(); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم حفظ المفتاح على الجهاز.'))); }, child: const Text('حفظ المفتاح')),
    const SizedBox(height: 16),
    const Text('المغرب+ • الإصدار 1.0.0', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)),
  ]);
}

class LoadingCard extends StatelessWidget {
  const LoadingCard({super.key});
  @override
  Widget build(BuildContext context) => const Card(child: Padding(padding: EdgeInsets.all(28), child: Center(child: CircularProgressIndicator(color: red))));
}
class EmptyCard extends StatelessWidget {
  final String message; const EmptyCard({super.key, required this.message});
  @override
  Widget build(BuildContext context) => Card(child: Padding(padding: const EdgeInsets.all(26), child: Center(child: Column(children: [const Icon(Icons.event_busy, size: 34, color: Colors.grey), const SizedBox(height: 8), Text(message, textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey))]))));
}
class ErrorCard extends StatelessWidget {
  final String message; final VoidCallback retry;
  const ErrorCard({super.key, required this.message, required this.retry});
  @override
  Widget build(BuildContext context) => Card(child: Padding(padding: const EdgeInsets.all(18), child: Column(children: [const Icon(Icons.wifi_off, color: red, size: 32), const SizedBox(height: 8), Text(message.replaceFirst('Exception: ', ''), textAlign: TextAlign.center), TextButton.icon(onPressed: retry, icon: const Icon(Icons.refresh), label: const Text('إعادة المحاولة'))])));
}
