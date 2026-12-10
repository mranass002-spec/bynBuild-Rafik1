import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show DartPluginRegistrant, PlatformDispatcher;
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
const appVersion = '1.3.1';
const developerName = 'السيد انس';
const accountsLink = 'https://mez.ink/mranass002/mranass002';
const accountsShort = 'mez.ink/mranass002/mranass002';
const primaryColor = Color(0xFF2E4056);
const secondaryColor = Color(0xFFE9BB31);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  loadLang(prefs);
  try {
    await FlutterBackgroundService().configure(
      androidConfiguration: AndroidConfiguration(
        onStart: serviceMain, autoStart: false, isForegroundMode: true,
        initialNotificationTitle: appName, initialNotificationContent: tr('خدمة رَفِيق تعمل في الخلفية'),
        foregroundServiceNotificationId: 7010,
      ),
      iosConfiguration: IosConfiguration(autoStart: false),
    );
    await syncService(prefs);
  } catch (_) {}
  unawaited(checkAutoBackup());
  unawaited(cleanupTrash(prefs));
  runApp(App(prefs: prefs));
}

String _lang = 'ar';
String defaultLang() => PlatformDispatcher.instance.locale.languageCode == 'en' ? 'en' : 'ar';
void loadLang(SharedPreferences p) => _lang = p.getString('lang') ?? defaultLang();

String tr(String ar, [List<Object> a = const []]) {
  var s = _lang == 'en' ? (_en[ar] ?? ar) : ar;
  for (var i = 0; i < a.length; i++) { s = s.replaceAll('{$i}', '${a[i]}'); }
  return s;
}

final _en = <String, String>{
  'خدمة رَفِيق تعمل في الخلفية': 'Rafik is running in the background',
  'لا يوجد صوت عربي في الجهاز: ثبّت «خدمات الكلام من Google» وحمّل اللغة العربية': 'No Arabic voice found: install Google Speech Services and download Arabic',
  'فشل في تشغيل الصوت': 'Failed to play the audio',
  'خطأ في محرك الصوت: {0}': 'Speech engine error: {0}',
  'الأذكار': 'Dhikr list',
  'الذكر الحالي': 'Current dhikr',
  'من {0}': 'of {0}',
  'الدورات': 'Rounds',
  'الهدف': 'Target',
  'المجموع': 'Total',
  'الإعدادات': 'Settings',
  'إضافة': 'Add',
  'حذف': 'Delete',
  'تراجع': 'Undo',
  'عشوائي': 'Random',
  'تصفير': 'Reset',
  'تصفير العداد': 'Reset counter',
  'سيتم تصفير العدد والدورات للذكر الحالي.': 'The count and rounds of the current dhikr will be reset.',
  'إلغاء': 'Cancel',
  'أتممت {0} — تقبّل الله': 'Completed {0} — may Allah accept',
  'الأذكار والأدعية': 'Adhkar & Duas',
  'المجموعات': 'Groups',
  'مجموعة جديدة': 'New Group',
  'اسم المجموعة': 'Group Name',
  'أدخل اسم المجموعة': 'Enter group name',
  'لا توجد مجموعات بعد': 'No groups yet',
  'اضغط + لإنشاء مجموعة جديدة': 'Tap + to create a new group',
  'هل تريد حذف هذه المجموعة؟': 'Delete this group?',
  'هل تريد حذف «{0}»؟': 'Delete "{0}"?',
  'تعديل المجموعة': 'Edit Group',
  'إضافة ذكر للمجموعة': 'Add Dhikr to Group',
  'عدد التسبيحات': 'Count Target',
  'تم إعادة تعيين العداد': 'Counter reset',
  'تصفير العدادات': 'Reset all counters',
  'سيتم تصفير جميع العدادات في هذه المجموعة.': 'All counters in this group will be reset.',
  'سيتم تصفير العداد لهذا الذكر.': 'This dhikr counter will be reset.',
  'ذكر': 'Dhikr',
  'دعاء': 'Dua',
  'عنوان': 'Title',
  'نص': 'Text',
  'املأ العنوان والنص': 'Fill in the title and text',
  'تعديل': 'Edit',
  'حفظ': 'Save',
  'نسخ': 'Copy',
  'تم النسخ': 'Copied',
  'أذكار': 'Adhkar',
  'أدعية': 'Duas',
  'الكل': 'All',
  'لا يوجد أذكار في هذه المجموعة': 'No dhikr in this group',
  'لا يوجد شيء هنا بعد': 'Nothing here yet',
  'أضف ذكراً': 'Add a dhikr',
  'عدد': 'Count',
  'إتمام': 'Complete',
  'اضغط للعد': 'Tap to count',
  'المهملات': 'Trash',
  'سلة المهملات': 'Trash bin',
  'العناصر المحذوفة': 'Deleted items',
  'عناصر محذوفة': 'deleted items',
  'لا توجد عناصر في المهملات': 'Nothing in trash',
  'لا توجد عناصر': 'No items',
  'استعادة': 'Restore',
  'استعادة الكل': 'Restore all',
  'تم استعادة الكل': 'All restored',
  'حذف نهائي': 'Permanent delete',
  'هل تريد حذف هذا العنصر نهائياً؟': 'Permanently delete this item?',
  'تم الحذف نهائياً': 'Permanently deleted',
  'تم الاستعادة': 'Restored',
  'تفريغ المهملات': 'Empty trash',
  'تفريغ': 'Empty',
  'تم تفريغ المهملات': 'Trash emptied',
  'هل تريد تفريغ سلة المهملات؟': 'Empty the trash bin?',
  'سيتم حذف {0} عنصر نهائياً': '{0} items will be permanently deleted',
  'حذف تلقائي بعد 30 يوم': 'Auto-delete after 30 days',
  'تم نقله للمهملات': 'Moved to trash',
  'تصفير عدّاد': 'Counter reset',
  'المظهر واللغة': 'Appearance & Language',
  'اختر السمة واللغة المفضلة': 'Choose preferred theme and language',
  'التفاعل والتنبيهات': 'Interaction & Alerts',
  'إدارة الاهتزاز ورسائل القفل': 'Manage vibration and lock screen messages',
  'مميزات إضافية': 'Extra Features',
  'الزر العائم والنسخ الاحتياطي والمهملات': 'Floating button, backup and trash',
  'حول ومساعدة': 'About & Help',
  'دليل الاستخدام ومعلومات التطبيق': 'User guide and app info',
  'اللغة': 'Language',
  'سمة التطبيق': 'App Theme',
  'عام': 'General',
  'الجهاز': 'System',
  'فاتح': 'Light',
  'داكن': 'Dark',
  'أزرق فاتح': 'Light blue',
  'أسود AMOLED': 'AMOLED black',
  'خلفية سوداء كاملة في الوضع الداكن': 'Pure black background in dark mode',
  'الأرقام العربية': 'Arabic numerals',
  'الأرقام تظهر بالشكل ٠١٢٣': 'Numbers are shown as ٠١٢٣',
  'الأرقام تظهر بالشكل 0123': 'Numbers are shown as 0123',
  'الاهتزاز': 'Vibration',
  'اهتزاز عند كل تسبيحة، واهتزاز أقوى عند إتمام الدورة': 'Vibrate on every count, stronger when a round completes',
  'رسالة عند فتح القفل': 'Message on unlock',
  'يظهر ذكر عند كل فتح لقفل الشاشة': 'Shows a dhikr every time you unlock the screen',
  'صوت الذكر': 'Dhikr audio',
  'قراءة الذكر بصوت عند ظهوره (يحتاج صوتاً عربياً في الجهاز)': 'Reads the dhikr aloud (needs an Arabic voice on the device)',
  'ذكر عشوائي': 'Random dhikr',
  'يظهر ذكر مختلف من قائمتك في كل مرة': 'A different dhikr from your list each time',
  'الذكر المحدد': 'Selected dhikr',
  'اختر الذكر': 'Choose dhikr',
  'تجربة الآن': 'Try now',
  'اعرض الرسالة فوراً للتأكد من عملها': 'Show the message now to check it works',
  'زر التسبيح العائم': 'Floating tasbih button',
  'منبثقة تظهر فوق التطبيقات الأخرى': 'A pop-up shown over other apps',
  'النسخ الاحتياطي والاسترداد': 'Backup & restore',
  'نسخ يدوي وتلقائي إلى مجلد تختاره': 'Manual and automatic backup to a folder you choose',
  'لا يوجد مجلد': 'No folder selected',
  'تعذرت الكتابة في المجلد، تحقق من صلاحية الوصول إلى الملفات': 'Could not write to the folder; check file access permission',
  'مجلد النسخ الاحتياطي': 'Backup folder',
  'آخر نسخة': 'Last backup',
  'نسخ احتياطي الآن': 'Back up now',
  'اختر مجلد النسخ الاحتياطي أولاً': 'Choose a backup folder first',
  'تم حفظ النسخة الاحتياطية': 'Backup saved',
  'تم اختيار المجلد': 'Folder selected',
  'تعذر اختيار المجلد': 'Could not choose the folder',
  'النسخ التلقائي': 'Automatic backup',
  'نسخ احتياطي تلقائي يومي': 'Daily automatic backup',
  'يُحفظ في المجلد المحدد، ويُبقي آخر 10 نسخ تلقائية': 'Saved to the chosen folder; keeps the last 10 automatic copies',
  'وقت النسخ': 'Backup time',
  'الاسترداد': 'Restore',
  'استرداد من ملف نسخة احتياطية': 'Restore from a backup file',
  'استرداد النسخة': 'Restore backup',
  'سيتم استبدال الأذكار والعدادات والإعدادات الحالية بمحتوى هذه النسخة. هل تريد المتابعة؟': 'Your current dhikr, counters and settings will be replaced with this backup. Continue?',
  'تم الاسترداد بنجاح': 'Restored successfully',
  'الملف غير صالح أو تعذرت قراءته': 'Invalid or unreadable file',
  'يحفظ الملف الأذكار وعدّاداتها والإعدادات. اختيار مجلد خارجي يحتاج صلاحية «الوصول إلى كل الملفات».': 'The file stores your dhikr, their counters and settings. Choosing an external folder needs the "All files access" permission.',
  'النسخ التلقائي يعمل عبر خدمة خلفية، وقد يتأخر قليلاً إن كان الهاتف في وضع السكون، ويُنفَّذ عند أول فتح للقفل أو للتطبيق.': 'Automatic backup runs through a background service. It may be delayed while the phone sleeps and runs at the next unlock or app open.',
  'فعّل للتطبيق صلاحية «الوصول إلى كل الملفات» من إعدادات الجهاز ثم أعد المحاولة': 'Enable "All files access" for the app in device settings, then try again',
  'لا يمكن الكتابة في هذا المجلد، اختر مجلداً آخر': 'Cannot write to this folder; choose another one',
  'دليل المستخدم': 'User guide',
  'شرح طريقة استخدام المميزات': 'How to use the features',
  'حول التطبيق': 'About',
  'التسبيح الأساسي': 'Basic counting',
  'اضغط على الدائرة الوسطى لزيادة العداد. عند اكتمال الهدف يصدر اهتزاز قوي ورسالة.': 'Tap the center circle to increase the counter. When the target is reached you get a strong vibration and a message.',
  'الزر العائم (Floating Button)': 'Floating button',
  'فعّل زراً عائماً يظهر فوق جميع التطبيقات.\n• ضغطة قصيرة: تسبيح سريع.\n• ضغطة مطولة: تفتح قائمة لتغيير الذكر.': 'Enable a floating button over all apps.\n• Short press: count quickly.\n• Long press: opens a list to change the dhikr.',
  'من الإعدادات فعّل ميزة تعرض ذكراً عشوائياً أو محدداً كلما فتحت قفل هاتفك، لتذكيرك بالذكر.': 'From Settings, turn on a reminder that shows a random or chosen dhikr each time you unlock your phone.',
  'احفظ بياناتك بأمان: انسخ يدوياً أو تلقائياً (يومياً) إلى مجلد تختاره، واستعدها عند الحاجة.': 'Keep your data safe: back up manually or automatically (daily) to a folder you choose, and restore it any time.',
  'تخصيص الأذكار': 'Customize dhikr',
  'اضغط على بطاقة الذكر الحالي لإدارة القائمة: أضف أذكاراً جديدة وحدد أهدافها واحذف ما لا تريده.': 'Tap the current dhikr card to manage the list: add new dhikr, set targets, and delete what you do not need.',
  'اختر الوضع الفاتح أو الداكن أو AMOLED أو الأزرق الفاتح، والعربية أو الإنجليزية. يتزامن المظهر مع الزر العائم.': 'Choose light, dark, AMOLED or light blue, and Arabic or English. The theme also applies to the floating button.',
  'أنشئ مجموعات (مثل أذكار الصباح) وأضف الأذكار والأدعية لكل مجموعة مع عدّاد مستقل. اضغط على النص أو زر (عدد) للعد.': 'Create groups (like Morning Adhkar) and add adhkar/duas to each group with an independent counter. Tap the text or the (Count) button to count.',
  'كل ما تحذفه أو تصفره ينتقل إلى سلة المهملات. استعده أو احذفه نهائياً، ويُحذف تلقائياً بعد 30 يوماً.': 'Everything you delete or reset goes to the trash bin. Restore it or delete it permanently; it auto-deletes after 30 days.',
  'الإصدار: {0}': 'Version: {0}',
  'تطوير بواسطة: {0}': 'Developed by: {0}',
  'حساباتي': 'My accounts',
  'تم نسخ الرابط': 'Link copied',
  'جميع الحقوق محفوظة © 2026': 'All rights reserved © 2026',
  'تم إيقاف الزر العائم': 'Floating button stopped',
  'فعّل صلاحية "الظهور فوق التطبيقات" ثم أعد المحاولة': 'Enable the "Display over other apps" permission and try again',
  'الزر العائم يعمل': 'Floating button is running',
  'تم تشغيل الزر العائم': 'Floating button started',
  'تعذر تشغيل الزر العائم': 'Could not start the floating button',
  'رجوع': 'Back',
  'إضافة ذكر': 'Add dhikr',
  'نص الذكر': 'Dhikr text',
  'عدد التسبيحات (الهدف)': 'Count (target)',
  'اكتب نص الذكر': 'Enter the dhikr text',
  'العدد من 1 إلى 100000': 'Number must be 1 to 100000',
  'إيقاف الاهتزاز': 'Turn vibration off',
  'تشغيل الاهتزاز': 'Turn vibration on',
  'الزر العائم': 'Floating button',
  'استرداد': 'Restore',
  'مجموعة': 'Group',
  'عنصر': 'Item',
  'نوع': 'Type',
  'تاريخ الحذف': 'Deleted at',
  'أيام متبقية': 'Days left',
  'الإحصائيات': 'Statistics',
  'عرض إحصائيات التسبيح': 'View dhikr statistics',
  'إجمالي التسبيحات': 'Total dhikr count',
  'أكثر ذكر': 'Most used dhikr',
  'لا توجد بيانات': 'No data available',
  'لا توجد نتائج': 'No results found',
  'ابحث في المجموعات والأذكار': 'Search in groups and dhikr',
};

