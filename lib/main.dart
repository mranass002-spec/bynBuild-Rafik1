import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show DartPluginRegistrant;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:screen_state/screen_state.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vibration/vibration.dart';

const appName = 'رَفِيق Rafik';
const appVersion = '1.0.1';
const developerName = 'السيد انس'; // تم التحديث
const accountsLink = 'https://mez.ink/mranass002/mranass002'; // تم التحديث
const primaryColor = Color(0xFF2E4056);
const secondaryColor = Color(0xFFE9BB31);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  try {
    await FlutterBackgroundService().configure(
      androidConfiguration: AndroidConfiguration(
        onStart: serviceMain, autoStart: false, isForegroundMode: true,
        initialNotificationTitle: appName, initialNotificationContent: 'خدمة رَفِيق تعمل في الخلفية',
        foregroundServiceNotificationId: 7010,
      ),
      iosConfiguration: IosConfiguration(autoStart: false),
    );
    await syncService(prefs);
  } catch (_) {}
  unawaited(checkAutoBackup());
  runApp(App(prefs: prefs));
}

// ───────────── أدوات عامة ─────────────
const _ad = '٠١٢٣٤٥٦٧٨٩';
String adig(String s, bool a) => a ? s.replaceAllMapped(RegExp(r'\d'), (m) => _ad[int.parse(m[0]!)]) : s;
String digits(int v, bool a) => adig('$v', a);
String toWestern(String s) => s.replaceAllMapped(RegExp('[٠-٩]'), (m) => '${_ad.indexOf(m[0]!)}');
String _p2(int v) => v.toString().padLeft(2, '0');
void snack(BuildContext c, String t) => ScaffoldMessenger.of(c)..hideCurrentSnackBar()..showSnackBar(SnackBar(content: Text(t)));
int beadsFor(int target) => target <= 40 ? math.max(target, 6) : 33;
int compactFor(double shortestDp) => (shortestDp * 0.36).clamp(110.0, 170.0).round();

bool? _hasVib;
Future<void> buzz(bool strong) async {
  try {
    _hasVib ??= (await Vibration.hasVibrator()) ?? false;
    if (_hasVib == true) {
      Vibration.vibrate(duration: strong ? 250 : 35, amplitude: strong ? 255 : 128);
      return;
    }
  } catch (_) {}
  strong ? HapticFeedback.heavyImpact() : HapticFeedback.selectionClick();
}

// ───────────── النماذج والإعدادات ─────────────
class Dhikr {
  Dhikr({required this.id, required this.text, required this.target, this.count = 0, this.rounds = 0});
  final String id, text;
  final int target;
  int count, rounds;
  Map<String, dynamic> toJson() => {'id': id, 'text': text, 'target': target, 'count': count, 'rounds': rounds};
  factory Dhikr.fromJson(Map<String, dynamic> j) => Dhikr(
        id: j['id'] as String, text: j['text'] as String, target: j['target'] as int,
        count: j['count'] as int, rounds: j['rounds'] as int);
}

List<Dhikr> defaults() {
  const d = [
    ('سُبْحَانَ اللّٰه', 33), ('الْحَمْدُ لِلّٰه', 33), ('اللّٰهُ أَكْبَر', 34), ('أَسْتَغْفِرُ اللّٰه', 100),
    ('لَا إِلٰهَ إِلَّا اللّٰه', 100), ('اللّٰهُمَّ صَلِّ وَسَلِّمْ عَلَىٰ نَبِيِّنَا مُحَمَّد', 100),
  ];
  return [for (var i = 0; i < d.length; i++) Dhikr(id: '${i + 1}', text: d[i].$1, target: d[i].$2)];
}

List<Dhikr> loadDhikrList(SharedPreferences p) {
  var l = <Dhikr>[];
  final raw = p.getString('list');
  if (raw != null) {
    try { l = (jsonDecode(raw) as List).map((e) => Dhikr.fromJson(e as Map<String, dynamic>)).toList(); } catch (_) { l = []; }
  }
  return l.isEmpty ? defaults() : l;
}

class Settings extends ChangeNotifier {
  Settings(this.p) { _read(); }
  final SharedPreferences p;
  late ThemeMode mode;
  late bool amoled, arabic, vib, unlockOn, unlockSound, unlockRandom;
  String? unlockId;

  void _read() {
    mode = ThemeMode.values[(p.getInt('theme') ?? 0).clamp(0, 2)];
    amoled = p.getBool('amoled') ?? true;
    arabic = p.getBool('arabic') ?? false;
    vib = p.getBool('vib') ?? true;
    unlockOn = p.getBool('u_on') ?? false;
    unlockSound = p.getBool('u_snd') ?? false;
    unlockRandom = p.getBool('u_rand') ?? true;
    unlockId = p.getString('u_id');
  }

  void reloadFromPrefs() { _read(); notifyListeners(); }

  void update({ThemeMode? mode, bool? amoled, bool? arabic, bool? vib, bool? unlockOn, bool? unlockSound, bool? unlockRandom, String? unlockId}) {
    if (mode != null) { this.mode = mode; p.setInt('theme', mode.index); }
    if (amoled != null) { this.amoled = amoled; p.setBool('amoled', amoled); }
    if (arabic != null) { this.arabic = arabic; p.setBool('arabic', arabic); }
    if (vib != null) { this.vib = vib; p.setBool('vib', vib); }
    if (unlockOn != null) { this.unlockOn = unlockOn; p.setBool('u_on', unlockOn); }
    if (unlockSound != null) { this.unlockSound = unlockSound; p.setBool('u_snd', unlockSound); }
    if (unlockRandom != null) { this.unlockRandom = unlockRandom; p.setBool('u_rand', unlockRandom); }
    if (unlockId != null) { this.unlockId = unlockId; p.setString('u_id', unlockId); }
    notifyListeners();
  }
}

// ───────────── الخدمة الخلفية: رسالة القفل + النسخ التلقائي ─────────────
bool _needSvc(SharedPreferences p) => (p.getBool('u_on') ?? false) || (p.getBool('b_auto') ?? false);

Future<void> syncService(SharedPreferences p) async {
  final svc = FlutterBackgroundService();
  final running = await svc.isRunning();
  if (_needSvc(p) && !running) await svc.startService();
  if (!_needSvc(p) && running) svc.invoke('stop');
}