const _ad = '٠١٢٣٤٥٦٧٨٩';
String adig(String s, bool a) => a ? s.replaceAllMapped(RegExp(r'\d'), (m) => _ad[int.parse(m[0]!)]) : s;
String digits(int v, bool a) => adig('$v', a);
String toWestern(String s) => s.replaceAllMapped(RegExp('[٠-٩]'), (m) => '${_ad.indexOf(m[0]!)}');
String _p2(int v) => v.toString().padLeft(2, '0');
void snack(BuildContext c, String t) => ScaffoldMessenger.of(c)..hideCurrentSnackBar()..showSnackBar(SnackBar(content: Text(t)));
int beadsFor(int target) => target <= 40 ? math.max(target, 6) : 33;
int compactFor(double shortestDp) => (shortestDp * 0.36).clamp(110.0, 170.0).round();
Future<bool> confirm(BuildContext c, String title, String body, String ok) async =>
    await showDialog<bool>(
      context: c,
      builder: (x) => AlertDialog(title: Text(title), content: Text(body), actions: [
        TextButton(onPressed: () => Navigator.pop(x, false), child: Text(tr('إلغاء'))),
        FilledButton(onPressed: () => Navigator.pop(x, true), child: Text(ok)),
      ]),
    ) ?? false;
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
  late int theme;
  late String lang;
  late bool amoled, arabic, vib, unlockOn, unlockSound, unlockRandom;
  String? unlockId;
  void _read() {
    theme = (p.getInt('theme') ?? 0).clamp(0, 3);
    lang = p.getString('lang') ?? defaultLang();
    _lang = lang;
    amoled = p.getBool('amoled') ?? true;
    arabic = p.getBool('arabic') ?? false;
    vib = p.getBool('vib') ?? true;
    unlockOn = p.getBool('u_on') ?? false;
    unlockSound = p.getBool('u_snd') ?? false;
    unlockRandom = p.getBool('u_rand') ?? true;
    unlockId = p.getString('u_id');
  }
  void reloadFromPrefs() { _read(); notifyListeners(); }
  void update({int? theme, String? lang, bool? amoled, bool? arabic, bool? vib, bool? unlockOn, bool? unlockSound, bool? unlockRandom, String? unlockId}) {
    if (theme != null) { this.theme = theme; p.setInt('theme', theme); }
    if (lang != null) { this.lang = lang; _lang = lang; p.setString('lang', lang); }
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

class ZikrItem {
  ZikrItem({required this.id, required this.title, required this.text, required this.type, this.target = 33, this.count = 0, this.rounds = 0});
  final String id;
  final String title;
  final String text;
  final int type;
  int target;
  int count;
  int rounds;
  Map<String, dynamic> toJson() => {
    'id': id, 'title': title, 'text': text, 'type': type,
    'target': target, 'count': count, 'rounds': rounds,
  };
  factory ZikrItem.fromJson(Map<String, dynamic> j) => ZikrItem(
    id: j['id'] as String,
    title: j['title'] as String? ?? '',
    text: j['text'] as String,
    type: j['type'] as int? ?? 0,
    target: j['target'] as int? ?? 33,
    count: j['count'] as int? ?? 0,
    rounds: j['rounds'] as int? ?? 0,
  );
}

class DhikrGroup {
  DhikrGroup({required this.id, required this.title, required this.icon, List<ZikrItem>? items})
      : items = items ?? [];
  final String id;
  final String title;
  final String icon;
  final List<ZikrItem> items;
  Map<String, dynamic> toJson() => {
    'id': id, 'title': title, 'icon': icon,
    'items': items.map((e) => e.toJson()).toList(),
  };
  factory DhikrGroup.fromJson(Map<String, dynamic> j) => DhikrGroup(
    id: j['id'] as String,
    title: j['title'] as String,
    icon: j['icon'] as String? ?? 'menu_book',
    items: (j['items'] as List? ?? []).map((e) => ZikrItem.fromJson(e as Map<String, dynamic>)).toList(),
  );
}

class TrashItem {
  TrashItem({required this.id, required this.type, required this.data, required this.deletedAt, this.groupTitle});
  final String id;
  final String type;
  final Map<String, dynamic> data;
  final String deletedAt;
  final String? groupTitle;
  Map<String, dynamic> toJson() => {
    'id': id, 'type': type, 'data': data, 'deletedAt': deletedAt, 'groupTitle': groupTitle,
  };
  factory TrashItem.fromJson(Map<String, dynamic> j) => TrashItem(
    id: j['id'] as String,
    type: j['type'] as String,
    data: Map<String, dynamic>.from(j['data'] as Map),
    deletedAt: j['deletedAt'] as String,
    groupTitle: j['groupTitle'] as String?,
  );
  int get daysLeft {
    final deleted = DateTime.tryParse(deletedAt);
    if (deleted == null) return 30;
    final expires = deleted.add(const Duration(days: 30));
    return math.max(0, expires.difference(DateTime.now()).inDays);
  }
}

List<TrashItem> loadTrash(SharedPreferences p) {
  final raw = p.getString('trash');
  if (raw == null) return [];
  try {
    return (jsonDecode(raw) as List).map((e) => TrashItem.fromJson(e as Map<String, dynamic>)).toList();
  } catch (_) { return []; }
}

void saveTrash(SharedPreferences p, List<TrashItem> trash) {
  p.setString('trash', jsonEncode(trash.map((e) => e.toJson()).toList()));
}

Future<void> cleanupTrash(SharedPreferences p) async {
  final trash = loadTrash(p);
  final now = DateTime.now();
  trash.removeWhere((item) {
    final deleted = DateTime.tryParse(item.deletedAt);
    if (deleted == null) return false;
    return now.difference(deleted).inDays >= 30;
  });
  saveTrash(p, trash);
}

void addToTrash(SharedPreferences p, TrashItem item) {
  final trash = loadTrash(p);
  trash.insert(0, item);
  saveTrash(p, trash);
}

List<DhikrGroup> defaultAdhkarGroups() => [];

List<DhikrGroup> loadAdhkarGroups(SharedPreferences p) {
  final raw = p.getString('adhkar_groups');
  if (raw == null) return defaultAdhkarGroups();
  try {
    final l = (jsonDecode(raw) as List).map((e) => DhikrGroup.fromJson(e as Map<String, dynamic>)).toList();
    return l.isEmpty ? defaultAdhkarGroups() : l;
  } catch (_) { return defaultAdhkarGroups(); }
}

void saveAdhkarGroups(SharedPreferences p, List<DhikrGroup> groups) {
  p.setString('adhkar_groups', jsonEncode(groups.map((e) => e.toJson()).toList()));
}

class SettingsGroup extends StatelessWidget {
  final List<Widget> children;
  const SettingsGroup({super.key, required this.children});
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      decoration: BoxDecoration(color: cs.surfaceContainerLow, borderRadius: BorderRadius.circular(16)),
      child: Column(children: children),
    );
  }
}

class SettingsItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool showDivider;
  const SettingsItem({super.key, required this.icon, required this.title, this.subtitle, this.trailing, this.onTap, this.showDivider = true});
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Column(
          children: [
            ListTile(
              leading: Icon(icon, color: cs.primary, size: 24),
              title: Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
              subtitle: subtitle != null ? Text(subtitle!, style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13)) : null,
              trailing: trailing ?? (onTap != null ? Icon(Icons.chevron_right, color: cs.onSurfaceVariant, size: 20) : null),
              contentPadding: const EdgeInsetsDirectional.fromSTEB(16, 4, 12, 4),
            ),
            if (showDivider) Divider(height: 1, indent: 60, color: cs.outlineVariant.withOpacity(0.4)),
          ],
        ),
      ),
    );
  }
}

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
Future<String?> _speak(String text) async {
  String? lang;
  try {
    await _tts.stop();
    await _tts.setVolume(1.0);
    await _tts.setSpeechRate(0.45);
    await _tts.setPitch(1.0);
    for (final l in const ['ar-SA', 'ar-EG', 'ar-AE', 'ar']) {
      final r = await _tts.isLanguageAvailable(l);
      if (r == true || r == 1) { lang = l; break; }
    }
    if (lang == null) {
      final all = await _tts.getLanguages;
      if (all is List) {
        for (final l in all) {
          if ('$l'.toLowerCase().startsWith('ar')) { lang = '$l'; break; }
        }
      }
    }
    await _tts.setLanguage(lang ?? 'ar');
    final r = await _tts.speak(text);
    if (r == 1 || r == true) return null;
    return tr(lang == null ? 'لا يوجد صوت عربي في الجهاز: ثبّت «خدمات الكلام من Google» وحمّل اللغة العربية' : 'فشل في تشغيل الصوت');
  } catch (e) {
    return tr('خطأ في محرك الصوت: {0}', [e]);
  }
}

Future<String?> showUnlockDhikr({bool force = false}) async {
  try {
    final p = await SharedPreferences.getInstance();
    await p.reload();
    if (!force && !(p.getBool('u_on') ?? false)) return null;
    final l = loadDhikrList(p);
    final id = p.getString('u_id');
    final x = (p.getBool('u_rand') ?? true)
        ? l[math.Random().nextInt(l.length)]
        : l.firstWhere((e) => e.id == id, orElse: () => l[(p.getInt('sel') ?? 0).clamp(0, l.length - 1)]);
    await Fluttertoast.showToast(msg: x.text, toastLength: Toast.LENGTH_LONG, gravity: ToastGravity.BOTTOM);
    final err = (p.getBool('u_snd') ?? false) ? await _speak(x.text) : null;
    return force ? err : null;
  } catch (_) { return null; }
}

const _bKeys = ['list', 'sel', 'total', 'theme', 'lang', 'amoled', 'arabic', 'vib', 'u_on', 'u_snd', 'u_rand', 'u_id', 'adhkar_groups', 'trash'];
Future<String?> writeBackup(SharedPreferences p, {required bool auto}) async {
  final dir = p.getString('b_dir');
  if (dir == null || dir.isEmpty) return tr('لا يوجد مجلد');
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
    return tr('تعذرت الكتابة في المجلد، تحقق من صلاحية الوصول إلى الملفات');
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
  } catch (_) { return false; }
}

ThemeMode modeOf(int theme) => theme == 0 ? ThemeMode.system : theme == 2 ? ThemeMode.dark : ThemeMode.light;
ThemeData buildTheme(Brightness b, bool amoled, {bool blue = false}) {
  var cs = ColorScheme.fromSeed(seedColor: blue ? const Color(0xFF3AA9E6) : primaryColor, brightness: b).copyWith(secondary: secondaryColor);
  final black = b == Brightness.dark && amoled;
  if (black) {
    cs = cs.copyWith(
      surface: Colors.black, surfaceTint: Colors.transparent, surfaceContainerLowest: Colors.black,
      surfaceContainerLow: const Color(0xFF0A0A0A), surfaceContainer: const Color(0xFF111111),
      surfaceContainerHigh: const Color(0xFF181818), surfaceContainerHighest: const Color(0xFF202020),
    );
  } else if (blue) {
    cs = cs.copyWith(
      primary: const Color(0xFF0288D1), onPrimary: Colors.white,
      primaryContainer: const Color(0xFFB3E5FC), onPrimaryContainer: const Color(0xFF01344F),
      surface: const Color(0xFFEAF6FE), surfaceTint: Colors.transparent, surfaceContainerLowest: Colors.white,
      surfaceContainerLow: const Color(0xFFF4FAFF), surfaceContainer: const Color(0xFFE3F2FD),
      surfaceContainerHigh: const Color(0xFFD6ECFB), surfaceContainerHighest: const Color(0xFFC9E6F9),
    );
  }
  final bg = black ? Colors.black : (blue ? const Color(0xFFEAF6FE) : null);
  return ThemeData(
    useMaterial3: true, colorScheme: cs, scaffoldBackgroundColor: bg,
    appBarTheme: AppBarTheme(centerTitle: true, scrolledUnderElevation: 0, surfaceTintColor: Colors.transparent, backgroundColor: bg),
    snackBarTheme: SnackBarThemeData(behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
    inputDecorationTheme: InputDecorationTheme(border: OutlineInputBorder(borderRadius: BorderRadius.circular(16))),
    listTileTheme: ListTileThemeData(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
  );
}

const _delegates = <LocalizationsDelegate<dynamic>>[
  GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
];
Widget themedApp({required int theme, required bool amoled, required String lang, required Widget home}) => MaterialApp(
  debugShowCheckedModeBanner: false, title: appName,
  locale: Locale(lang), supportedLocales: const [Locale('ar'), Locale('en')],
  localizationsDelegates: _delegates, themeMode: modeOf(theme),
  theme: buildTheme(Brightness.light, amoled, blue: theme == 3),
  darkTheme: buildTheme(Brightness.dark, amoled),
  home: home,
);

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
    builder: (_, __) => themedApp(theme: s.theme, amoled: s.amoled, lang: s.lang, home: Home(prefs: widget.prefs, s: s)),
  );
}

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
  
  final _counterNotifier = ValueNotifier<int>(0);
  final _roundsNotifier = ValueNotifier<int>(0);
  final _totalNotifier = ValueNotifier<int>(0);
  final _progressNotifier = ValueNotifier<double>(0.0);
  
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
    _counterNotifier.dispose();
    _roundsNotifier.dispose();
    _totalNotifier.dispose();
    _progressNotifier.dispose();
    super.dispose();
  }
  void _start() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) async {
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
    _counterNotifier.value = d.count;
    _roundsNotifier.value = d.rounds;
    _totalNotifier.value = total;
    _progressNotifier.value = d.target <= 0 ? 0.0 : (d.count / d.target).clamp(0.0, 1.0);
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
    _counterNotifier.value = d.count;
    _roundsNotifier.value = d.rounds;
    _totalNotifier.value = total;
    _progressNotifier.value = d.target <= 0 ? 0.0 : (d.count / d.target).clamp(0.0, 1.0);
    if (s.vib) buzz(done);
    save();
    if (done) snack(context, tr('أتممت {0} — تقبّل الله', [n(d.target)]));
  }
  void _undo() {
    if (d.count == 0) return;
    setState(() { d.count--; total = math.max(0, total - 1); spin--; if (spin < 0) spin += beads; });
    _counterNotifier.value = d.count;
    _roundsNotifier.value = d.rounds;
    _totalNotifier.value = total;
    _progressNotifier.value = d.target <= 0 ? 0.0 : (d.count / d.target).clamp(0.0, 1.0);
    save();
  }
  Future<void> _reset() async {
    if (!await confirm(context, tr('تصفير العداد'), tr('سيتم تصفير العدد والدورات للذكر الحالي.'), tr('تصفير')) || !mounted) return;
    final delta = d.count + d.rounds * d.target;
    if (d.count > 0 || d.rounds > 0) {
      addToTrash(p, TrashItem(
        id: 'trash_${DateTime.now().microsecondsSinceEpoch}',
        type: 'dhikr_reset',
        data: {...d.toJson(), 'prevCount': d.count, 'prevRounds': d.rounds, 'prevTotalDelta': delta},
        deletedAt: DateTime.now().toIso8601String(),
      ));
    }
    setState(() { total = math.max(0, total - delta); d.count = 0; d.rounds = 0; spin = 0; });
    _counterNotifier.value = 0;
    _roundsNotifier.value = 0;
    _totalNotifier.value = total;
    _progressNotifier.value = 0.0;
    save();
    if (mounted) snack(context, tr('تم نقله للمهملات'));
  }
  Future<void> _add() async {
    final r = await showDialog<Dhikr>(context: context, builder: (_) => const AddDialog());
    if (r == null || !mounted) return;
    setState(() { list.add(r); sel = list.length - 1; spin = 0; });
    save();
  }
  void _delete(int i, StateSetter setS) {
    if (list.length < 2) return;
    addToTrash(p, TrashItem(
      id: 'trash_${DateTime.now().microsecondsSinceEpoch}',
      type: 'dhikr',
      data: list[i].toJson(),
      deletedAt: DateTime.now().toIso8601String(),
    ));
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
                  Expanded(child: Text(tr('الأذكار'), style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700))),
                  FilledButton.tonalIcon(onPressed: () { Navigator.pop(ctx); _add(); }, icon: const Icon(Icons.add), label: Text(tr('إضافة'))),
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
                        subtitle: Text('${n(x.count)} / ${n(x.target)} · ${tr('الدورات')} ${n(x.rounds)}'),
                        trailing: list.length > 1 ? IconButton(tooltip: tr('حذف'), icon: const Icon(Icons.delete_outline), onPressed: () => _delete(i, setS)) : null,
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
    final sub = tt.labelMedium?.copyWith(color: cs.onSurfaceVariant);
    return Scaffold(
      appBar: AppBar(
        title: Text(appName, style: tt.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
        leading: IconButton(
          tooltip: tr('الإعدادات'), icon: const Icon(Icons.settings_outlined),
          onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => SettingsPage(s: s))),
        ),
        actions: [
          IconButton(
            tooltip: tr('الأذكار والأدعية'), icon: const Icon(Icons.menu_book_outlined),
            onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => AdhkarPage(prefs: p))),
          ),
          IconButton(
            tooltip: tr(s.vib ? 'إيقاف الاهتزاز' : 'تشغيل الاهتزاز'), icon: Icon(s.vib ? Icons.vibration : Icons.mobile_off_outlined),
            onPressed: () { s.update(vib: !s.vib); if (s.vib) buzz(false); },
          ),
          IconButton(
            tooltip: tr('الزر العائم'), icon: const Icon(Icons.bubble_chart_outlined),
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
                            Text(tr('الذكر الحالي'), style: tt.labelLarge?.copyWith(color: cs.onSurfaceVariant)),
                            const Spacer(),
                            Icon(Icons.unfold_more, color: cs.onSurfaceVariant),
                          ]),
                          const SizedBox(height: 12),
                          Text(d.text, textAlign: TextAlign.center, textDirection: TextDirection.rtl, style: tt.headlineSmall?.copyWith(fontWeight: FontWeight.w700, height: 1.6)),
                          const SizedBox(height: 16),
                          ValueListenableBuilder<double>(
                            valueListenable: _progressNotifier,
                            builder: (_, progress, __) => LinearProgressIndicator(value: progress, minHeight: 8, borderRadius: BorderRadius.circular(8)),
                          ),
                          const SizedBox(height: 8),
                          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                            ValueListenableBuilder<int>(
                              valueListenable: _counterNotifier,
                              builder: (_, count, __) => Text('${n(count)} / ${n(d.target)}', style: sub),
                            ),
                            ValueListenableBuilder<double>(
                              valueListenable: _progressNotifier,
                              builder: (_, progress, __) => Text('${n((progress * 100).round())}%', style: sub),
                            ),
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
                    ValueListenableBuilder<int>(
                      valueListenable: _roundsNotifier,
                      builder: (_, rounds, __) => _stat(Icons.loop, tr('الدورات'), n(rounds)),
                    ),
                    const SizedBox(width: 10),
                    _stat(Icons.flag_outlined, tr('الهدف'), n(d.target)),
                    const SizedBox(width: 10),
                    ValueListenableBuilder<int>(
                      valueListenable: _totalNotifier,
                      builder: (_, total, __) => _stat(Icons.functions, tr('المجموع'), n(total)),
                    ),
                  ]),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    decoration: BoxDecoration(color: cs.surfaceContainerLow, borderRadius: BorderRadius.circular(28)),
                    child: Row(children: [
                      _action(Icons.undo, tr('تراجع'), _undo), _action(Icons.add, tr('إضافة'), _add),
                      _action(Icons.shuffle, tr('عشوائي'), _randomize), _action(Icons.restart_alt, tr('تصفير'), _reset),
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

class AdhkarPage extends StatefulWidget {
  const AdhkarPage({super.key, required this.prefs});
  final SharedPreferences prefs;
  @override State<AdhkarPage> createState() => _AdhkarPageState();
}

class _AdhkarPageState extends State<AdhkarPage> {
  late List<DhikrGroup> groups = [];
  List<DhikrGroup> filteredGroups = [];
  bool isLoading = true;
  String searchQuery = '';
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      final loaded = loadAdhkarGroups(widget.prefs);
      if (mounted) setState(() {
        groups = loaded;
        filteredGroups = loaded;
        isLoading = false;
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _filterGroups(String query) {
    setState(() {
      searchQuery = query;
      if (query.isEmpty) {
        filteredGroups = groups;
      } else {
        filteredGroups = groups.where((g) => 
          g.title.toLowerCase().contains(query.toLowerCase()) ||
          g.items.any((item) => 
            item.text.toLowerCase().contains(query.toLowerCase()) ||
            item.title.toLowerCase().contains(query.toLowerCase())
          )
        ).toList();
      }
    });
  }

  void _save() => saveAdhkarGroups(widget.prefs, groups);

  IconData _iconFor(String name) {
    const map = {
      'wb_sunny': Icons.wb_sunny, 'nights_stay': Icons.nights_stay, 'bedtime': Icons.bedtime,
      'mosque': Icons.mosque, 'favorite': Icons.favorite, 'menu_book': Icons.menu_book,
      'star': Icons.star, 'book': Icons.book, 'self_improvement': Icons.self_improvement,
      'workspace_premium': Icons.workspace_premium, 'local_fire_department': Icons.local_fire_department,
      'wb_twilight': Icons.wb_twilight,
    };
    return map[name] ?? Icons.menu_book;
  }

  Future<void> _addGroup() async {
    final r = await showDialog<String>(context: context, builder: (_) => const _GroupNameDialog());
    if (r == null || r.trim().isEmpty || !mounted) return;
    final newGroup = DhikrGroup(id: 'g_${DateTime.now().microsecondsSinceEpoch}', title: r.trim(), icon: 'menu_book');
    setState(() { 
      groups.insert(0, newGroup);
      _filterGroups(searchQuery);
    });
    _save();
  }

  Future<void> _editGroup(DhikrGroup g) async {
    final r = await showDialog<String>(context: context, builder: (_) => _GroupNameDialog(init: g.title));
    if (r == null || r.trim().isEmpty || !mounted) return;
    final idx = groups.indexWhere((e) => e.id == g.id);
    if (idx < 0) return;
    setState(() { 
      groups[idx] = DhikrGroup(id: g.id, title: r.trim(), icon: g.icon, items: g.items);
      _filterGroups(searchQuery);
    });
    _save();
  }

  Future<void> _deleteGroup(DhikrGroup g) async {
    if (!await confirm(context, tr('حذف'), tr('هل تريد حذف «{0}»؟', [g.title]), tr('حذف')) || !mounted) return;
    addToTrash(widget.prefs, TrashItem(id: 'trash_${DateTime.now().microsecondsSinceEpoch}', type: 'group', data: g.toJson(), deletedAt: DateTime.now().toIso8601String(), groupTitle: g.title));
    setState(() { 
      groups.removeWhere((e) => e.id == g.id);
      _filterGroups(searchQuery);
    });
    _save();
    if (mounted) snack(context, tr('تم نقله للمهملات'));
  }

  void _openGroup(DhikrGroup g) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => GroupDetailPage(prefs: widget.prefs, group: g, onChanged: _save, allGroups: groups)));
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('الأذكار والأدعية')),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: tr('ابحث في المجموعات والأذكار'),
                prefixIcon: const Icon(Icons.search),
                suffixIcon: searchQuery.isNotEmpty 
                  ? IconButton(icon: const Icon(Icons.clear), onPressed: () { _searchController.clear(); _filterGroups(''); })
                  : null,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                filled: true,
                fillColor: cs.surfaceContainerLow,
              ),
              onChanged: _filterGroups,
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(onPressed: _addGroup, icon: const Icon(Icons.add), label: Text(tr('مجموعة جديدة'))),
      body: SafeArea(
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : filteredGroups.isEmpty
                ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Icon(searchQuery.isNotEmpty ? Icons.search_off : Icons.folder_open, size: 72, color: cs.onSurfaceVariant.withOpacity(0.5)),
                    const SizedBox(height: 12),
                    Text(searchQuery.isNotEmpty ? tr('لا توجد نتائج') : tr('لا توجد مجموعات بعد'), style: TextStyle(color: cs.onSurfaceVariant, fontSize: 16)),
                    if (searchQuery.isEmpty) ...[
                      const SizedBox(height: 6),
                      Text(tr('اضغط + لإنشاء مجموعة جديدة'), style: TextStyle(color: cs.onSurfaceVariant.withOpacity(0.7), fontSize: 13)),
                    ],
                  ]))
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
                    itemCount: filteredGroups.length,
                    itemBuilder: (_, i) {
                      final g = filteredGroups[i];
                      final doneCount = g.items.where((e) => e.count >= e.target && e.target > 0).length;
                      final totalCount = g.items.length;
                      return Card.filled(
                        margin: const EdgeInsets.symmetric(vertical: 6),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => _openGroup(g),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Row(children: [
                              Container(width: 56, height: 56, decoration: BoxDecoration(color: cs.primaryContainer, borderRadius: BorderRadius.circular(16)), child: Icon(_iconFor(g.icon), color: cs.onPrimaryContainer, size: 28)),
                              const SizedBox(width: 14),
                              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(g.title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                                const SizedBox(height: 4),
                                Text('$doneCount / $totalCount ${tr('إتمام')}', style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13)),
                                const SizedBox(height: 6),
                                ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(value: totalCount == 0 ? 0 : doneCount / totalCount, minHeight: 4)),
                              ])),
                              PopupMenuButton<String>(
                                onSelected: (v) { if (v == 'e') _editGroup(g); else if (v == 'd') _deleteGroup(g); },
                                itemBuilder: (_) => [PopupMenuItem(value: 'e', child: Text(tr('تعديل'))), PopupMenuItem(value: 'd', child: Text(tr('حذف')))],
                              ),
                            ]),
                          ),
                        ),
                      );
                    },
                  ),
      ),
    );
  }
}