@pragma('vm:entry-point')
Future<void> serviceMain(ServiceInstance service) async {
  DartPluginRegistrant.ensureInitialized();
  WidgetsFlutterBinding.ensureInitialized();
  service.on('stop').listen((_) => service.stopSelf());
  try {
    final p = await SharedPreferences.getInstance();
    await p.reload();
    if (!_needSvc(p)) { service.stopSelf(); return; }
  } catch (_) {}
  try { await _tts.setVolume(1.0); } catch (_) {}
  Timer.periodic(const Duration(minutes: 1), (_) => checkAutoBackup());
  Screen().screenStateStream?.listen((e) {
    if (e == ScreenStateEvent.SCREEN_UNLOCKED) { showUnlockDhikr(); checkAutoBackup(); }
  });
}

final _tts = FlutterTts();

// ───────────── محرك الصوت المحسّن لدعم العربية ─────────────
Future<String?> _speak(String t) async {
  try {
    await _tts.stop();
    await _tts.setVolume(1.0);
    await _tts.setSpeechRate(0.45);
    await _tts.setPitch(1.0);

    final List<String> arabicLocales = ['ar-SA', 'ar-EG', 'ar-AE', 'ar'];
    String? selectedLang;
    bool isAvailable = false;

    for (final locale in arabicLocales) {
      final result = await _tts.isLanguageAvailable(locale);
      if (result == true || result == 1) {
        selectedLang = locale;
        isAvailable = true;
        break;
      }
    }

    if (!isAvailable) {
      final languages = await _tts.getLanguages;
      if (languages != null) {
        for (final lang in languages) {
          if (lang.toString().toLowerCase().startsWith('ar')) {
            selectedLang = lang.toString();
            isAvailable = true;
            break;
          }
        }
      }
    }

    if (selectedLang != null) {
      await _tts.setLanguage(selectedLang);
    } else {
      await _tts.setLanguage('ar');
    }

    final result = await _tts.speak(t);
    
    if (result == 1 || result == true) {
      return null;
    } else {
      return 'فشل في تشغيل الصوت';
    }
  } catch (e) {
    return 'خطأ في محرك الصوت: ${e.toString()}';
  }
}

Future<String?> showUnlockDhikr({bool force = false}) async {
  try {
    final p = await SharedPreferences.getInstance();
    await p.reload();
    if (!force && !(p.getBool('u_on') ?? false)) return null;
    final l = loadDhikrList(p);
    if (l.isEmpty) return null;
    
    final id = p.getString('u_id');
    final x = (p.getBool('u_rand') ?? true)
        ? l[math.Random().nextInt(l.length)]
        : l.firstWhere((e) => e.id == id, orElse: () => l[(p.getInt('sel') ?? 0).clamp(0, l.length - 1)]);
        
    await Fluttertoast.showToast(msg: x.text, toastLength: Toast.LENGTH_LONG, gravity: ToastGravity.BOTTOM);
    final err = (p.getBool('u_snd') ?? false) ? await _speak(x.text) : null;
    return force ? err : null;
  } catch (_) {
    return null;
  }
}

// ───────────── النسخ الاحتياطي والاسترداد ─────────────
const _bKeys = ['list', 'sel', 'total', 'theme', 'amoled', 'arabic', 'vib', 'u_on', 'u_snd', 'u_rand', 'u_id'];

Future<String?> writeBackup(SharedPreferences p, {required bool auto}) async {
  final dir = p.getString('b_dir');
  if (dir == null || dir.isEmpty) return 'لم يتم اختيار مجلد';
  try {
    final d = Directory(dir);
    if (!await d.exists()) await d.create(recursive: true);
    final n = DateTime.now();
    final name = 'rafik_${auto ? 'auto' : 'manual'}_${n.year}-${_p2(n.month)}-${_p2(n.day)}_${_p2(n.hour)}-${_p2(n.minute)}.json';
    final data = {for (final k in _bKeys) if (p.get(k) != null) k: p.get(k)};
    await File('$dir/$name').writeAsString(const JsonEncoder.withIndent('  ').convert({'app': 'rafik', 'v': 1, 'time': n.toIso8601String(), 'data': data}));
    await p.setString('b_last', n.toIso8601String());
    if (auto) {
      final files = [
        await for (final e in d.list())
          if (e is File && e.uri.pathSegments.last.startsWith('rafik_auto_') && e.path.endsWith('.json')) e
      ]..sort((a, b) => b.path.compareTo(a.path));
      for (var i = 10; i < files.length; i++) {
        try { await files[i].delete(); } catch (_) {}
      }
    }
    return null;
  } catch (_) {
    return 'تعذرت الكتابة في المجلد، تحقق من صلاحية الوصول إلى الملفات';
  }
}

Future<void> checkAutoBackup() async {
  try {
    final p = await SharedPreferences.getInstance();
    await p.reload();
    if (!(p.getBool('b_auto') ?? false)) return;
    final now = DateTime.now();
    final m = p.getInt('b_time') ?? 1320;
    final due = DateTime(now.year, now.month, now.day, m ~/ 60, m % 60);
    if (now.isBefore(due)) return;
    final ok = DateTime.tryParse(p.getString('b_last_auto') ?? '');
    if (ok != null && !ok.isBefore(due)) return;
    final tried = DateTime.tryParse(p.getString('b_try') ?? '');
    if (tried != null && now.difference(tried).inMinutes < 15) return;
    await p.setString('b_try', now.toIso8601String());
    if (await writeBackup(p, auto: true) == null) await p.setString('b_last_auto', now.toIso8601String());
  } catch (_) {}
}

Future<bool> ensureStoragePermission() async {
  try {
    if (await Permission.manageExternalStorage.isGranted) return true;
    if ((await Permission.manageExternalStorage.request()).isGranted) return true;
    return (await Permission.storage.request()).isGranted;
  } catch (_) {
    return false;
  }
}