class _GroupNameDialog extends StatefulWidget {
  final String? init;
  const _GroupNameDialog({this.init});
  @override State<_GroupNameDialog> createState() => _GroupNameDialogState();
}

class _GroupNameDialogState extends State<_GroupNameDialog> {
  late final _c = TextEditingController(text: widget.init);
  @override void dispose() { _c.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) => AlertDialog(
    title: Text(tr(widget.init == null ? 'مجموعة جديدة' : 'تعديل المجموعة')),
    content: TextField(controller: _c, autofocus: true, textDirection: TextDirection.rtl, decoration: InputDecoration(labelText: tr('اسم المجموعة'))),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('إلغاء'))),
      FilledButton(onPressed: () { final t = _c.text.trim(); if (t.isEmpty) return; Navigator.pop(context, t); }, child: Text(tr('حفظ'))),
    ],
  );
}

class GroupDetailPage extends StatefulWidget {
  final SharedPreferences prefs;
  final DhikrGroup group;
  final VoidCallback onChanged;
  final List<DhikrGroup> allGroups;
  const GroupDetailPage({super.key, required this.prefs, required this.group, required this.onChanged, required this.allGroups});
  @override State<GroupDetailPage> createState() => _GroupDetailPageState();
}

class _GroupDetailPageState extends State<GroupDetailPage> {
  late DhikrGroup group;
  int filter = -1;
  @override void initState() { super.initState(); group = widget.group; }
  void _save() {
    final idx = widget.allGroups.indexWhere((e) => e.id == group.id);
    if (idx >= 0) { widget.allGroups[idx] = group; saveAdhkarGroups(widget.prefs, widget.allGroups); widget.onChanged(); }
  }
  List<ZikrItem> get shown => group.items.where((e) => filter < 0 || e.type == filter).toList();
  Future<void> _addItem([ZikrItem? init]) async {
    final r = await showDialog<ZikrItem>(context: context, builder: (_) => _ZikrItemDialog(init: init));
    if (r == null || !mounted) return;
    setState(() { if (init == null) { group.items.add(r); } else { final i = group.items.indexWhere((e) => e.id == init.id); if (i >= 0) group.items[i] = r; } });
    _save();
  }
  Future<void> _deleteItem(ZikrItem item) async {
    if (!await confirm(context, tr('حذف'), tr('هل تريد حذف «{0}»؟', [item.title.isEmpty ? item.text : item.title]), tr('حذف')) || !mounted) return;
    addToTrash(widget.prefs, TrashItem(id: 'trash_${DateTime.now().microsecondsSinceEpoch}', type: 'zikr', data: item.toJson(), deletedAt: DateTime.now().toIso8601String(), groupTitle: group.title));
    setState(() => group.items.removeWhere((e) => e.id == item.id));
    _save();
    if (mounted) snack(context, tr('تم نقله للمهملات'));
  }
  Future<void> _copy(ZikrItem z) async { await Clipboard.setData(ClipboardData(text: z.text)); if (mounted) snack(context, tr('تم النسخ')); }
  void _increment(ZikrItem item) {
    var done = false;
    setState(() { if (item.count < item.target) item.count++; if (item.count >= item.target && item.target > 0) done = true; });
    buzz(done); _save();
    if (done) snack(context, tr('أتممت {0} — تقبّل الله', [digits(item.target, false)]));
  }
  Future<void> _resetItem(ZikrItem item) async {
    if (!await confirm(context, tr('تصفير العداد'), tr('سيتم تصفير العداد لهذا الذكر.'), tr('تصفير')) || !mounted) return;
    if (item.count > 0 || item.rounds > 0) { addToTrash(widget.prefs, TrashItem(id: 'trash_${DateTime.now().microsecondsSinceEpoch}', type: 'counter_reset', data: {...item.toJson(), 'prevCount': item.count, 'prevRounds': item.rounds}, deletedAt: DateTime.now().toIso8601String(), groupTitle: group.title)); }
    setState(() { item.count = 0; item.rounds = 0; });
    _save();
    snack(context, tr('تم نقله للمهملات'));
  }
  Future<void> _resetAll() async {
    if (!await confirm(context, tr('تصفير العدادات'), tr('سيتم تصفير جميع العدادات في هذه المجموعة.'), tr('تصفير')) || !mounted) return;
    for (final it in group.items) { if (it.count > 0 || it.rounds > 0) { addToTrash(widget.prefs, TrashItem(id: 'trash_${DateTime.now().microsecondsSinceEpoch}_${it.id}', type: 'counter_reset', data: {...it.toJson(), 'prevCount': it.count, 'prevRounds': it.rounds}, deletedAt: DateTime.now().toIso8601String(), groupTitle: group.title)); } }
    setState(() { for (final it in group.items) { it.count = 0; it.rounds = 0; } });
    _save();
    snack(context, tr('تم نقله للمهملات'));
  }
  @override Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final items = shown;
    return Scaffold(
      appBar: AppBar(title: Text(group.title), actions: [IconButton(tooltip: tr('تصفير العدادات'), icon: const Icon(Icons.restart_alt), onPressed: group.items.isEmpty ? null : _resetAll)]),
      floatingActionButton: FloatingActionButton.extended(onPressed: () => _addItem(), icon: const Icon(Icons.add), label: Text(tr('إضافة'))),
      body: SafeArea(child: Column(children: [
        Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 4), child: Align(alignment: AlignmentDirectional.centerStart, child: Wrap(spacing: 8, children: [
          ChoiceChip(label: Text(tr('الكل')), selected: filter == -1, onSelected: (_) => setState(() => filter = -1)),
          ChoiceChip(label: Text(tr('أذكار')), selected: filter == 0, onSelected: (_) => setState(() => filter = 0)),
          ChoiceChip(label: Text(tr('أدعية')), selected: filter == 1, onSelected: (_) => setState(() => filter = 1)),
        ]))),
        Expanded(child: items.isEmpty ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.library_books_outlined, size: 64, color: cs.onSurfaceVariant.withOpacity(0.5)), const SizedBox(height: 12), Text(tr('لا يوجد شيء هنا بعد'), style: TextStyle(color: cs.onSurfaceVariant))])) : ListView.builder(padding: const EdgeInsets.fromLTRB(12, 4, 12, 96), itemCount: items.length, itemBuilder: (_, i) {
          final z = items[i];
          final progress = z.target <= 0 ? 0.0 : (z.count / z.target).clamp(0.0, 1.0);
          final isDone = z.target > 0 && z.count >= z.target;
          return Card.filled(color: isDone ? cs.primaryContainer.withOpacity(0.3) : null, margin: const EdgeInsets.symmetric(vertical: 5), child: Padding(padding: const EdgeInsetsDirectional.fromSTEB(14, 10, 10, 12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [Icon(z.type == 1 ? Icons.volunteer_activism_outlined : Icons.auto_awesome, size: 18, color: cs.secondary), const SizedBox(width: 8), Expanded(child: Text(z.title.isEmpty ? tr(z.type == 1 ? 'دعاء' : 'ذكر') : z.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16))), IconButton(tooltip: tr('نسخ'), icon: const Icon(Icons.copy, size: 20), onPressed: () => _copy(z)), PopupMenuButton<String>(onSelected: (v) { if (v == 'e') _addItem(z); else if (v == 'r') _resetItem(z); else _deleteItem(z); }, itemBuilder: (_) => [PopupMenuItem(value: 'e', child: Text(tr('تعديل'))), PopupMenuItem(value: 'r', child: Text(tr('تصفير العداد'))), PopupMenuItem(value: 'd', child: Text(tr('حذف')))])]),
            InkWell(onTap: () => _increment(z), borderRadius: BorderRadius.circular(12), child: Padding(padding: const EdgeInsetsDirectional.only(end: 8, top: 4), child: SizedBox(width: double.infinity, child: SelectableText(z.text, textDirection: TextDirection.rtl, textAlign: TextAlign.start, style: TextStyle(fontSize: 19, height: 1.9, color: isDone ? cs.onSurfaceVariant.withOpacity(0.6) : null, decoration: isDone ? TextDecoration.lineThrough : null))))),
            const SizedBox(height: 10),
            ClipRRect(borderRadius: BorderRadius.circular(6), child: LinearProgressIndicator(value: progress, minHeight: 6, backgroundColor: cs.surfaceContainerHighest, valueColor: AlwaysStoppedAnimation(isDone ? cs.tertiary : cs.primary))),
            const SizedBox(height: 10),
            Row(children: [Expanded(child: Text('${digits(z.count, false)} / ${digits(z.target, false)}', style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13))), if (isDone) Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3), decoration: BoxDecoration(color: cs.tertiaryContainer, borderRadius: BorderRadius.circular(12)), child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.check_circle, size: 14, color: cs.onTertiaryContainer), const SizedBox(width: 4), Text(tr('إتمام'), style: TextStyle(fontSize: 12, color: cs.onTertiaryContainer, fontWeight: FontWeight.bold))])), const SizedBox(width: 8), FilledButton.icon(style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), minimumSize: const Size(0, 44)), onPressed: () => _increment(z), icon: const Icon(Icons.add_circle, size: 22), label: Text(tr('عدد'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)))])
          ])));
        })),
      ])),
    );
  }
}

class _ZikrItemDialog extends StatefulWidget {
  final ZikrItem? init;
  const _ZikrItemDialog({this.init});
  @override State<_ZikrItemDialog> createState() => _ZikrItemDialogState();
}

class _ZikrItemDialogState extends State<_ZikrItemDialog> {
  late final _title = TextEditingController(text: widget.init?.title ?? '');
  late final _text = TextEditingController(text: widget.init?.text ?? '');
  late final _target = TextEditingController(text: '${widget.init?.target ?? 33}');
  late int type = widget.init?.type ?? 0;
  String? err;
  @override void dispose() { _title.dispose(); _text.dispose(); _target.dispose(); super.dispose(); }
  void _ok() {
    final t = _title.text.trim();
    final x = _text.text.trim();
    final n = int.tryParse(toWestern(_target.text)) ?? 33;
    if (x.isEmpty) return setState(() => err = tr('املأ العنوان والنص'));
    if (n < 1 || n > 100000) return setState(() => err = tr('العدد من 1 إلى 100000'));
    Navigator.pop(context, ZikrItem(
      id: widget.init?.id ?? 'z_${DateTime.now().microsecondsSinceEpoch}',
      title: t.isEmpty ? (type == 1 ? tr('دعاء') : tr('ذكر')) : t,
      text: x, type: type, target: n,
      count: widget.init?.count ?? 0, rounds: widget.init?.rounds ?? 0,
    ));
  }
  @override Widget build(BuildContext context) => AlertDialog(
    title: Text(tr(widget.init == null ? 'إضافة ذكر للمجموعة' : 'تعديل')),
    scrollable: true,
    content: Column(mainAxisSize: MainAxisSize.min, children: [
      SegmentedButton<int>(segments: [ButtonSegment(value: 0, label: Text(tr('ذكر'))), ButtonSegment(value: 1, label: Text(tr('دعاء')))], selected: {type}, onSelectionChanged: (v) => setState(() => type = v.first)),
      const SizedBox(height: 12),
      TextField(controller: _title, textDirection: TextDirection.rtl, textInputAction: TextInputAction.next, decoration: InputDecoration(labelText: tr('عنوان'))),
      const SizedBox(height: 12),
      TextField(controller: _text, minLines: 3, maxLines: 8, textDirection: TextDirection.rtl, decoration: InputDecoration(labelText: tr('نص'), errorText: err)),
      const SizedBox(height: 12),
      TextField(controller: _target, keyboardType: TextInputType.number, inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9٠-٩]'))], decoration: InputDecoration(labelText: tr('عدد التسبيحات'))),
    ]),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('إلغاء'))),
      FilledButton(onPressed: _ok, child: Text(tr('حفظ'))),
    ],
  );
}

class TrashPage extends StatefulWidget {
  const TrashPage({super.key, required this.prefs});
  final SharedPreferences prefs;
  @override State<TrashPage> createState() => _TrashPageState();
}