// ───────────── الثيم والتطبيق ─────────────
ThemeData buildTheme(Brightness b, bool amoled) {
  var cs = ColorScheme.fromSeed(seedColor: primaryColor, brightness: b).copyWith(secondary: secondaryColor);
  final black = b == Brightness.dark && amoled;
  if (black) {
    cs = cs.copyWith(
      surface: Colors.black, surfaceTint: Colors.transparent, surfaceContainerLowest: Colors.black,
      surfaceContainerLow: const Color(0xFF0A0A0A), surfaceContainer: const Color(0xFF111111),
      surfaceContainerHigh: const Color(0xFF181818), surfaceContainerHighest: const Color(0xFF202020),
    );
  }
  return ThemeData(
    useMaterial3: true, colorScheme: cs, scaffoldBackgroundColor: black ? Colors.black : null,
    appBarTheme: AppBarTheme(centerTitle: true, scrolledUnderElevation: 0, surfaceTintColor: Colors.transparent, backgroundColor: black ? Colors.black : null),
    snackBarTheme: SnackBarThemeData(behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
    inputDecorationTheme: InputDecorationTheme(border: OutlineInputBorder(borderRadius: BorderRadius.circular(16))),
    listTileTheme: ListTileThemeData(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
  );
}

const _delegates = <LocalizationsDelegate<dynamic>>[
  GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
];

class App extends StatefulWidget {
  const App({super.key, required this.prefs});
  final SharedPreferences prefs;
  @override State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  late final Settings s = Settings(widget.prefs);
  @override void dispose() { s.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) => ListenableBuilder(
        listenable: s,
        builder: (_, __) => MaterialApp(
          debugShowCheckedModeBanner: false, title: appName,
          locale: const Locale('ar'), supportedLocales: const [Locale('ar')],
          localizationsDelegates: _delegates, themeMode: s.mode,
          theme: buildTheme(Brightness.light, s.amoled),
          darkTheme: buildTheme(Brightness.dark, s.amoled),
          home: Home(prefs: widget.prefs, s: s),
        ),
      );
}

// ───────────── الشاشة الرئيسية ─────────────
class Home extends StatefulWidget {
  const Home({super.key, required this.prefs, required this.s});
  final SharedPreferences prefs;
  final Settings s;
  @override State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> with WidgetsBindingObserver {
  late List<Dhikr> list;
  late int sel, total;
  int spin = 0;
  Timer? _timer;
  String? _key;

  Settings get s => widget.s;
  SharedPreferences get p => widget.prefs;
  Dhikr get d => list[sel];
  int get beads => beadsFor(d.target);
  String n(int v) => digits(v, s.arabic);
  String _snap() => '${p.getString('list')}|${p.getInt('sel')}|${p.getInt('total')}';

  @override void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
    _start();
  }

  @override void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  void _start() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 800), (_) async {
      await p.reload();
      if (_snap() != _key && mounted) setState(_load);
    });
  }

  @override void didChangeAppLifecycleState(AppLifecycleState st) async {
    if (st == AppLifecycleState.resumed) {
      await p.reload();
      if (mounted) { setState(_load); _start(); }
      unawaited(checkAutoBackup());
    } else if (st == AppLifecycleState.paused) {
      _timer?.cancel();
    }
  }

  void _load() {
    list = loadDhikrList(p);
    sel = (p.getInt('sel') ?? 0).clamp(0, list.length - 1);
    total = p.getInt('total') ?? 0;
    spin = d.count % beads;
    _key = _snap();
  }

  void save() {
    p.setString('list', jsonEncode(list.map((e) => e.toJson()).toList()));
    p.setInt('sel', sel);
    p.setInt('total', total);
    _key = _snap();
  }

  void _tap() {
    var done = false;
    setState(() {
      d.count++; total++; spin++;
      if (d.count >= d.target) { d.count = 0; d.rounds++; done = true; }
      if (spin % beads != d.count % beads) spin = spin - spin % beads + d.count % beads;
    });
    if (s.vib) buzz(done);
    save();
    if (done) snack(context, 'أتممت ${n(d.target)} — تقبّل الله');
  }

  void _undo() {
    if (d.count == 0) return;
    setState(() { d.count--; total = math.max(0, total - 1); spin--; if (spin < 0) spin += beads; });
    save();
  }

  Future<void> _reset() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('تصفير العداد'), content: const Text('سيتم تصفير العدد والدورات للذكر الحالي.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('تصفير')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() { total = math.max(0, total - d.count - d.rounds * d.target); d.count = 0; d.rounds = 0; spin = 0; });
    save();
  }

  Future<void> _add() async {
    final r = await showDialog<Dhikr>(context: context, builder: (_) => const AddDialog());
    if (r == null || !mounted) return;
    setState(() { list.add(r); sel = list.length - 1; spin = 0; });
    save();
  }

  void _delete(int i, StateSetter setS) {
    if (list.length < 2) return;
    setState(() {
      list.removeAt(i);
      if (i < sel) { sel--; } else if (sel >= list.length) { sel = list.length - 1; }
      spin = d.count % beads;
    });
    setS(() {});
    save();
  }

  void _select(int i) { setState(() { sel = i; spin = d.count % beads; }); save(); }

  void _randomize() {
    if (list.length < 2) return;
    int i;
    do { i = math.Random().nextInt(list.length); } while (i == sel);
    _select(i);
  }

  void _openList() {
    showModalBottomSheet<void>(
      context: context, isScrollControlled: true, showDragHandle: true,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
        final cs = Theme.of(ctx).colorScheme;
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.75),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 16, 8),
                child: Row(children: [
                  Expanded(child: Text('الأذكار', style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700))),
                  FilledButton.tonalIcon(onPressed: () { Navigator.pop(ctx); _add(); }, icon: const Icon(Icons.add), label: const Text('إضافة')),
                ]),
              ),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true, padding: const EdgeInsets.fromLTRB(12, 0, 12, 12), itemCount: list.length,
                  itemBuilder: (_, i) {
                    final x = list[i], on = i == sel;
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: ListTile(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                        tileColor: on ? cs.secondaryContainer : cs.surfaceContainerLow,
                        textColor: on ? cs.onSecondaryContainer : null,
                        iconColor: on ? cs.onSecondaryContainer : cs.onSurfaceVariant,
                        leading: Icon(on ? Icons.radio_button_checked : Icons.radio_button_unchecked),
                        title: Text(x.text),
                        subtitle: Text('${n(x.count)} / ${n(x.target)} · الدورات ${n(x.rounds)}'),
                        trailing: list.length > 1 ? IconButton(tooltip: 'حذف', icon: const Icon(Icons.delete_outline), onPressed: () => _delete(i, setS)) : null,
                        onTap: () { _select(i); Navigator.pop(ctx); },
                      ),
                    );
                  },
                ),
              ),
            ]),
          ),
        );
      }),
    );
  }

  Widget _stat(IconData icon, String label, String value) {
    final cs = Theme.of(context).colorScheme, tt = Theme.of(context).textTheme;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(color: cs.surfaceContainer, borderRadius: BorderRadius.circular(24)),
        child: Column(children: [
          Icon(icon, size: 20, color: cs.primary),
          const SizedBox(height: 6),
          FittedBox(child: Text(value, style: tt.titleLarge?.copyWith(fontWeight: FontWeight.w700))),
          const SizedBox(height: 2),
          Text(label, style: tt.labelMedium?.copyWith(color: cs.onSurfaceVariant)),
        ]),
      ),
    );
  }

  Widget _action(IconData icon, String label, VoidCallback onTap) {
    final cs = Theme.of(context).colorScheme;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(20), onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 52, height: 52, decoration: BoxDecoration(color: cs.secondaryContainer, shape: BoxShape.circle), child: Icon(icon, color: cs.onSecondaryContainer)),
            const SizedBox(height: 6),
            Text(label, style: Theme.of(context).textTheme.labelMedium),
          ]),
        ),
      ),
    );
  }

  @override Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme, tt = Theme.of(context).textTheme;
    final progress = d.target <= 0 ? 0.0 : (d.count / d.target).clamp(0.0, 1.0);
    final sub = tt.labelMedium?.copyWith(color: cs.onSurfaceVariant);
    return Scaffold(
      appBar: AppBar(
        title: Text(appName, style: tt.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
        leading: IconButton(
          tooltip: 'الإعدادات', icon: const Icon(Icons.settings_outlined),
          onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => SettingsPage(s: s))),
        ),
        actions: [
          IconButton(
            tooltip: s.vib ? 'إيقاف الاهتزاز' : 'تشغيل الاهتزاز', icon: Icon(s.vib ? Icons.vibration : Icons.mobile_off_outlined),
            onPressed: () { s.update(vib: !s.vib); if (s.vib) buzz(false); },
          ),
          IconButton(
            tooltip: 'الزر العائم', icon: const Icon(Icons.bubble_chart_outlined),
            onPressed: () async {
              var on = false;
              try { on = await FlutterOverlayWindow.isActive(); } catch (_) {}
              if (mounted) toggleOverlay(context, !on);
            },
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(builder: (context, box) {
          final size = math.max(220.0, math.min(box.maxWidth - 64, 320.0));
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(children: [
                  Material(
                    color: cs.surfaceContainerHigh, borderRadius: BorderRadius.circular(28), clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: _openList,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
                        child: Column(children: [
                          Row(children: [
                            Icon(Icons.auto_awesome, size: 18, color: cs.secondary),
                            const SizedBox(width: 6),
                            Text('الذكر الحالي', style: tt.labelLarge?.copyWith(color: cs.onSurfaceVariant)),
                            const Spacer(),
                            Icon(Icons.unfold_more, color: cs.onSurfaceVariant),
                          ]),
                          const SizedBox(height: 12),
                          Text(d.text, textAlign: TextAlign.center, style: tt.headlineSmall?.copyWith(fontWeight: FontWeight.w700, height: 1.6)),
                          const SizedBox(height: 16),
                          LinearProgressIndicator(value: progress, minHeight: 8, borderRadius: BorderRadius.circular(8)),
                          const SizedBox(height: 8),
                          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                            Text('${n(d.count)} / ${n(d.target)}', style: sub),
                            Text('${n((progress * 100).round())}%', style: sub),
                          ]),
                        ]),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(shape: BoxShape.circle, color: cs.surfaceContainerLow),
                    child: Rosary(size: size, beads: beads, count: d.count, target: d.target, spin: spin, arabic: s.arabic, onTap: _tap),
                  ),
                  const SizedBox(height: 20),
                  Row(children: [
                    _stat(Icons.loop, 'الدورات', n(d.rounds)), const SizedBox(width: 10),
                    _stat(Icons.flag_outlined, 'الهدف', n(d.target)), const SizedBox(width: 10),
                    _stat(Icons.functions, 'المجموع', n(total)),
                  ]),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    decoration: BoxDecoration(color: cs.surfaceContainerLow, borderRadius: BorderRadius.circular(28)),
                    child: Row(children: [
                      _action(Icons.undo, 'تراجع', _undo), _action(Icons.add, 'إضافة', _add),
                      _action(Icons.shuffle, 'عشوائي', _randomize), _action(Icons.restart_alt, 'تصفير', _reset),
                    ]),
                  ),
                ]),
              ),
            ),
          );
        }),
      ),
    );
  }
}