class _TrashPageState extends State<TrashPage> {
  late List<TrashItem> trash = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      final loaded = loadTrash(widget.prefs);
      if (mounted) setState(() {
        trash = loaded;
        isLoading = false;
      });
    });
  }

  void _save() => saveTrash(widget.prefs, trash);

  IconData _iconForType(String type) => switch (type) {
    'group' => Icons.folder,
    'zikr' => Icons.auto_awesome,
    'dhikr' => Icons.auto_awesome,
    'counter_reset' => Icons.restart_alt,
    'dhikr_reset' => Icons.restart_alt,
    _ => Icons.delete,
  };

  String _typeLabel(String type) => switch (type) {
    'group' => tr('مجموعة'),
    'zikr' => tr('عنصر'),
    'dhikr' => tr('ذكر'),
    'counter_reset' => tr('تصفير عدّاد'),
    'dhikr_reset' => tr('تصفير عدّاد'),
    _ => tr('عنصر'),
  };

  Future<void> _restoreData(TrashItem item) async {
    final p = widget.prefs;
    if (item.type == 'group') {
      final group = DhikrGroup.fromJson(item.data);
      final groups = loadAdhkarGroups(p);
      if (!groups.any((g) => g.id == group.id)) groups.insert(0, group);
      saveAdhkarGroups(p, groups);
    } else if (item.type == 'zikr') {
      final zikr = ZikrItem.fromJson(item.data);
      final groups = loadAdhkarGroups(p);
      final gIdx = groups.indexWhere((g) => g.title == item.groupTitle);
      if (gIdx >= 0) {
        if (!groups[gIdx].items.any((z) => z.id == zikr.id)) groups[gIdx].items.insert(0, zikr);
      } else {
        groups.insert(0, DhikrGroup(id: 'g_${DateTime.now().microsecondsSinceEpoch}', title: item.groupTitle ?? tr('مجموعة'), icon: 'menu_book', items: [zikr]));
      }
      saveAdhkarGroups(p, groups);
    } else if (item.type == 'counter_reset') {
      final zikr = ZikrItem.fromJson(item.data);
      final groups = loadAdhkarGroups(p);
      final gIdx = groups.indexWhere((g) => g.title == item.groupTitle);
      if (gIdx >= 0) {
        final zIdx = groups[gIdx].items.indexWhere((z) => z.id == zikr.id);
        if (zIdx >= 0) {
          groups[gIdx].items[zIdx].count = item.data['prevCount'] as int? ?? 0;
          groups[gIdx].items[zIdx].rounds = item.data['prevRounds'] as int? ?? 0;
          saveAdhkarGroups(p, groups);
        }
      }
    } else if (item.type == 'dhikr') {
      final l = loadDhikrList(p);
      final x = Dhikr.fromJson(item.data);
      if (!l.any((e) => e.id == x.id)) l.add(x);
      await p.setString('list', jsonEncode(l.map((e) => e.toJson()).toList()));
    } else if (item.type == 'dhikr_reset') {
      final l = loadDhikrList(p);
      final i = l.indexWhere((e) => e.id == item.data['id']);
      if (i >= 0) {
        l[i].count = item.data['prevCount'] as int? ?? 0;
        l[i].rounds = item.data['prevRounds'] as int? ?? 0;
        await p.setString('list', jsonEncode(l.map((e) => e.toJson()).toList()));
        await p.setInt('total', (p.getInt('total') ?? 0) + (item.data['prevTotalDelta'] as int? ?? 0));
      }
    }
  }

  Future<void> _restore(TrashItem item) async {
    await _restoreData(item);
    setState(() => trash.removeWhere((e) => e.id == item.id));
    _save();
    if (mounted) snack(context, tr('تم الاستعادة'));
  }

  Future<void> _restoreAll() async {
    if (trash.isEmpty) return;
    for (final item in List<TrashItem>.from(trash)) {
      await _restoreData(item);
    }
    setState(() => trash.clear());
    _save();
    if (mounted) snack(context, tr('تم استعادة الكل'));
  }

  Future<void> _deletePermanent(TrashItem item) async {
    if (!await confirm(context, tr('حذف نهائي'), tr('هل تريد حذف هذا العنصر نهائياً؟'), tr('حذف نهائي')) || !mounted) return;
    setState(() => trash.removeWhere((e) => e.id == item.id));
    _save();
    if (mounted) snack(context, tr('تم الحذف نهائياً'));
  }

  Future<void> _emptyTrash() async {
    if (trash.isEmpty) return;
    if (!await confirm(context, tr('تفريغ المهملات'), tr('سيتم حذف {0} عنصر نهائياً', [trash.length.toString()]), tr('تفريغ')) || !mounted) return;
    setState(() => trash.clear());
    _save();
    if (mounted) snack(context, tr('تم تفريغ المهملات'));
  }

  String _titleOf(TrashItem item) {
    final t = item.data['title'];
    if (t is String && t.isNotEmpty) return t;
    final x = item.data['text'];
    if (x is String && x.isNotEmpty) return x;
    return tr(item.type == 'group' ? 'مجموعة' : 'عنصر');
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('سلة المهملات')),
        actions: [
          if (trash.isNotEmpty) IconButton(tooltip: tr('استعادة الكل'), icon: const Icon(Icons.restore_from_trash), onPressed: _restoreAll),
          if (trash.isNotEmpty) IconButton(tooltip: tr('تفريغ المهملات'), icon: const Icon(Icons.delete_sweep), onPressed: _emptyTrash),
        ],
      ),
      body: SafeArea(
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : trash.isEmpty
                ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.delete_outline, size: 72, color: cs.onSurfaceVariant.withOpacity(0.5)),
                    const SizedBox(height: 12),
                    Text(tr('لا توجد عناصر في المهملات'), style: TextStyle(color: cs.onSurfaceVariant, fontSize: 16)),
                    const SizedBox(height: 8),
                    Text(tr('حذف تلقائي بعد 30 يوم'), style: TextStyle(color: cs.onSurfaceVariant.withOpacity(0.7), fontSize: 13)),
                  ]))
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
                    itemCount: trash.length,
                    itemBuilder: (_, i) {
                      final item = trash[i];
                      return Card.filled(
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Row(children: [
                              Icon(_iconForType(item.type), color: cs.primary, size: 20),
                              const SizedBox(width: 8),
                              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(_titleOf(item), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15), maxLines: 1, overflow: TextOverflow.ellipsis),
                                const SizedBox(height: 2),
                                Text('${_typeLabel(item.type)}${item.groupTitle != null ? ' · ${item.groupTitle}' : ''}', style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12)),
                              ])),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(color: item.daysLeft <= 7 ? cs.errorContainer : cs.surfaceContainerHighest, borderRadius: BorderRadius.circular(12)),
                                child: Text('${item.daysLeft} ${tr('أيام متبقية')}', style: TextStyle(fontSize: 11, color: item.daysLeft <= 7 ? cs.onErrorContainer : cs.onSurfaceVariant, fontWeight: FontWeight.bold)),
                              ),
                            ]),
                            const SizedBox(height: 8),
                            Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                              TextButton.icon(onPressed: () => _restore(item), icon: const Icon(Icons.restore, size: 18), label: Text(tr('استعادة'))),
                              const SizedBox(width: 8),
                              TextButton.icon(onPressed: () => _deletePermanent(item), icon: const Icon(Icons.delete_forever, size: 18), label: Text(tr('حذف نهائي')), style: TextButton.styleFrom(foregroundColor: cs.error)),
                            ]),
                          ]),
                        ),
                      );
                    },
                  ),
      ),
    );
  }
}

class StatisticsPage extends StatelessWidget {
  const StatisticsPage({super.key, required this.prefs});
  final SharedPreferences prefs;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    
    final list = loadDhikrList(prefs);
    final groups = loadAdhkarGroups(prefs);
    final total = prefs.getInt('total') ?? 0;
    
    int totalDhikrCount = 0;
    String mostUsedDhikr = '';
    int maxCount = 0;
    
    for (var d in list) {
      final dTotal = d.count + (d.rounds * d.target);
      totalDhikrCount += dTotal;
      if (dTotal > maxCount) {
        maxCount = dTotal;
        mostUsedDhikr = d.text;
      }
    }
    
    for (var g in groups) {
      for (var item in g.items) {
        totalDhikrCount += item.count + (item.rounds * item.target);
      }
    }
    
    return Scaffold(
      appBar: AppBar(title: Text(tr('الإحصائيات'))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card.filled(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [Icon(Icons.format_list_numbered, color: cs.primary, size: 28), const SizedBox(width: 12), Text(tr('إجمالي التسبيحات'), style: tt.titleMedium?.copyWith(fontWeight: FontWeight.bold))]),
                  const SizedBox(height: 16),
                  Text(digits(total + totalDhikrCount, false), style: tt.displayLarge?.copyWith(color: cs.primary, fontWeight: FontWeight.bold)),
                ]),
              ),
            ),
            const SizedBox(height: 12),
            Card.filled(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [Icon(Icons.star, color: cs.secondary, size: 28), const SizedBox(width: 12), Text(tr('أكثر ذكر'), style: tt.titleMedium?.copyWith(fontWeight: FontWeight.bold))]),
                  const SizedBox(height: 16),
                  Text(mostUsedDhikr.isNotEmpty ? mostUsedDhikr : tr('لا توجد بيانات'), style: tt.titleLarge?.copyWith(fontWeight: FontWeight.w500), textDirection: TextDirection.rtl),
                  const SizedBox(height: 8),
                  Text('${tr('العدد')}: ${digits(maxCount, false)}', style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant)),
                ]),
              ),
            ),
            const SizedBox(height: 12),
            Card.filled(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [Icon(Icons.folder, color: cs.primary, size: 28), const SizedBox(width: 12), Text(tr('المجموعات'), style: tt.titleMedium?.copyWith(fontWeight: FontWeight.bold))]),
                  const SizedBox(height: 16),
                  Text(digits(groups.length, false), style: tt.displayLarge?.copyWith(color: cs.primary, fontWeight: FontWeight.bold)),
                ]),
              ),
            ),
            const SizedBox(height: 12),
            Card.filled(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [Icon(Icons.auto_awesome, color: cs.secondary, size: 28), const SizedBox(width: 12), Text(tr('الأذكار'), style: tt.titleMedium?.copyWith(fontWeight: FontWeight.bold))]),
                  const SizedBox(height: 16),
                  Text(digits(list.length, false), style: tt.displayLarge?.copyWith(color: cs.secondary, fontWeight: FontWeight.bold)),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AppearancePage extends StatelessWidget {
  const AppearancePage({super.key, required this.s});
  final Settings s;
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(tr('المظهر واللغة'))),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: s,
          builder: (context, _) => ListView(children: [
            Padding(padding: const EdgeInsets.fromLTRB(16, 16, 16, 8), child: Text(tr('اللغة'), style: TextStyle(fontWeight: FontWeight.bold, color: cs.primary))),
            SettingsGroup(children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Wrap(spacing: 8, runSpacing: 8, children: [
                  ChoiceChip(label: const Text('العربية'), selected: s.lang == 'ar', onSelected: (v) { if (v) s.update(lang: 'ar'); }),
                  ChoiceChip(label: const Text('English'), selected: s.lang == 'en', onSelected: (v) { if (v) s.update(lang: 'en'); }),
                ]),
              ),
            ]),
            Padding(padding: const EdgeInsets.fromLTRB(16, 16, 16, 8), child: Text(tr('سمة التطبيق'), style: TextStyle(fontWeight: FontWeight.bold, color: cs.primary))),
            SettingsGroup(children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Wrap(spacing: 8, runSpacing: 8, children: [
                  ChoiceChip(label: Text(tr('الجهاز')), selected: s.theme == 0, onSelected: (_) => s.update(theme: 0)),
                  ChoiceChip(label: Text(tr('فاتح')), selected: s.theme == 1, onSelected: (_) => s.update(theme: 1)),
                  ChoiceChip(label: Text(tr('داكن')), selected: s.theme == 2, onSelected: (_) => s.update(theme: 2)),
                  ChoiceChip(label: Text(tr('أزرق فاتح')), selected: s.theme == 3, onSelected: (_) => s.update(theme: 3)),
                ]),
              ),
              SettingsItem(
                icon: Icons.brightness_2_outlined, title: tr('أسود AMOLED'),
                subtitle: tr('خلفية سوداء كاملة في الوضع الداكن'),
                trailing: Switch(value: s.amoled, onChanged: (v) => s.update(amoled: v)),
                showDivider: false,
              ),
            ]),
            Padding(padding: const EdgeInsets.fromLTRB(16, 16, 16, 8), child: Text(tr('عام'), style: TextStyle(fontWeight: FontWeight.bold, color: cs.primary))),
            SettingsGroup(children: [
              SettingsItem(
                icon: Icons.format_list_numbered, title: tr('الأرقام العربية'),
                subtitle: tr(s.arabic ? 'الأرقام تظهر بالشكل ٠١٢٣' : 'الأرقام تظهر بالشكل 0123'),
                trailing: Switch(value: s.arabic, onChanged: (v) => s.update(arabic: v)),
                showDivider: false,
              ),
            ])
          ]),
        ),
      ),
    );
  }
}