// ───────────── الإعدادات وحول التطبيق ─────────────
String _unlockLabel(Settings s) {
  final l = loadDhikrList(s.p);
  return l.firstWhere((x) => x.id == s.unlockId, orElse: () => l.first).text;
}

Future<void> _pickUnlockDhikr(BuildContext c, Settings s) async {
  final r = await showDialog<String>(
    context: c,
    builder: (ctx) => SimpleDialog(
      title: const Text('اختر الذكر'),
      children: [for (final x in loadDhikrList(s.p)) SimpleDialogOption(onPressed: () => Navigator.pop(ctx, x.id), child: Text(x.text))],
    ),
  );
  if (r != null) s.update(unlockId: r);
}

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.s});
  final Settings s;

  Widget _sw(String t, String sub, bool v, ValueChanged<bool> f) => SwitchListTile(title: Text(t), subtitle: Text(sub), value: v, onChanged: f);

  @override Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('الإعدادات')),
        body: SafeArea(
          child: ListenableBuilder(
            listenable: s,
            builder: (context, _) => ListView(children: [
              const _Section('المظهر'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: SegmentedButton<ThemeMode>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: ThemeMode.system, label: Text('الجهاز')),
                    ButtonSegment(value: ThemeMode.light, label: Text('فاتح')),
                    ButtonSegment(value: ThemeMode.dark, label: Text('داكن')),
                  ],
                  selected: {s.mode}, onSelectionChanged: (v) => s.update(mode: v.first),
                ),
              ),
              _sw('أسود AMOLED', 'خلفية سوداء كاملة في الوضع الداكن', s.amoled, (v) => s.update(amoled: v)),
              const Divider(),
              const _Section('عام'),
              _sw('الأرقام العربية', s.arabic ? 'الأرقام تظهر بالشكل ٠١٢٣' : 'الأرقام تظهر بالشكل 0123', s.arabic, (v) => s.update(arabic: v)),
              _sw('الاهتزاز', 'اهتزاز عند كل تسبيحة، واهتزاز أقوى عند إتمام الدورة', s.vib, (v) { s.update(vib: v); if (v) buzz(false); }),
              const Divider(),
              const _Section('رسالة عند فتح القفل'),
              _sw('تفعيل الرسالة', 'يظهر ذكر عند كل فتح لقفل الشاشة', s.unlockOn, (v) async {
                s.update(unlockOn: v);
                await Future<void>.delayed(const Duration(milliseconds: 250));
                try { await syncService(s.p); } catch (_) {}
              }),
              if (s.unlockOn) ...[
                _sw('صوت الذكر', 'قراءة الذكر بصوت عند ظهوره (يحتاج صوتاً عربياً في الجهاز)', s.unlockSound, (v) => s.update(unlockSound: v)),
                _sw('ذكر عشوائي', 'يظهر ذكر مختلف من قائمتك في كل مرة', s.unlockRandom, (v) => s.update(unlockRandom: v)),
                if (!s.unlockRandom)
                  ListTile(
                    leading: const Icon(Icons.edit_note), title: const Text('الذكر المحدد'), subtitle: Text(_unlockLabel(s)),
                    trailing: const Icon(Icons.chevron_right), onTap: () => _pickUnlockDhikr(context, s),
                  ),
                ListTile(
                  leading: const Icon(Icons.play_circle_outline), title: const Text('تجربة الآن'),
                  subtitle: const Text('اعرض الرسالة فوراً للتأكد من عملها'),
                  onTap: () async {
                    final e = await showUnlockDhikr(force: true);
                    if (e != null && context.mounted) snack(context, e);
                  },
                ),
              ],
              const Divider(),
              const _Section('الزر العائم'),
              const _FloatTile(),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.backup_outlined), title: const Text('النسخ الاحتياطي والاسترداد'),
                subtitle: const Text('نسخ يدوي وتلقائي إلى مجلد تختاره'), trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => BackupPage(s: s))),
              ),
              ListTile(
                leading: const Icon(Icons.menu_book_outlined), title: const Text('دليل المستخدم'),
                subtitle: const Text('شرح طريقة استخدام المميزات'), trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const GuidePage())),
              ),
              ListTile(
                leading: const Icon(Icons.info_outline), title: const Text('حول التطبيق'), trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const AboutPage())),
              ),
            ]),
          ),
        ),
      );
}

// ───────────── صفحة دليل المستخدم ─────────────
class GuidePage extends StatelessWidget {
  const GuidePage({super.key});

  Widget _guideItem(IconData icon, String title, String desc) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              backgroundColor: primaryColor.withOpacity(0.1),
              child: Icon(icon, color: primaryColor),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Text(desc, style: const TextStyle(fontSize: 14, height: 1.5, color: Colors.grey)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('دليل المستخدم')),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 12),
        children: [
          _guideItem(
            Icons.touch_app,
            'التسبيح الأساسي',
            'اضغط على حبات المسبحة أو الدائرة الوسطى لزيادة العداد. عند اكتمال الهدف، سيصدر اهتزاز قوي وإشعار.',
          ),
          _guideItem(
            Icons.bubble_chart,
            'الزر العائم (Floating Button)',
            'يمكنك تفعيل زر عائم يظهر فوق جميع التطبيقات.\n• ضغطة قصيرة: تسبيح سريع.\n• ضغطة مطولة: تفتح قائمة لتغيير الذكر أو العودة للشاشة الرئيسية.',
          ),
          _guideItem(
            Icons.lock_open,
            'رسالة عند فتح القفل',
            'من الإعدادات، يمكنك تفعيل ميزة تظهر لك ذكرًا عشوائيًا أو محددًا كلما فتحت قفل شاشة هاتفك، لتذكيرك بالذكر.',
          ),
          _guideItem(
            Icons.backup,
            'النسخ الاحتياطي',
            'احفظ بياناتك بأمان. يمكنك النسخ يدويًا أو تلقائيًا (يوميًا) إلى مجلد تختاره في هاتفك، واستعادتها لاحقًا عند الحاجة.',
          ),
          _guideItem(
            Icons.settings,
            'تخصيص الأذكار',
            'اضغط على بطاقة الذكر الحالية لإدارة القائمة. يمكنك إضافة أذكار جديدة، تحديد الأهداف، وحذف الأذكار غير المرغوبة.',
          ),
        ],
      ),
    );
  }
}

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});
  @override Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('حول التطبيق')),
      body: Center(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Icon(Icons.favorite_rounded, size: 64, color: primaryColor),
          const SizedBox(height: 16),
          Text(appName, style: tt.headlineSmall),
          const SizedBox(height: 8),
          Text('الإصدار: $appVersion', style: tt.titleMedium),
          const SizedBox(height: 8),
          Text('تطوير بواسطة: $developerName', style: tt.bodyLarge),
          const SizedBox(height: 20),
          FilledButton.tonalIcon(
            onPressed: () async {
              await Clipboard.setData(const ClipboardData(text: accountsLink));
              if (context.mounted) snack(context, 'تم نسخ الرابط');
            },
            icon: const Icon(Icons.link), label: const Text('حساباتي'),
          ),
          const SizedBox(height: 8),
          SelectableText('mez.ink/mranass002/mranass002', textDirection: TextDirection.ltr, style: tt.bodySmall?.copyWith(color: Theme.of(context).colorScheme.primary)),
          const SizedBox(height: 32),
          Text('جميع الحقوق محفوظة © 2026', style: tt.bodySmall),
        ]),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.t);
  final String t;
  @override Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        child: Text(t, style: Theme.of(context).textTheme.labelLarge?.copyWith(color: primaryColor)),
      );
}

// ───────────── النسخ الاحتياطي: الصفحة ─────────────
class BackupPage extends StatefulWidget {
  const BackupPage({super.key, required this.s});
  final Settings s;
  @override State<BackupPage> createState() => _BackupPageState();
}

class _BackupPageState extends State<BackupPage> {
  bool busy = false;

  SharedPreferences get p => widget.s.p;
  String? get dir => p.getString('b_dir');
  bool get auto => p.getBool('b_auto') ?? false;
  int get mins => p.getInt('b_time') ?? 1320;
  void _msg(String t) { if (mounted) snack(context, t); }
  void _refresh() { if (mounted) setState(() {}); }