class InteractionPage extends StatelessWidget {
  const InteractionPage({super.key, required this.s});
  final Settings s;
  String _unlockLabel(Settings s) {
    final l = loadDhikrList(s.p);
    return l.firstWhere((x) => x.id == s.unlockId, orElse: () => l.first).text;
  }
  Future<void> _pickUnlockDhikr(BuildContext c, Settings s) async {
    final r = await showDialog<String>(
      context: c,
      builder: (ctx) => SimpleDialog(
        title: Text(tr('اختر الذكر')),
        children: [for (final x in loadDhikrList(s.p)) SimpleDialogOption(onPressed: () => Navigator.pop(ctx, x.id), child: Text(x.text, textDirection: TextDirection.rtl))],
      ),
    );
    if (r != null) s.update(unlockId: r);
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('التفاعل والتنبيهات'))),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: s,
          builder: (context, _) => ListView(children: [
            SettingsGroup(children: [
              SettingsItem(
                icon: Icons.vibration, title: tr('الاهتزاز'),
                subtitle: tr('اهتزاز عند كل تسبيحة، واهتزاز أقوى عند إتمام الدورة'),
                trailing: Switch(value: s.vib, onChanged: (v) { s.update(vib: v); if (v) buzz(false); }),
              ),
            ]),
            const Padding(padding: EdgeInsets.fromLTRB(16, 16, 16, 4), child: Text('رسالة القفل', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.grey))),
            SettingsGroup(children: [
              SettingsItem(
                icon: Icons.lock_open_outlined, title: tr('رسالة عند فتح القفل'),
                subtitle: tr('يظهر ذكر عند كل فتح لقفل الشاشة'),
                trailing: Switch(value: s.unlockOn, onChanged: (v) async {
                  s.update(unlockOn: v);
                  await Future<void>.delayed(const Duration(milliseconds: 250));
                  try { await syncService(s.p); } catch (_) {}
                }),
              ),
              if (s.unlockOn) ...[
                SettingsItem(
                  icon: Icons.volume_up_outlined, title: tr('صوت الذكر'),
                  subtitle: tr('قراءة الذكر بصوت عند ظهوره (يحتاج صوتاً عربياً في الجهاز)'),
                  trailing: Switch(value: s.unlockSound, onChanged: (v) => s.update(unlockSound: v)),
                ),
                SettingsItem(
                  icon: Icons.shuffle_outlined, title: tr('ذكر عشوائي'),
                  subtitle: tr('يظهر ذكر مختلف من قائمتك في كل مرة'),
                  trailing: Switch(value: s.unlockRandom, onChanged: (v) => s.update(unlockRandom: v)),
                ),
                if (!s.unlockRandom)
                  SettingsItem(
                    icon: Icons.edit_note_outlined, title: tr('الذكر المحدد'),
                    subtitle: _unlockLabel(s),
                    onTap: () => _pickUnlockDhikr(context, s),
                  ),
                SettingsItem(
                  icon: Icons.play_circle_outline, title: tr('تجربة الآن'),
                  subtitle: tr('اعرض الرسالة فوراً للتأكد من عملها'),
                  onTap: () async {
                    final e = await showUnlockDhikr(force: true);
                    if (e != null && context.mounted) snack(context, e);
                  },
                  showDivider: false,
                ),
              ],
            ]),
          ]),
        ),
      ),
    );
  }
}

class FeaturesPage extends StatelessWidget {
  const FeaturesPage({super.key, required this.s});
  final Settings s;
  @override
  Widget build(BuildContext context) {
    final trashCount = loadTrash(s.p).length;
    return Scaffold(
      appBar: AppBar(title: Text(tr('مميزات إضافية'))),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: s,
          builder: (context, _) => ListView(children: [
            SettingsGroup(children: [
              SettingsItem(
                icon: Icons.bubble_chart_outlined, title: tr('زر التسبيح العائم'),
                subtitle: tr('منبثقة تظهر فوق التطبيقات الأخرى'),
                trailing: const _FloatTile(),
              ),
              SettingsItem(
                icon: Icons.backup_outlined, title: tr('النسخ الاحتياطي والاسترداد'),
                subtitle: tr('نسخ يدوي وتلقائي إلى مجلد تختاره'),
                onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => BackupPage(s: s))),
              ),
              SettingsItem(
                icon: Icons.delete_outline,
                title: tr('سلة المهملات'),
                subtitle: trashCount > 0 ? '$trashCount ${tr('عناصر محذوفة')}' : tr('لا توجد عناصر'),
                onTap: () async {
                  await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => TrashPage(prefs: s.p)));
                  s.reloadFromPrefs();
                },
                showDivider: false,
              ),
            ]),
          ]),
        ),
      ),
    );
  }
}

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.s});
  final Settings s;
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(tr('الإعدادات'))),
    body: SafeArea(
      child: ListenableBuilder(
        listenable: s,
        builder: (context, _) => ListView(children: [
          SettingsItem(
            icon: Icons.palette_outlined, title: tr('المظهر واللغة'),
            subtitle: tr('اختر السمة واللغة المفضلة'),
            onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => AppearancePage(s: s))),
          ),
          SettingsItem(
            icon: Icons.notifications_active_outlined, title: tr('التفاعل والتنبيهات'),
            subtitle: tr('إدارة الاهتزاز ورسائل القفل'),
            onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => InteractionPage(s: s))),
          ),
          SettingsItem(
            icon: Icons.analytics_outlined, title: tr('الإحصائيات'),
            subtitle: tr('عرض إحصائيات التسبيح'),
            onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => StatisticsPage(prefs: s.p))),
          ),
          SettingsItem(
            icon: Icons.star_outlined, title: tr('مميزات إضافية'),
            subtitle: tr('الزر العائم والنسخ الاحتياطي والمهملات'),
            onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => FeaturesPage(s: s))),
          ),
          SettingsItem(
            icon: Icons.help_outline, title: tr('حول ومساعدة'),
            subtitle: tr('دليل الاستخدام ومعلومات التطبيق'),
            onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const GuideAndAboutPage())),
            showDivider: false,
          ),
          const SizedBox(height: 24),
        ]),
      ),
    ),
  );
}

class GuideAndAboutPage extends StatelessWidget {
  const GuideAndAboutPage({super.key});
  static const String accountsShort = 'mez.ink/mranass002/mranass002';
  @override Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    Widget item(IconData icon, String title, String desc) => Card.filled(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          CircleAvatar(backgroundColor: cs.primaryContainer, child: Icon(icon, color: cs.onPrimaryContainer)),
          const SizedBox(width: 16),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Text(desc, style: TextStyle(fontSize: 14, height: 1.5, color: cs.onSurfaceVariant)),
            ]),
          ),
        ]),
      ),
    );
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(tr('حول ومساعدة')),
          bottom: TabBar(tabs: [Tab(text: tr('دليل المستخدم')), Tab(text: tr('حول التطبيق'))]),
        ),
        body: TabBarView(
          children: [
            ListView(padding: const EdgeInsets.symmetric(vertical: 12), children: [
              item(Icons.touch_app, tr('التسبيح الأساسي'), tr('اضغط على الدائرة الوسطى لزيادة العداد. عند اكتمال الهدف يصدر اهتزاز قوي ورسالة.')),
              item(Icons.menu_book_outlined, tr('الأذكار والأدعية'), tr('أنشئ مجموعات (مثل أذكار الصباح) وأضف الأذكار والأدعية لكل مجموعة مع عدّاد مستقل. اضغط على النص أو زر (عدد) للعد.')),
              item(Icons.delete_outline, tr('سلة المهملات'), tr('كل ما تحذفه أو تصفره ينتقل إلى سلة المهملات. استعده أو احذفه نهائياً، ويُحذف تلقائياً بعد 30 يوماً.')),
              item(Icons.bubble_chart, tr('الزر العائم (Floating Button)'), tr('فعّل زراً عائماً يظهر فوق جميع التطبيقات.\n• ضغطة قصيرة: تسبيح سريع.\n• ضغطة مطولة: تفتح قائمة لتغيير الذكر.')),
              item(Icons.lock_open, tr('رسالة عند فتح القفل'), tr('من الإعدادات فعّل ميزة تعرض ذكراً عشوائياً أو محدداً كلما فتحت قفل هاتفك، لتذكيرك بالذكر.')),
              item(Icons.backup, tr('النسخ الاحتياطي'), tr('احفظ بياناتك بأمان: انسخ يدوياً أو تلقائياً (يومياً) إلى مجلد تختاره، واستعدها عند الحاجة.')),
              item(Icons.edit_note, tr('تخصيص الأذكار'), tr('اضغط على بطاقة الذكر الحالي لإدارة القائمة: أضف أذكاراً جديدة وحدد أهدافها واحذف ما لا تريده.')),
              item(Icons.palette_outlined, tr('المظهر واللغة'), tr('اختر الوضع الفاتح أو الداكن أو AMOLED أو الأزرق الفاتح، والعربية أو الإنجليزية. يتزامن المظهر مع الزر العائم.')),
            ]),
            Center(
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(Icons.favorite_rounded, size: 64, color: cs.primary),
                const SizedBox(height: 16),
                Text(appName, style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 8),
                Text(tr('الإصدار: {0}', [appVersion]), style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                Text(tr('تطوير بواسطة: {0}', [developerName]), style: Theme.of(context).textTheme.bodyLarge),
                const SizedBox(height: 20),
                FilledButton.tonalIcon(
                  onPressed: () async {
                    await Clipboard.setData(const ClipboardData(text: accountsLink));
                    if (context.mounted) snack(context, tr('تم نسخ الرابط'));
                  },
                  icon: const Icon(Icons.link), label: Text(tr('حساباتي')),
                ),
                const SizedBox(height: 8),
                SelectableText(accountsShort, textDirection: TextDirection.ltr, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: cs.primary)),
                const SizedBox(height: 32),
                Text(tr('جميع الحقوق محفوظة © 2026'), style: Theme.of(context).textTheme.bodySmall),
              ]),
            ),
          ],
        ),
      ),
    );
  }
}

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
        _msg(tr('فعّل للتطبيق صلاحية «الوصول إلى كل الملفات» من إعدادات الجهاز ثم أعد المحاولة'));
        return;
      }
      final d = await FilePicker.platform.getDirectoryPath();
      if (d == null) return;
      try {
        final f = File('$d/.rafik_test');
        await f.writeAsString('ok');
        await f.delete();
      } catch (_) {
        _msg(tr('لا يمكن الكتابة في هذا المجلد، اختر مجلداً آخر'));
        return;
      }
      await p.setString('b_dir', d);
      _msg(tr('تم اختيار المجلد'));
    } catch (_) {
      _msg(tr('تعذر اختيار المجلد'));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
  Future<void> _backupNow() async {
    if (busy) return;
    if (dir == null) return _msg(tr('اختر مجلد النسخ الاحتياطي أولاً'));
    setState(() => busy = true);
    final err = await writeBackup(p, auto: false);
    if (mounted) setState(() => busy = false);
    _msg(err ?? tr('تم حفظ النسخة الاحتياطية'));
  }
  Future<void> _toggleAuto(bool v) async {
    if (v && dir == null) return _msg(tr('اختر مجلد النسخ الاحتياطي أولاً'));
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
      if (!mounted || !await confirm(context, tr('استرداد النسخة'), tr('سيتم استبدال الأذكار والعدادات والإعدادات الحالية بمحتوى هذه النسخة. هل تريد المتابعة؟'), tr('استرداد'))) return;
      for (final k in _bKeys) {
        final v = data[k];
        if (v is bool) { await p.setBool(k, v); }
        else if (v is int) { await p.setInt(k, v); }
        else if (v is String) { await p.setString(k, v); }
      }
      widget.s.reloadFromPrefs();
      try { await syncService(p); } catch (_) {}
      _refresh();
      _msg(tr('تم الاسترداد بنجاح'));
    } catch (_) {
      _msg(tr('الملف غير صالح أو تعذرت قراءته'));
    }
  }
  @override Widget build(BuildContext context) {
    final a = widget.s.arabic;
    final last = DateTime.tryParse(p.getString('b_last') ?? '');
    const btn = Size.fromHeight(48);
    return Scaffold(
      appBar: AppBar(title: Text(tr('النسخ الاحتياطي والاسترداد'))),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.only(bottom: 24), children: [
          const Padding(padding: EdgeInsets.fromLTRB(16, 16, 16, 4), child: Text('النسخ اليدوي', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.grey))),
          SettingsGroup(children: [
            SettingsItem(icon: Icons.folder_open, title: tr('مجلد النسخ الاحتياطي'), subtitle: dir ?? tr('لا يوجد مجلد'), onTap: _pickDir),
            SettingsItem(icon: Icons.history, title: tr('آخر نسخة'), subtitle: last == null ? '—' : adig('${last.year}/${_p2(last.month)}/${_p2(last.day)}  ${_p2(last.hour)}:${_p2(last.minute)}', a), showDivider: false),
          ]),
          Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 8), child: FilledButton.icon(onPressed: busy ? null : _backupNow, icon: const Icon(Icons.backup), label: Text(tr('نسخ احتياطي الآن')), style: FilledButton.styleFrom(minimumSize: btn))),
          const Padding(padding: EdgeInsets.fromLTRB(16, 16, 16, 4), child: Text('النسخ التلقائي', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.grey))),
          SettingsGroup(children: [
            SettingsItem(icon: Icons.autorenew, title: tr('نسخ احتياطي تلقائي يومي'), subtitle: tr('يُحفظ في المجلد المحدد، ويُبقي آخر 10 نسخ تلقائية'), trailing: Switch(value: auto, onChanged: _toggleAuto)),
            SettingsItem(icon: Icons.schedule, title: tr('وقت النسخ'), subtitle: adig('${_p2(mins ~/ 60)}:${_p2(mins % 60)}', a), onTap: auto ? _pickTime : null, showDivider: false),
          ]),
          const Padding(padding: EdgeInsets.fromLTRB(16, 16, 16, 4), child: Text('الاسترداد', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.grey))),
          SettingsGroup(children: [
            SettingsItem(icon: Icons.restore, title: tr('استرداد من ملف نسخة احتياطية'), onTap: busy ? null : _restore, showDivider: false),
          ]),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: Text(
              '${tr('يحفظ الملف الأذكار وعدّاداتها والإعدادات. اختيار مجلد خارجي يحتاج صلاحية «الوصول إلى كل الملفات».')} '
                  '${tr('النسخ التلقائي يعمل عبر خدمة خلفية، وقد يتأخر قليلاً إن كان الهاتف في وضع السكون، ويُنفَّذ عند أول فتح للقفل أو للتطبيق.')}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant, height: 1.6),
            ),
          ),
        ]),
      ),
    );
  }
}