  Future<void> _pickDir() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      if (!await ensureStoragePermission()) {
        _msg('فعّل للتطبيق صلاحية «الوصول إلى كل الملفات» من إعدادات الجهاز ثم أعد المحاولة');
        return;
      }
      final d = await FilePicker.platform.getDirectoryPath();
      if (d == null) return;
      try {
        final f = File('$d/.rafik_test');
        await f.writeAsString('ok');
        await f.delete();
      } catch (_) {
        _msg('لا يمكن الكتابة في هذا المجلد، اختر مجلداً آخر');
        return;
      }
      await p.setString('b_dir', d);
      _msg('تم اختيار المجلد');
    } catch (_) {
      _msg('تعذر اختيار المجلد');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _backupNow() async {
    if (busy) return;
    if (dir == null) return _msg('اختر مجلد النسخ الاحتياطي أولاً');
    setState(() => busy = true);
    final err = await writeBackup(p, auto: false);
    if (mounted) setState(() => busy = false);
    _msg(err ?? 'تم حفظ النسخة الاحتياطية');
  }

  Future<void> _toggleAuto(bool v) async {
    if (v && dir == null) return _msg('اختر مجلد النسخ الاحتياطي أولاً');
    await p.setBool('b_auto', v);
    _refresh();
    try { await syncService(p); } catch (_) {}
  }

  Future<void> _pickTime() async {
    final r = await showTimePicker(context: context, initialTime: TimeOfDay(hour: mins ~/ 60, minute: mins % 60));
    if (r == null) return;
    await p.setInt('b_time', r.hour * 60 + r.minute);
    _refresh();
  }

  Future<void> _restore() async {
    if (busy) return;
    try {
      final r = await FilePicker.platform.pickFiles(type: FileType.any, withData: true);
      if (r == null || r.files.isEmpty) return;
      final f = r.files.first;
      final bytes = f.bytes ?? (f.path != null ? await File(f.path!).readAsBytes() : null);
      if (bytes == null) throw 'nofile';
      final j = jsonDecode(utf8.decode(bytes));
      if (j is! Map || j['app'] != 'rafik' || j['data'] is! Map) throw 'bad';
      final data = (j['data'] as Map).cast<String, dynamic>();
      final raw = data['list'];
      if (raw != null) {
        if (raw is! String) throw 'bad';
        final l = (jsonDecode(raw) as List).map((e) => Dhikr.fromJson(e as Map<String, dynamic>)).toList();
        if (l.isEmpty) throw 'bad';
      }
      if (!mounted) return;
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('استرداد النسخة'),
          content: const Text('سيتم استبدال الأذكار والعدادات والإعدادات الحالية بمحتوى هذه النسخة. هل تريد المتابعة؟'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء')),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('استرداد')),
          ],
        ),
      );
      if (ok != true) return;
      for (final k in _bKeys) {
        final v = data[k];
        if (v is bool) { await p.setBool(k, v); }
        else if (v is int) { await p.setInt(k, v); }
        else if (v is String) { await p.setString(k, v); }
      }
      widget.s.reloadFromPrefs();
      try { await syncService(p); } catch (_) {}
      _refresh();
      _msg('تم الاسترداد بنجاح');
    } catch (_) {
      _msg('الملف غير صالح أو تعذرت قراءته');
    }
  }

  @override Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final a = widget.s.arabic;
    final last = DateTime.tryParse(p.getString('b_last') ?? '');
    const btn = Size.fromHeight(48);
    const pad = EdgeInsets.symmetric(horizontal: 16, vertical: 4);
    return Scaffold(
      appBar: AppBar(title: const Text('النسخ الاحتياطي والاسترداد')),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.only(bottom: 24), children: [
          const _Section('النسخ اليدوي'),
          ListTile(
            leading: const Icon(Icons.folder_open), title: const Text('مجلد النسخ الاحتياطي'),
            subtitle: Text(dir ?? 'لم يتم اختيار مجلد', textDirection: TextDirection.ltr, textAlign: TextAlign.start),
            trailing: const Icon(Icons.chevron_right), onTap: _pickDir,
          ),
          Padding(
            padding: pad,
            child: FilledButton.icon(
              onPressed: busy ? null : _backupNow, icon: const Icon(Icons.backup), label: const Text('نسخ احتياطي الآن'),
              style: FilledButton.styleFrom(minimumSize: btn),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.history), title: const Text('آخر نسخة'),
            subtitle: Text(last == null ? '—' : adig('${last.year}/${_p2(last.month)}/${_p2(last.day)}  ${_p2(last.hour)}:${_p2(last.minute)}', a)),
          ),
          const Divider(),
          const _Section('النسخ التلقائي'),
          SwitchListTile(
            title: const Text('نسخ احتياطي تلقائي يومي'),
            subtitle: const Text('يُحفظ في المجلد المحدد، ويُبقي آخر 10 نسخ تلقائية'),
            value: auto, onChanged: _toggleAuto,
          ),
          ListTile(
            enabled: auto, leading: const Icon(Icons.schedule), title: const Text('وقت النسخ'),
            subtitle: Text(adig('${_p2(mins ~/ 60)}:${_p2(mins % 60)}', a)), onTap: auto ? _pickTime : null,
          ),
          const Divider(),
          const _Section('الاسترداد'),
          Padding(
            padding: pad,
            child: FilledButton.tonalIcon(
              onPressed: busy ? null : _restore, icon: const Icon(Icons.restore), label: const Text('استرداد من ملف نسخة احتياطية'),
              style: FilledButton.styleFrom(minimumSize: btn),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: Text(
              'يحفظ الملف الأذكار وعدّاداتها والإعدادات. اختيار مجلد خارجي يحتاج صلاحية «الوصول إلى كل الملفات». '
              'النسخ التلقائي يعمل عبر خدمة خلفية، وقد يتأخر قليلاً إن كان الهاتف في وضع السكون، ويُنفَّذ عند أول فتح للقفل أو للتطبيق.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.6),
            ),
          ),
        ]),
      ),
    );
  }
}

// ───────────── المسبحة ─────────────
class Rosary extends StatelessWidget {
  const Rosary({super.key, required this.size, required this.beads, required this.count, required this.target, required this.spin, required this.arabic, required this.onTap, this.onLongPress});
  final double size;
  final int beads, count, target, spin;
  final bool arabic;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final mini = size < 200;
    final fg = TextStyle(color: cs.onPrimaryContainer);
    return SizedBox.square(
      dimension: size,
      child: Stack(alignment: Alignment.center, children: [
        TweenAnimationBuilder<double>(
          tween: Tween<double>(end: spin.toDouble()), duration: const Duration(milliseconds: 200), curve: Curves.easeOut,
          builder: (_, v, __) => CustomPaint(size: Size.square(size), painter: BeadPainter(v, beads, count % beads, cs.primary, cs.secondaryContainer, cs.outlineVariant, cs.secondary)),
        ),
        Material(
          color: cs.primaryContainer, elevation: mini ? 1 : 4, shape: const CircleBorder(), clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap, onLongPress: onLongPress,
            child: SizedBox.square(
              dimension: size * 0.56,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: mini ? 8 : 16),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  FittedBox(child: Text(digits(count, arabic), style: fg.copyWith(fontSize: 72, fontWeight: FontWeight.bold))),
                  Text('من ${digits(target, arabic)}', style: fg.copyWith(fontSize: mini ? 10 : 14)),
                ]),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

class BeadPainter extends CustomPainter {
  BeadPainter(this.spin, this.beads, this.done, this.on, this.off, this.line, this.mark);
  final double spin;
  final int beads, done;
  final Color on, off, line, mark;

  @override void paint(Canvas canvas, Size size) {
    final mini = size.width < 200;
    final c = size.center(Offset.zero);
    final r = size.width / 2 - (mini ? 13.0 : 28.0);
    final step = 2 * math.pi / beads;
    final br = math.min(mini ? 6.0 : 15.0, math.pi * r / beads * 0.85);
    canvas.drawCircle(c, r, Paint()..color = line..style = PaintingStyle.stroke..strokeWidth = mini ? 2 : 3);
    for (var i = 0; i < beads; i++) {
      final a = -math.pi / 2 + (i - spin) * step;
      final p = c + Offset(math.cos(a), math.sin(a)) * r;
      canvas.drawCircle(p, br, Paint()..color = i < done ? on : off);
      canvas.drawCircle(p + Offset(-br * 0.3, -br * 0.3), br * 0.3, Paint()..color = Colors.white.withOpacity(0.28));
      if (i == done) canvas.drawCircle(p, br + 2, Paint()..color = mark..style = PaintingStyle.stroke..strokeWidth = mini ? 1.8 : 2.5);
    }
    final hw = mini ? 5.0 : 8.0, h = mini ? 7.0 : 11.0;
    canvas.drawPath(Path()..moveTo(c.dx - hw, 0)..lineTo(c.dx + hw, 0)..lineTo(c.dx, h)..close(), Paint()..color = mark);
  }

  @override bool shouldRepaint(covariant BeadPainter old) => true;
}

class AddDialog extends StatefulWidget {
  const AddDialog({super.key});
  @override State<AddDialog> createState() => _AddDialogState();
}

class _AddDialogState extends State<AddDialog> {
  final _t = TextEditingController();
  final _n = TextEditingController(text: '33');
  String? err;
  @override void dispose() { _t.dispose(); _n.dispose(); super.dispose(); }

  void _ok() {
    final t = _t.text.trim();
    final n = int.tryParse(toWestern(_n.text));
    if (t.isEmpty) return setState(() => err = 'اكتب نص الذكر');
    if (n == null || n < 1 || n > 100000) return setState(() => err = 'العدد من 1 إلى 100000');
    Navigator.pop(context, Dhikr(id: DateTime.now().microsecondsSinceEpoch.toString(), text: t, target: n));
  }

  @override Widget build(BuildContext context) => AlertDialog(
        title: const Text('إضافة ذكر'), scrollable: true,
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: _t, autofocus: true, minLines: 1, maxLines: 3, textInputAction: TextInputAction.next, decoration: const InputDecoration(labelText: 'نص الذكر')),
          const SizedBox(height: 12),
          TextField(
            controller: _n, keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9٠-٩]'))],
            decoration: InputDecoration(labelText: 'عدد التسبيحات (الهدف)', errorText: err),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          FilledButton(onPressed: _ok, child: const Text('إضافة')),
        ],
      );
}

// ───────────── الزر العائم ─────────────
Future<bool> toggleOverlay(BuildContext context, bool on) async {
  final m = ScaffoldMessenger.of(context);
  void say(String t) => m..hideCurrentSnackBar()..showSnackBar(SnackBar(content: Text(t)));
  final mq = MediaQuery.sizeOf(context);
  final shortest = math.min(mq.width, mq.height), longest = math.max(mq.width, mq.height);
  final dpr = MediaQuery.devicePixelRatioOf(context);
  try {
    if (!on) {
      await FlutterOverlayWindow.closeOverlay();
      say('تم إيقاف الزر العائم');
      return false;
    }
    var ok = await FlutterOverlayWindow.isPermissionGranted();
    if (!ok) ok = (await FlutterOverlayWindow.requestPermission()) ?? false;
    if (!ok) ok = await FlutterOverlayWindow.isPermissionGranted();
    if (!ok) {
      say('فعّل صلاحية "الظهور فوق التطبيقات" ثم أعد المحاولة');
      return false;
    }
    final pr = await SharedPreferences.getInstance();
    await pr.setDouble('sw', shortest);
    await pr.setDouble('sh', longest);
    final px = (compactFor(shortest) * dpr).round();
    await FlutterOverlayWindow.showOverlay(
      enableDrag: true, overlayTitle: appName, overlayContent: 'الزر العائم يعمل',
      flag: OverlayFlag.defaultFlag, alignment: OverlayAlignment.centerRight,
      visibility: NotificationVisibility.visibilityPublic, positionGravity: PositionGravity.none,
      height: px, width: px,
    );
    say('تم تشغيل الزر العائم');
    return true;
  } catch (_) {
    say('تعذر تشغيل الزر العائم');
    return false;
  }
}

class _FloatTile extends StatefulWidget {
  const _FloatTile();
  @override State<_FloatTile> createState() => _FloatTileState();
}

class _FloatTileState extends State<_FloatTile> {
  bool on = false;
  @override void initState() {
    super.initState();
    FlutterOverlayWindow.isActive().then((v) { if (mounted) setState(() => on = v); }).catchError((_) {});
  }
  @override Widget build(BuildContext context) => SwitchListTile(
        title: const Text('زر التسبيح العائم'), subtitle: const Text('منبثقة تظهر فوق التطبيقات الأخرى'), value: on,
        onChanged: (v) async { final r = await toggleOverlay(context, v); if (mounted) setState(() => on = r); },
      );
}

@pragma('vm:entry-point')
void overlayMain() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(MaterialApp(
    debugShowCheckedModeBanner: false, locale: const Locale('ar'), supportedLocales: const [Locale('ar')],
    localizationsDelegates: _delegates, theme: buildTheme(Brightness.dark, true), home: const OverlayBody(),
  ));
}

class OverlayBody extends StatefulWidget {
  const OverlayBody({super.key});
  @override State<OverlayBody> createState() => _OverlayBodyState();
}

class _OverlayBodyState extends State<OverlayBody> {
  SharedPreferences? p;
  List<Dhikr> list = [];
  int sel = 0, total = 0, spin = 0;
  bool ar = false, vib = true, open = false, switching = false;
  double sw = 360, sh = 720, winW = 0;
  OverlayPosition? saved;
  Timer? timer;
  DateTime lastWrite = DateTime.fromMillisecondsSinceEpoch(0), lastFix = DateTime.fromMillisecondsSinceEpoch(0);

  Dhikr? get d => list.isEmpty ? null : list[sel];
  int get compact => compactFor(sw);

  Future<void> _resizeWin(int w, int h, bool drag) async {
    try {
      await Function.apply(FlutterOverlayWindow.resizeOverlay, [w, h, drag]);
    } catch (_) {
      try { await Function.apply(FlutterOverlayWindow.resizeOverlay, [w, h]); } catch (_) {}
    }
  }

  @override void initState() {
    super.initState();
    _refresh();
    _normalize();
    timer = Timer.periodic(const Duration(milliseconds: 600), (_) { _refresh(); _fixStale(); });
  }

  @override void dispose() { timer?.cancel(); super.dispose(); }