class Rosary extends StatefulWidget {
  const Rosary({super.key, required this.size, required this.beads, required this.count, required this.target, required this.spin, required this.arabic, required this.onTap, this.onLongPress});
  final double size;
  final int beads, count, target, spin;
  final bool arabic;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  @override
  State<Rosary> createState() => _RosaryState();
}

class _RosaryState extends State<Rosary> with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _scaleAnimation;
  
  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOut),
    );
  }
  
  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }
  
  void _handleTap() {
    _animController.forward().then((_) => _animController.reverse());
    widget.onTap();
  }
  
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final mini = widget.size < 200;
    final black = cs.surface == Colors.black;
    final fg = TextStyle(color: black ? cs.primary : cs.onPrimaryContainer);
    return SizedBox.square(
      dimension: widget.size,
      child: Stack(alignment: Alignment.center, children: [
        TweenAnimationBuilder<double>(
          tween: Tween<double>(end: widget.spin.toDouble()), duration: const Duration(milliseconds: 200), curve: Curves.easeOut,
          builder: (_, v, __) => CustomPaint(size: Size.square(widget.size), painter: BeadPainter(v, widget.beads, widget.count % widget.beads, cs.primary, cs.secondaryContainer, cs.outlineVariant, cs.secondary)),
        ),
        ScaleTransition(
          scale: _scaleAnimation,
          child: Material(
            color: black ? cs.surfaceContainerHigh : cs.primaryContainer, elevation: mini ? 1 : 4, shape: const CircleBorder(), clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: _handleTap, onLongPress: widget.onLongPress,
              child: SizedBox.square(
                dimension: widget.size * 0.56,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: mini ? 8 : 16),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    FittedBox(child: Text(digits(widget.count, widget.arabic), style: fg.copyWith(fontSize: 72, fontWeight: FontWeight.bold))),
                    Text(tr('من {0}', [digits(widget.target, widget.arabic)]), style: fg.copyWith(fontSize: mini ? 10 : 14)),
                  ]),
                ),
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
  final _txt = TextEditingController();
  final _num = TextEditingController(text: '33');
  String? err;
  @override void dispose() { _txt.dispose(); _num.dispose(); super.dispose(); }
  void _ok() {
  final text = _txt.text.trim();
  final n = int.tryParse(toWestern(_num.text));
  if (text.isEmpty) return setState(() => err = tr('اكتب نص الذكر'));
  if (n == null || n < 1 || n > 100000) return setState(() => err = tr('العدد من 1 إلى 100000'));  // ✅ تصحيح
  Navigator.pop(context, Dhikr(id: DateTime.now().microsecondsSinceEpoch.toString(), text: text, target: n));
}
  @override Widget build(BuildContext context) => AlertDialog(
    title: Text(tr('إضافة ذكر')), scrollable: true,
    content: Column(mainAxisSize: MainAxisSize.min, children: [
      TextField(controller: _txt, autofocus: true, minLines: 1, maxLines: 3, textDirection: TextDirection.rtl, textInputAction: TextInputAction.next, decoration: InputDecoration(labelText: tr('نص الذكر'))),
      const SizedBox(height: 12),
      TextField(controller: _num, keyboardType: TextInputType.number, inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9٠-٩]'))], decoration: InputDecoration(labelText: tr('عدد التسبيحات (الهدف)'), errorText: err)),
    ]),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('إلغاء'))),
      FilledButton(onPressed: _ok, child: Text(tr('إضافة'))),
    ],
  );
}

Future<bool> toggleOverlay(BuildContext context, bool on) async {
  final m = ScaffoldMessenger.of(context);
  void say(String text) => m..hideCurrentSnackBar()..showSnackBar(SnackBar(content: Text(text)));
  final mq = MediaQuery.sizeOf(context);
  final shortest = math.min(mq.width, mq.height), longest = math.max(mq.width, mq.height);
  final dpr = MediaQuery.devicePixelRatioOf(context);
  try {
    if (!on) {
      await FlutterOverlayWindow.closeOverlay();
      say(tr('تم إيقاف الزر العائم'));
      return false;
    }
    var ok = await FlutterOverlayWindow.isPermissionGranted();
    if (!ok) ok = (await FlutterOverlayWindow.requestPermission()) ?? false;
    if (!ok) ok = await FlutterOverlayWindow.isPermissionGranted();
    if (!ok) {
      say(tr('فعّل صلاحية "الظهور فوق التطبيقات" ثم أعد المحاولة'));
      return false;
    }
    final pr = await SharedPreferences.getInstance();
    await pr.setDouble('sw', shortest);
    await pr.setDouble('sh', longest);
    final px = (compactFor(shortest) * dpr).round();
    await FlutterOverlayWindow.showOverlay(
      enableDrag: true,
      overlayTitle: appName,
      overlayContent: tr('الزر العائم يعمل'),
      flag: OverlayFlag.defaultFlag,
      alignment: OverlayAlignment.centerRight,
      visibility: NotificationVisibility.visibilityPublic,
      positionGravity: PositionGravity.none,
      height: px,
      width: px,
    );
    say(tr('تم تشغيل الزر العائم'));
    return true;
  } catch (_) {
    say(tr('تعذر تشغيل الزر العائم'));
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
  @override Widget build(BuildContext context) => Switch(
    value: on,
    onChanged: (v) async { final r = await toggleOverlay(context, v); if (mounted) setState(() => on = r); },
  );
}

final _look = ValueNotifier<String>('0|true|${defaultLang()}');
@pragma('vm:entry-point')
void overlayMain() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(ValueListenableBuilder<String>(
    valueListenable: _look,
    builder: (_, v, __) {
      final a = v.split('|');
      return themedApp(theme: int.tryParse(a[0]) ?? 0, amoled: a[1] == 'true', lang: a[2], home: const OverlayBody());
    },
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
    timer = Timer.periodic(const Duration(seconds: 1), (_) { _refresh(); _fixStale(); });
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
      setState(() { open = false; switching = true; });
      await _resizeWin(compact, compact, true);
      if (mounted) setState(() => switching = false);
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
    loadLang(q);
    _look.value = '${q.getInt('theme') ?? 0}|${q.getBool('amoled') ?? true}|${q.getString('lang') ?? defaultLang()}';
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
    setState(() { open = false; switching = true; });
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
    final cs = Theme.of(context).colorScheme;
    final cw = math.min(sw * 0.88, 380.0), ch = math.min(sh * 0.6, 560.0);
    return Stack(children: [
      Positioned.fill(child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: _closePanel, child: const ColoredBox(color: Color(0x99000000)))),
      Center(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque, onTap: () {},
          child: SizedBox(
            width: cw, height: ch,
            child: Material(
              color: cs.surfaceContainerHigh, borderRadius: BorderRadius.circular(24), clipBehavior: Clip.antiAlias, elevation: 8,
              child: Column(children: [
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 4, 0),
                  child: Row(children: [
                    Expanded(child: Text(tr('الأذكار'), style: TextStyle(color: cs.primary, fontSize: 16, fontWeight: FontWeight.bold))),
                    IconButton(tooltip: tr('عشوائي'), icon: const Icon(Icons.shuffle), onPressed: _random),
                    IconButton(tooltip: tr('رجوع'), icon: const Icon(Icons.close_fullscreen), onPressed: _closePanel),
                  ]),
                ),
                const Divider(height: 1),
                Expanded(
                  child: ListView.builder(
                    itemCount: list.length,
                    itemBuilder: (_, i) {
                      final x = list[i], on = i == sel;
                      return ListTile(
                        dense: true, selected: on, selectedTileColor: cs.secondaryContainer, selectedColor: cs.onSecondaryContainer,
                        leading: Icon(on ? Icons.radio_button_checked : Icons.radio_button_unchecked),
                        title: Text(x.text, maxLines: 2, overflow: TextOverflow.ellipsis, textDirection: TextDirection.rtl),
                        subtitle: Text('${digits(x.count, ar)} / ${digits(x.target, ar)}'),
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