  Future<void> _normalize() async {
    for (var i = 0; i < 2; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 350));
      if (!mounted) return;
      await _refresh();
      if (!open && !switching) await _resizeWin(compact, compact, true);
    }
  }

  Future<void> _fixStale() async {
    if (!mounted || switching || winW <= 0 || DateTime.now().difference(lastFix).inMilliseconds < 1500) return;
    if (open && winW <= sw * 0.6) {
      lastFix = DateTime.now();
      setState(() { open = false; switching = true; }); // ✅ تم التصحيح هنا
      await _resizeWin(compact, compact, true);
    } else if (!open && (winW - compact).abs() > 6) {
      lastFix = DateTime.now();
      await _resizeWin(compact, compact, true);
    }
  }

  void _align(Dhikr x) {
    final b = beadsFor(x.target);
    if (spin % b != x.count % b) spin = spin - spin % b + x.count % b;
  }

  Future<void> _refresh() async {
    p ??= await SharedPreferences.getInstance();
    bool recent() => DateTime.now().difference(lastWrite).inMilliseconds < 900;
    if (recent()) return;
    await p!.reload();
    if (recent() || !mounted) return;
    final q = p!, l = loadDhikrList(q);
    setState(() {
      list = l;
      sel = (q.getInt('sel') ?? 0).clamp(0, l.length - 1);
      total = q.getInt('total') ?? 0;
      ar = q.getBool('arabic') ?? false;
      vib = q.getBool('vib') ?? true;
      final w = q.getDouble('sw'), h = q.getDouble('sh');
      if (w != null && h != null && w > 0 && h > 0) {
        sw = w; sh = h;
      } else {
        try {
          final disp = WidgetsBinding.instance.platformDispatcher.displays.first;
          final z = disp.size / disp.devicePixelRatio;
          sw = math.min(z.width, z.height); sh = math.max(z.width, z.height);
        } catch (_) {}
      }
      if (d != null) _align(d!);
    });
  }

  Future<void> _tap() async {
    final x = d, q = p;
    if (x == null || q == null) return;
    var done = false;
    setState(() {
      x.count++; total++; spin++;
      if (x.count >= x.target) { x.count = 0; x.rounds++; done = true; }
      _align(x);
    });
    if (vib) buzz(done);
    lastWrite = DateTime.now();
    await q.setString('list', jsonEncode(list.map((e) => e.toJson()).toList()));
    await q.setInt('total', total);
    lastWrite = DateTime.now();
  }

  Future<void> _openPanel() async {
    if (open || switching) return;
    setState(() => switching = true);
    try {
      try { saved = await FlutterOverlayWindow.getOverlayPosition(); } catch (_) {}
      await FlutterOverlayWindow.moveOverlay(OverlayPosition(0, 0));
      await _resizeWin(sw.round(), sh.round(), false);
      await FlutterOverlayWindow.moveOverlay(OverlayPosition(0, 0));
    } catch (_) {}
    if (mounted) setState(() { open = true; switching = false; });
  }

  Future<void> _closePanel() async {
    if (!open || switching) return;
    setState(() { open = false; switching = true; }); // ✅ تم التصحيح هنا أيضاً
    try {
      await _resizeWin(compact, compact, true);
      if (saved != null) await FlutterOverlayWindow.moveOverlay(saved!);
    } catch (_) {}
    if (mounted) setState(() => switching = false);
  }

  Future<void> _select(int i) async {
    if (i < 0 || i >= list.length) return;
    setState(() { sel = i; _align(list[i]); });
    lastWrite = DateTime.now();
    await p?.setInt('sel', i);
    lastWrite = DateTime.now();
    await _closePanel();
  }

  Future<void> _random() async {
    if (list.length < 2) return;
    int i;
    do { i = math.Random().nextInt(list.length); } while (i == sel);
    await _select(i);
  }

  Future<void> _close() async {
    if (mounted) setState(() { open = false; switching = false; });
    try { await FlutterOverlayWindow.closeOverlay(); } catch (_) {}
  }

  Widget _compact() {
    final x = d;
    if (x == null) return const SizedBox(width: 150, height: 150);
    return SizedBox(
      width: 150, height: 150,
      child: Stack(alignment: Alignment.center, children: [
        Rosary(size: 124, beads: beadsFor(x.target), count: x.count, target: x.target, spin: spin, arabic: ar, onTap: _tap, onLongPress: _openPanel),
        Positioned(
          top: 0, right: 0,
          child: Material(
            color: Colors.redAccent, shape: const CircleBorder(), elevation: 2,
            child: InkWell(customBorder: const CircleBorder(), onTap: _close, child: const SizedBox(width: 32, height: 32, child: Icon(Icons.close, size: 20, color: Colors.white))),
          ),
        ),
      ]),
    );
  }

  Widget _panel() {
    final cw = math.min(sw * 0.88, 380.0), ch = math.min(sh * 0.6, 560.0);
    return Stack(children: [
      Positioned.fill(child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: _closePanel, child: const ColoredBox(color: Color(0x99000000)))),
      Center(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque, onTap: () {},
          child: SizedBox(
            width: cw, height: ch,
            child: Material(
              color: primaryColor, borderRadius: BorderRadius.circular(24), clipBehavior: Clip.antiAlias, elevation: 8,
              child: Column(children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 4, 0),
                  child: Row(children: [
                    const Expanded(child: Text('الأذكار', style: TextStyle(color: secondaryColor, fontSize: 16, fontWeight: FontWeight.bold))),
                    IconButton(tooltip: 'عشوائي', icon: const Icon(Icons.shuffle, color: Colors.white), onPressed: _random),
                    IconButton(tooltip: 'رجوع', icon: const Icon(Icons.close_fullscreen, color: Colors.white), onPressed: _closePanel),
                  ]),
                ),
                const Divider(height: 1, color: Colors.white24),
                Expanded(
                  child: ListView.builder(
                    itemCount: list.length,
                    itemBuilder: (_, i) {
                      final x = list[i];
                      return ListTile(
                        dense: true, selected: i == sel, selectedColor: secondaryColor, textColor: Colors.white, iconColor: Colors.white70,
                        leading: Icon(i == sel ? Icons.radio_button_checked : Icons.radio_button_unchecked),
                        title: Text(x.text, maxLines: 2, overflow: TextOverflow.ellipsis),
                        subtitle: Text('${digits(x.count, ar)} / ${digits(x.target, ar)}', style: const TextStyle(color: Colors.white60)),
                        onTap: () => _select(i),
                      );
                    },
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    ]);
  }

  @override Widget build(BuildContext context) => Material(
        type: MaterialType.transparency,
        child: LayoutBuilder(builder: (_, c) {
          if (c.maxWidth.isFinite) winW = c.maxWidth;
          return switching ? const SizedBox.shrink() : open ? _panel() : FittedBox(fit: BoxFit.contain, child: _compact());
        }),
      );
}