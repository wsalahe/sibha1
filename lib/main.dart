import 'dart:convert';
import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart' hide Text;
import 'i18n.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'places.dart';
import 'astro.dart';

const gold = Color(0xFFD4AF37);
const teal = Color(0xFF0C5C5E);
const mint = Color(0xFF13A78F);
const goal = 10000000;
const sceneGoal = 3000000000;

const kinds = <String>[
  'أستغفر الله',
  'أستغفر الله العظيم',
  'أستغفر الله العظيم وأتوب إليه',
  'أستغفر الله العظيم الذي لا إله إلا هو الحي القيوم وأتوب إليه',
  'أستغفر الله الذي لا إله إلا هو وأتوب إليه',
  'أستغفر الله العظيم من كل ذنب وأتوب إليه',
  'رب اغفر لي وتب علي إنك أنت التواب الرحيم',
  'رب اغفر لي وارحمني وأنت خير الراحمين',
  'اللهم اغفر لي ذنبي كله دقه وجله وأوله وآخره وعلانيته وسره',
  'اللهم اغفر لي ولوالدي وللمؤمنين والمؤمنات',
  'أستغفر الله من كل ذنب أذنبته عمداً أو خطأً سراً أو علانية',
  'اللهم إنك عفو تحب العفو فاعف عني',
  'لا إله إلا أنت سبحانك إني كنت من الظالمين',
  'ربنا اغفر لنا ذنوبنا وإسرافنا في أمرنا',
  'سيد الاستغفار: اللهم أنت ربي لا إله إلا أنت خلقتني وأنا عبدك وأنا على عهدك ووعدك ما استطعت، أعوذ بك من شر ما صنعت، أبوء لك بنعمتك علي وأبوء بذنبي فاغفر لي فإنه لا يغفر الذنوب إلا أنت',
  // أذكار وتسبيح (من ١٥)
  'سبحان الله',
  'الحمد لله',
  'الله أكبر',
  'لا إله إلا الله',
  'لا إله إلا الله وحده لا شريك له، له الملك وله الحمد وهو على كل شيء قدير',
  'سبحان الله وبحمده',
  'سبحان الله العظيم وبحمده',
  'سبحان الله وبحمده، سبحان الله العظيم',
  'لا حول ولا قوة إلا بالله',
  'اللهم صل وسلم على نبينا محمد',
  'سبحان الله والحمد لله ولا إله إلا الله والله أكبر',
  'سبحان الله وبحمده عدد خلقه ورضا نفسه وزنة عرشه ومداد كلماته',
];
const firstDhikr = 15;

// عدد الحسنات المنصوص عليه: لكل (statedUnit) تكرار تُكتب (statedVal) حسنة. 0 = لا رقم منصوص.
const statedUnit = <int>[0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 100, 0, 0, 0, 100, 0, 0, 0, 0, 0, 0, 0];
const statedVal = <int>[0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1000, 0, 0, 0, 100, 0, 0, 0, 0, 0, 0, 0];

// الفضل المذكور نصاً لكل عبارة (فارغ = لا يوجد نص صحيح بفضل خاص بها).
const rewards = <String>[
  '', '', '', 
  'فضل مذكور: «غُفر له وإن كان فرّ من الزحف» — أبو داود ١٥١٧ والترمذي ٣٥٧٧ (صححه الألباني).',
  '', '',
  '',
  '',
  '',
  'فضل مذكور: «كتب الله له بكل مؤمن ومؤمنة حسنة» — الطبراني (حسّنه الألباني في صحيح الجامع). عدد غير محدد، فلا يُحسب رقماً.',
  '',
  '',
  'فضل مذكور: «لم يدعُ بها مسلم في شيء إلا استجاب الله له» — الترمذي ٣٥٠٥ (صحيح).',
  '',
  'فضل مذكور: من قالها بيقين نهاراً فمات قبل المساء فهو من أهل الجنة، ومثله ليلاً — البخاري ٦٣٠٦.',
  'عدد مذكور: «يسبّح مائة تسبيحة فيُكتب له ألف حسنة أو يُحطّ عنه ألف خطيئة» — مسلم ٢٦٩٨. (الحساب بالتناسب: ١٠ لكل تسبيحة؛ «أو» تعني أن الأمر قد يكون حطّ خطايا بدل الحسنات)',
  'فضل مذكور: «والحمد لله تملأ الميزان» — مسلم ٢٢٣.',
  'فضل مذكور: «بكل تكبيرة صدقة» — مسلم ١٠٠٦.',
  'فضل مذكور: «أفضل الذكر لا إله إلا الله» — الترمذي ٣٣٨٣ (حسّنه الألباني).',
  'عدد مذكور: من قالها مائة مرة في اليوم كُتبت له مائة حسنة ومُحيت عنه مائة سيئة وكانت له عِدل عشر رقاب — البخاري ٣٢٩٣ ومسلم ٢٦٩١. (الحساب بالتناسب: حسنة لكل مرة حسب النص، دون ضرب في ١٠)',
  'فضل مذكور: من قالها مائة مرة في اليوم حُطّت خطاياه وإن كانت مثل زبد البحر — البخاري ٦٤٠٥ ومسلم ٢٦٩١.',
  'فضل مذكور: «من قال سبحان الله العظيم وبحمده غُرست له نخلة في الجنة» — الترمذي ٣٤٦٤ (حسن صحيح).',
  'فضل مذكور: «كلمتان خفيفتان على اللسان، ثقيلتان في الميزان، حبيبتان إلى الرحمن» — البخاري ٦٤٠٦ ومسلم ٢٦٩٤.',
  'فضل مذكور: «كنز من كنوز الجنة» — البخاري ٤٢٠٥ ومسلم ٢٧٠٤.',
  'فضل مذكور: «من صلى عليّ صلاة صلى الله عليه بها عشراً» — مسلم ٤٠٨.',
  'فضل مذكور: «لأن أقولها أحب إليّ مما طلعت عليه الشمس» — مسلم ٢٦٩٥.',
  'فضل مذكور: قال النبي ﷺ إنها أربع كلمات لو وُزنت بما قالته جويرية من التسبيح الطويل لوزنتهن — مسلم ٢٧٢٦.',
];
const baselineNote = 'تقدير لا وعد: لم يرد حديث صحيح أو حسن بعدد حسنات محدد لأي عبارة هنا، فالحساب بالقاعدة القرآنية: «مَن جَاءَ بِالْحَسَنَةِ فَلَهُ عَشْرُ أَمْثَالِهَا» (الأنعام ١٦٠). كل استغفار = حسنة × ١٠. الله يضاعف لمن يشاء وهو أعلم بقبول العمل.';

String rewardOf(int i) => i < rewards.length ? rewards[i] : '';
/// حسنات نوع واحد: بالنص إن وُجد رقم منصوص (بالتناسب)، وإلا تقدير ×١٠.
({int value, bool stated}) hasanatOf(int i, int n) {
  if (i < statedUnit.length && statedUnit[i] > 0) return (value: n * statedVal[i] ~/ statedUnit[i], stated: true);
  return (value: n * 10, stated: false);
}

const dailyGoal = 20000;
const weeklyGoal = 140000;
const perDayForMonthYear = 20000;
int daysInMonthOf(DateTime d) => DateTime(d.year, d.month + 1, 0).day;
int daysInYearOf(DateTime d) => DateTime(d.year, 12, 31).difference(DateTime(d.year, 1, 1)).inDays + 1;
String dayKey(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
int sumDays(Map<String, dynamic> days, DateTime from, DateTime to) {
  var t = 0;
  for (var d = DateTime(from.year, from.month, from.day); !d.isAfter(to); d = DateTime(d.year, d.month, d.day + 1)) {
    t += (days[dayKey(d)] as num?)?.toInt() ?? 0;
  }
  return t;
}

String ad(int n) => n.toString().split('').map((d) => String.fromCharCode(0x660 + int.parse(d))).join();
String adg(int n) {
  final s = n.toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('٬');
    b.write(String.fromCharCode(0x660 + int.parse(s[i])));
  }
  return b.toString();
}

String todayKey() => DateTime.now().toIso8601String().substring(0, 10);

final plugin = FlutterLocalNotificationsPlugin();
late SharedPreferences prefs;

Future<void> initNotif() async {
  tzdata.initializeTimeZones();
  try {
    tz.setLocalLocation(tz.getLocation(await FlutterTimezone.getLocalTimezone()));
  } catch (_) {}
  await plugin.initialize(const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')));
}

Future<bool> scheduleHourly() async {
  final a = plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
  for (var h = 0; h < 24; h++) {
    await plugin.cancel(100 + h);
  }
  if (!(prefs.getBool('notif') ?? true)) return false;
  await a?.requestNotificationsPermission();
  final hours = (prefs.getStringList('hours') ?? [for (var h = 7; h <= 23; h++) '$h']).map(int.parse);
  bool exact = false;
  try {
    exact = await a?.canScheduleExactNotifications() ?? false;
  } catch (_) {}
  final now = tz.TZDateTime.now(tz.local);
  for (final h in hours) {
    var t = tz.TZDateTime(tz.local, now.year, now.month, now.day, h);
    if (!t.isAfter(now)) t = t.add(const Duration(days: 1));
    await plugin.zonedSchedule(
      100 + h,
      'سبحة',
      'حان وقت الاستغفار: أستغفر الله العظيم وأتوب إليه',
      t,
      const NotificationDetails(
        android: AndroidNotificationDetails('sibha_istighfar_v2', 'تذكير الاستغفار كل ساعة',
            channelDescription: 'صوت الاستغفار كل ساعة',
            importance: Importance.max,
            priority: Priority.high,
            playSound: true,
            sound: RawResourceAndroidNotificationSound('istighfar2'),
            audioAttributesUsage: AudioAttributesUsage.notification),
      ),
      androidScheduleMode: exact ? AndroidScheduleMode.exactAllowWhileIdle : AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }
  return exact;
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  prefs = await SharedPreferences.getInstance();
  try {
    await initNotif();
    await scheduleHourly();
  } catch (_) {}
  try {
    await loadPlace();
    await loadLang();
  } catch (_) {}
  runApp(const SibhaApp());
}

class SibhaApp extends StatelessWidget {
  const SibhaApp({super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<String>(valueListenable: langN, builder: (context, lc, _) => MaterialApp(
        title: 'سبحة',
        debugShowCheckedModeBanner: false,
        locale: Locale(lc),
        builder: (c, w) => Directionality(textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr, child: w!),
        theme: ThemeData(
          useMaterial3: true,
          brightness: Brightness.dark,
          colorScheme: ColorScheme.fromSeed(seedColor: teal, brightness: Brightness.dark),
          fontFamily: 'Tajawal',
        ),
        home: const SibhaPage(),
      ));
}

class SibhaPage extends StatefulWidget {
  const SibhaPage({super.key});
  @override
  State<SibhaPage> createState() => _SibhaPageState();
}

class _SibhaPageState extends State<SibhaPage> with WidgetsBindingObserver {
  Timer? midnight;
  bool down = false;
  int kind = 0, target = 100, round = 0, lifetime = 0, today = 0;
  List<int> perKind = List.filled(kinds.length, 0);
  Map<String, dynamic> days = {};
  bool pulse = false;

  @override
  void initState() {
    super.initState();
    final p = prefs;
    kind = (p.getInt('kind') ?? 0).clamp(0, kinds.length - 1);
    target = p.getInt('target') ?? 100;
    round = p.getInt('round') ?? 0;
    lifetime = p.getInt('lifetime') ?? 0;
    try {
      days = jsonDecode(p.getString('days') ?? '{}') as Map<String, dynamic>;
      final pk = (jsonDecode(p.getString('perkind') ?? '[]') as List).cast<int>();
      for (var i = 0; i < pk.length && i < perKind.length; i++) {
        perKind[i] = pk[i];
      }
    } catch (_) {}
    // إصلاح بيانات قديمة: مجموع الأيام لا يزيد عن الإجمالي (الأيام الأقدم صحيحة والأحدث هي المتضخمة)
    var remaining = lifetime;
    final ks = days.keys.toList()..sort();
    for (final k in ks) {
      var v = (days[k] as num?)?.toInt() ?? 0;
      if (v > remaining) v = remaining;
      if (v < 0) v = 0;
      days[k] = v;
      remaining -= v;
    }
    today = (days[todayKey()] as num?)?.toInt() ?? 0;
    p.setString('days', jsonEncode(days));
    WidgetsBinding.instance.addObserver(this);
    scheduleMidnight();
  }

  void refreshDay() {
    final t = (days[todayKey()] as num?)?.toInt() ?? 0;
    if (mounted && t != today) {
      setState(() => today = t);
    } else {
      today = t;
    }
  }

  void scheduleMidnight() {
    midnight?.cancel();
    final n = DateTime.now();
    final next = DateTime(n.year, n.month, n.day + 1, 0, 0, 1);
    midnight = Timer(next.difference(n), () {
      refreshDay();
      scheduleMidnight();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      refreshDay();
      scheduleMidnight();
    }
  }

  @override
  void dispose() {
    midnight?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void save() {
    prefs.setInt('kind', kind);
    prefs.setInt('target', target);
    prefs.setInt('round', round);
    prefs.setInt('lifetime', lifetime);
    prefs.setString('days', jsonEncode(days));
    prefs.setString('perkind', jsonEncode(perKind));
  }

  void tap() {
    setState(() {
      today = (days[todayKey()] as num?)?.toInt() ?? 0;
      lifetime++;
      today++;
      days[todayKey()] = today;
      round++;
      perKind[kind]++;
      pulse = !pulse;
    });
    if (target > 0 && round >= target) {
      HapticFeedback.heavyImpact();
      setState(() => round = 0);
    } else {
      HapticFeedback.lightImpact();
    }
    save();
  }

  void undo() {
    if (lifetime <= 0) return;
    setState(() {
      today = (days[todayKey()] as num?)?.toInt() ?? 0;
      lifetime = lifetime > 0 ? lifetime - 1 : 0;
      if (today > 0) today--;
      days[todayKey()] = today;
      if (round > 0) {
        round--;
      } else if (target > 0) {
        round = target - 1;
      }
      if (perKind[kind] > 0) perKind[kind]--;
    });
    HapticFeedback.selectionClick();
    save();
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(duration: Duration(seconds: 1), content: Text('تم التراجع عن تسبيحة واحدة')));
  }

  void openPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF14262B),
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('الهدف في كل دورة', style: TextStyle(fontSize: 18, color: gold)),
            Wrap(spacing: 8, children: [
              for (final t in const [33, 100, 1000, 0])
                ChoiceChip(
                  label: Text(t == 0 ? 'مفتوح' : ad(t)),
                  selected: t == target,
                  selectedColor: gold.withValues(alpha: .45),
                  onSelected: (_) {
                    setState(() { target = t; round = 0; });
                    save();
                    setS(() {});
                  },
                ),
            ]),
            const SizedBox(height: 12),
            for (var i = 0; i < kinds.length; i++) ...[
              if (i == 0) const Padding(padding: EdgeInsets.only(top: 4), child: Text('الاستغفار', style: TextStyle(fontSize: 18, color: gold))),
              if (i == firstDhikr) const Padding(padding: EdgeInsets.only(top: 12), child: Text('التسبيح والأذكار', style: TextStyle(fontSize: 18, color: gold))),
              ListTile(
                dense: true,
                title: Text(kinds[i], style: TextStyle(fontSize: 15, color: i == kind ? gold : Colors.white)),
                trailing: i == kind ? const Icon(Icons.check, color: gold) : null,
                onTap: () {
                  setState(() { kind = i; round = 0; });
                  save();
                  Navigator.pop(ctx);
                },
              ),
            ],
          ]),
        ),
      )),
    );
  }

  Widget roundBtn(String label, IconData icon, VoidCallback onTap, Color bg) => GestureDetector(
        onTap: onTap,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 58, height: 58,
            decoration: BoxDecoration(shape: BoxShape.circle, color: bg, boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 6)]),
            child: Icon(icon, color: Colors.white, size: 28),
          ),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(fontSize: 13, color: Colors.white, shadows: [Shadow(color: Colors.black87, blurRadius: 4)])),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final roundProg = target == 0 ? 1.0 : round / target;
    final f = growthOf(lifetime);
    final lush = f > 0.45;
    final titleColor = f > 0.75 ? Colors.white : const Color(0xFF4A2F1B);
    Color stageC(List<Color> cs) {
      final x = (f * 3).clamp(0.0, 3.0);
      final i = x.floor().clamp(0, 2);
      return Color.lerp(cs[i], cs[i + 1], x - i)!;
    }
    final accent = stageC(const [Color(0xFF8D6E3F), Color(0xFF2A9D8F), Color(0xFF1F9D7A), Color(0xFF14B8A6)]);
    final glow = stageC(const [Color(0xFFE8B96B), Color(0xFF7FE3D0), Color(0xFF5EEAD4), Color(0xFF7FE3D0)]);
    final dailyP = (today / dailyGoal).clamp(0.0, 1.0);
    return Scaffold(
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: tap,
        onTapDown: (_) => setState(() => down = true),
        onTapUp: (_) => setState(() => down = false),
        onTapCancel: () => setState(() => down = false),
        child: Stack(fit: StackFit.expand, children: [
          ForestBg(lifetime: lifetime),
          const Positioned.fill(child: SkyOverlay()),
          SafeArea(
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Row(children: [
                  IconButton(icon: Icon(Icons.settings, color: titleColor), tooltip: tr('الإعدادات'), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsPage()))),
                  IconButton(icon: Icon(Icons.notifications_active, color: titleColor), tooltip: tr('التذكير'), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotifPage()))),
                  const Spacer(),
                  IconButton(icon: Icon(Icons.undo, color: titleColor), tooltip: tr('تراجع عن تسبيحة'), onPressed: undo),
                ]),
              ),
              Text('السبحة الإلكترونية', style: TextStyle(fontFamily: 'Amiri', fontSize: 34, color: titleColor, fontWeight: FontWeight.bold, shadows: const [Shadow(color: Color(0x88FFFFFF), blurRadius: 6)])),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: openPicker,
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 20),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(color: const Color(0xAA0E2A30), borderRadius: BorderRadius.circular(18), border: Border.all(color: gold.withValues(alpha: .6))),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.arrow_drop_down, color: gold),
                    Flexible(child: Text(kinds[kind], maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: TextStyle(fontSize: kinds[kind].length > 40 ? 14 : 19, color: Colors.white, height: 1.4, fontWeight: FontWeight.bold))),
                  ]),
                ),
              ),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: SizedBox(
                    width: 360,
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      const SizedBox(height: 6),
                      Text(adg(lifetime), style: TextStyle(fontFamily: 'Cairo', fontVariations: const [FontVariation('wght', 800)], fontSize: 40, color: titleColor, fontWeight: FontWeight.bold, shadows: const [Shadow(color: Color(0x99FFFFFF), blurRadius: 8)])),
                      AnimatedScale(
                        scale: pulse ? 1.04 : 1.0,
                        duration: const Duration(milliseconds: 90),
                        child: SizedBox(width: 230, height: 230, child: AnimatedWell(prog: roundProg, lush: lush)),
                      ),
                      Text(target == 0 ? 'الدورة: ${ad(round)}' : 'الدورة: ${ad(round)} / ${ad(target)}', style: const TextStyle(fontSize: 16, color: Colors.white, shadows: [Shadow(color: Colors.black87, blurRadius: 5)])),
                      SizedBox(width: 360, height: 60, child: CustomPaint(painter: StreamsPainter(f, lifetime > 0, roundProg))),
                      Text('اليوم: ${adg(today)}  ·  ${stageOf(f)}', style: const TextStyle(fontSize: 16, color: gold, fontWeight: FontWeight.bold, shadows: [Shadow(color: Colors.black87, blurRadius: 5)])),
                      const SizedBox(height: 4),
                      SizedBox(
                        width: 230,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(5),
                          child: Stack(children: [
                            Container(height: 8, color: Colors.black38),
                            FractionallySizedBox(widthFactor: dailyP, child: Container(height: 8, decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF14B8A6), Color(0xFF7BC47F), Color(0xFFD4AF37)])))),
                          ]),
                        ),
                      ),
                      Text('هدف اليوم ${adg(today)} / ${adg(dailyGoal)}', style: const TextStyle(fontSize: 12, color: Colors.white, shadows: [Shadow(color: Colors.black87, blurRadius: 4)])),
                    ]),
                  ),
                ),
              ),
              Directionality(
                textDirection: TextDirection.ltr,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 18),
                  child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, crossAxisAlignment: CrossAxisAlignment.end, children: [
                    roundBtn('إعادة', Icons.refresh, () { setState(() => round = 0); save(); }, accent),
                    AnimatedScale(
                      scale: down ? 0.93 : 1.0,
                      duration: const Duration(milliseconds: 90),
                      child: GestureDetector(
                        onTap: tap,
                        child: Container(
                          width: 132, height: 132,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(colors: [Color.lerp(accent, Colors.white, 0.35)!, accent, Color.lerp(accent, Colors.black, 0.3)!], stops: const [0.0, 0.65, 1.0]),
                            border: Border.all(color: glow, width: 4),
                            boxShadow: [
                              BoxShadow(color: glow.withValues(alpha: .55), blurRadius: 24, spreadRadius: 2),
                              BoxShadow(color: glow.withValues(alpha: .30), blurRadius: 48, spreadRadius: 6),
                            ],
                          ),
                          alignment: Alignment.center,
                          child: const Text('اضغط\nللتسبيح', textAlign: TextAlign.center, style: TextStyle(fontFamily: 'Amiri', fontSize: 25, color: Colors.white, fontWeight: FontWeight.bold, height: 1.3, shadows: [Shadow(color: Colors.black54, blurRadius: 6)])),
                        ),
                      ),
                    ),
                    roundBtn('الإحصائيات', Icons.bar_chart, () => Navigator.push(context, MaterialPageRoute(builder: (_) => LogPage(days: days, perKind: perKind, lifetime: lifetime))), accent),
                  ]),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// شقوق الأرض الجافة حول البئر: تتلاشى مع نمو الأرض.
class CracksPainter extends CustomPainter {
  final double f;
  CracksPainter(this.f);
  @override
  void paint(Canvas c, Size s) {
    final a = (1 - f * 2.4).clamp(0.0, 1.0);
    if (a <= 0) return;
    final rnd = math.Random(11);
    final p = Paint()
      ..color = const Color(0xFF6B4423).withValues(alpha: .75 * a)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final origin = Offset(s.width / 2, s.height * 0.62);
    void branch(Offset from, double ang, double len, double w, int depth) {
      var pt = from;
      var an = ang;
      final steps = 5 + rnd.nextInt(3);
      for (var i = 0; i < steps; i++) {
        an += (rnd.nextDouble() - 0.5) * 0.9;
        final nx = pt + Offset(math.cos(an), math.sin(an)) * (len / steps);
        p.strokeWidth = w * (1 - i / steps * 0.6);
        c.drawLine(pt, nx, p);
        pt = nx;
        if (depth > 0 && rnd.nextDouble() < 0.35) branch(pt, an + (rnd.nextBool() ? 0.9 : -0.9), len * 0.45, w * 0.6, depth - 1);
      }
    }
    for (var i = 0; i < 11; i++) {
      final ang = math.pi * (0.05 + 0.9 * i / 10) + (rnd.nextDouble() - 0.5) * 0.2;
      branch(origin, ang, s.height * (0.22 + rnd.nextDouble() * 0.2), 3.2, 2);
    }
  }

  @override
  bool shouldRepaint(CracksPainter o) => o.f != f;
}

/// الحلقة الخارجية الرفيعة: التقدم نحو ٣ مليار. الحلقة الأكبر: الدورة الحالية.
class RingsPainter extends CustomPainter {
  final double goalProg, roundProg;
  RingsPainter(this.goalProg, this.roundProg);
  @override
  void paint(Canvas c, Size s) {
    final ctr = s.center(Offset.zero);
    final r1 = s.width / 2 - 6;
    final r2 = s.width / 2 - 24;
    final bg = Paint()
      ..style = PaintingStyle.stroke
      ..color = Colors.white12;
    c.drawCircle(ctr, r1, bg..strokeWidth = 5);
    c.drawCircle(ctr, r2, bg..strokeWidth = 14);
    final g = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 5
      ..color = const Color(0xFFFFE08A);
    final sweepG = math.max(goalProg * 2 * math.pi, 0.04);
    c.drawArc(Rect.fromCircle(center: ctr, radius: r1), -math.pi / 2, sweepG, false, g);
    final r = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 14
      ..color = gold;
    if (roundProg > 0) c.drawArc(Rect.fromCircle(center: ctr, radius: r2), -math.pi / 2, roundProg.clamp(0.0, 1.0) * 2 * math.pi, false, r);
    // خرزات صغيرة على الحلقة الكبيرة
    final dot = Paint()..color = Colors.white24;
    for (var i = 0; i < 40; i++) {
      final a = i * 2 * math.pi / 40;
      c.drawCircle(ctr + Offset(math.cos(a), math.sin(a)) * (r2 - 14), 2, dot);
    }
  }

  @override
  bool shouldRepaint(RingsPainter o) => o.goalProg != goalProg || o.roundProg != roundProg;
}

class LogPage extends StatelessWidget {
  final Map<String, dynamic> days;
  final List<int> perKind;
  final int lifetime;
  const LogPage({super.key, required this.days, required this.perKind, required this.lifetime});

  Widget goalBar(String title, int done, int goalN) {
    final p = goalN == 0 ? 0.0 : (done / goalN).clamp(0.0, 1.0);
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold))),
            Text('${adg(done)} / ${adg(goalN)}', style: const TextStyle(fontSize: 14, color: gold)),
          ]),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Stack(children: [
              Container(height: 10, color: Colors.white24),
              FractionallySizedBox(
                widthFactor: p,
                child: Container(height: 10, decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF14B8A6), Color(0xFF7BC47F), Color(0xFFD4AF37)]))),
              ),
            ]),
          ),
          const SizedBox(height: 4),
          Text(p >= 1 ? 'تم تحقيق الهدف ✓' : 'المتبقي ${adg(goalN - done)}  ·  ${ad((p * 100).floor())}٪', style: TextStyle(fontSize: 12, color: p >= 1 ? const Color(0xFF7BC47F) : Colors.white70)),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final keys = days.keys.toList()..sort((a, b) => b.compareTo(a));
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final sinceSat = (now.weekday + 1) % 7;
    final weekStart = today.subtract(Duration(days: sinceSat));
    final dayN = sumDays(days, today, today);
    final weekN = sumDays(days, weekStart, today);
    final monthN = sumDays(days, DateTime(now.year, now.month, 1), today);
    final yearN = sumDays(days, DateTime(now.year, 1, 1), today);
    final monthGoal = perDayForMonthYear * daysInMonthOf(now);
    final yearGoal = perDayForMonthYear * daysInYearOf(now);
    int sumKinds = 0, stated = 0, est = 0;
    for (var i = 0; i < perKind.length; i++) {
      sumKinds += perKind[i];
      final h = hasanatOf(i, perKind[i]);
      if (h.stated) {
        stated += h.value;
      } else {
        est += h.value;
      }
    }
    // غير المصنّف من إصدار قديم يُقدَّر ×١٠
    if (lifetime > sumKinds) est += (lifetime - sumKinds) * 10;
    return Scaffold(
      appBar: AppBar(title: const Text('الإحصائيات والسجل')),
      body: ListView(padding: const EdgeInsets.all(12), children: [
        const Padding(padding: EdgeInsets.all(8), child: Text('الأهداف', style: TextStyle(fontSize: 20, color: gold))),
        goalBar('اليوم (٢٠٬٠٠٠)', dayN, dailyGoal),
        goalBar('هذا الأسبوع (من السبت)', weekN, weeklyGoal),
        goalBar('هذا الشهر (${ad(daysInMonthOf(now))} يوماً × ٢٠٬٠٠٠)', monthN, monthGoal),
        goalBar('هذه السنة (${ad(daysInYearOf(now))} يوماً × ٢٠٬٠٠٠)', yearN, yearGoal),
        goalBar('الهدف الكبير', lifetime, goal),
        Card(child: ListTile(title: const Text('الإجمالي'), trailing: Text(adg(lifetime), style: const TextStyle(fontSize: 20, color: gold)))),
        Card(child: ListTile(
          title: const Text('الحسنات (مذكورة + تقدير)'),
          subtitle: Text('مذكورة بنص: ${adg(stated)}  ·  تقدير ×١٠: ${adg(est)}\n$baselineNote', style: const TextStyle(fontSize: 12)),
          trailing: Text(adg(stated + est), style: const TextStyle(fontSize: 20, color: gold)),
        )),
        const Padding(padding: EdgeInsets.all(8), child: Text('حسب النوع', style: TextStyle(fontSize: 20, color: gold))),
        for (var i = 0; i < kinds.length; i++)
          if (perKind[i] > 0) Builder(builder: (_) {
            final h = hasanatOf(i, perKind[i]);
            final rw = rewardOf(i);
            return ListTile(
              dense: true,
              isThreeLine: rw.isNotEmpty,
              title: Text(kinds[i], maxLines: 2, overflow: TextOverflow.ellipsis),
              subtitle: Text('العدد ${adg(perKind[i])}  ·  حسنات ${adg(h.value)} (${h.stated ? 'حسب النص' : 'تقدير ×١٠'})' + (rw.isNotEmpty ? '\n$rw' : '\nلا فضل خاص مذكور بنص صحيح لهذه العبارة'), style: const TextStyle(fontSize: 12)),
              trailing: Text(adg(perKind[i])),
            );
          }),
        if (lifetime > sumKinds) ListTile(dense: true, title: const Text('غير مصنّف (من إصدار قديم)'), trailing: Text(adg(lifetime - sumKinds))),
        const Padding(padding: EdgeInsets.all(8), child: Text('كل يوم', style: TextStyle(fontSize: 20, color: gold))),
        if (keys.isEmpty) const Padding(padding: EdgeInsets.all(8), child: Text('لا يوجد سجل بعد')),
        for (final k in keys) ListTile(dense: true, title: Text(k.split('-').reversed.map((x) => ad(int.parse(x))).join('/')), trailing: Text(adg((days[k] as num).toInt()))),
      ]),
    );
  }
}

class NotifPage extends StatefulWidget {
  const NotifPage({super.key});
  @override
  State<NotifPage> createState() => _NotifPageState();
}

class _NotifPageState extends State<NotifPage> {
  bool on = true;
  Set<int> hours = {};
  String note = '';

  @override
  void initState() {
    super.initState();
    on = prefs.getBool('notif') ?? true;
    hours = (prefs.getStringList('hours') ?? [for (var h = 7; h <= 23; h++) '$h']).map(int.parse).toSet();
  }

  Future<void> apply() async {
    await prefs.setBool('notif', on);
    await prefs.setStringList('hours', hours.map((e) => '$e').toList());
    bool exact = false;
    try {
      exact = await scheduleHourly();
    } catch (_) {}
    var pend = 0;
    try {
      pend = (await plugin.pendingNotificationRequests()).where((r) => r.id >= 100 && r.id < 124).length;
    } catch (_) {}
    setState(() => note = (on ? (exact ? 'تم الجدولة بدقة.' : 'تم الجدولة. قد يتأخر الإشعار دقائق ما لم تسمح بالمنبّهات الدقيقة.') : 'التذكير متوقف.') + (on ? '\nمجدول: $pend' : ''));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تذكير الاستغفار')),
      body: ListView(padding: const EdgeInsets.all(12), children: [
        SwitchListTile(title: const Text('تذكير بالصوت كل ساعة'), value: on, onChanged: (v) {
          on = v;
          apply();
        }),
        const Padding(padding: EdgeInsets.all(8), child: Text('الساعات التي يصلك فيها التذكير', style: TextStyle(fontSize: 18, color: gold))),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (var h = 0; h < 24; h++)
            FilterChip(
              label: Text('${ad(h)}:٠٠'),
              selected: hours.contains(h),
              selectedColor: gold.withValues(alpha: .35),
              onSelected: (s) {
                setState(() => s ? hours.add(h) : hours.remove(h));
                apply();
              },
            ),
        ]),
        const SizedBox(height: 14),
        OutlinedButton.icon(
          icon: const Icon(Icons.alarm_on),
          label: const Text('السماح بالمنبّهات الدقيقة'),
          onPressed: () async {
            final a = plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
            await a?.requestExactAlarmsPermission();
            await apply();
          },
        ),
        OutlinedButton.icon(
          icon: const Icon(Icons.battery_saver),
          label: const Text('استثناء التطبيق من توفير البطارية'),
          onPressed: () => nativeCh.invokeMethod('batteryOpt'),
        ),
        OutlinedButton.icon(
          icon: const Icon(Icons.volume_up),
          label: const Text('تجربة الإشعار الآن'),
          onPressed: () async {
            final a = plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
            await a?.requestNotificationsPermission();
            await plugin.show(
              99,
              'سبحة',
              'تجربة صوت الاستغفار',
              const NotificationDetails(
                android: AndroidNotificationDetails('sibha_istighfar_v2', 'تذكير الاستغفار كل ساعة',
                    importance: Importance.max, priority: Priority.high, playSound: true, sound: RawResourceAndroidNotificationSound('istighfar2'), audioAttributesUsage: AudioAttributesUsage.notification),
              ),
            );
          },
        ),
        Padding(padding: const EdgeInsets.all(8), child: Text(note)),
        const Padding(
          padding: EdgeInsets.all(8),
          child: Text('لو الصوت لا يصل: اسمح للتطبيق بالإشعارات و«التنبيهات والتذكيرات»، وأوقف توفير البطارية للتطبيق، وتأكد أن الهاتف ليس صامتاً.', style: TextStyle(color: Colors.white70, height: 1.5)),
        ),
      ]),
    );
  }
}


/// ٠..١ حسب العدد الكلي (لوغاريتمي حتى ٣ مليار) فتتغير الخلفية تدريجياً من صحراء إلى غابة مثمرة.
double growthOf(int n) => (math.log(1 + n) / math.log(1 + sceneGoal)).clamp(0.0, 1.0);

String stageOf(double f) => f < 0.25 ? 'صحراء' : f < 0.5 ? 'أرض تخضرّ' : f < 0.75 ? 'واحة' : 'غابة مثمرة';

class ForestBg extends StatelessWidget {
  final int lifetime;
  const ForestBg({super.key, required this.lifetime});
  @override
  Widget build(BuildContext context) {
    final f = growthOf(lifetime);
    final dawn = (f / 0.5).clamp(0.0, 1.0);
    final garden = ((f - 0.35) / 0.5).clamp(0.0, 1.0);
    return Stack(fit: StackFit.expand, children: [
      Image.asset('assets/bg_desert.png', fit: BoxFit.cover),
      AnimatedOpacity(opacity: dawn, duration: const Duration(seconds: 1), child: Image.asset('assets/bg_dawn.png', fit: BoxFit.cover)),
      AnimatedOpacity(opacity: garden, duration: const Duration(seconds: 1), child: Image.asset('assets/bg_garden.png', fit: BoxFit.cover)),
      CustomPaint(painter: TreesPainter(f)),
    ]);
  }
}

class TreesPainter extends CustomPainter {
  final double f;
  TreesPainter(this.f);
  @override
  void paint(Canvas c, Size s) {
    // أشجار مسطحة بأسلوب ستايل ٤، كل شجرة تظهر وتكبر عند عتبة معينة
    const n = 16;
    final rnd = math.Random(7);
    final ground = s.height * 0.78;
    for (var i = 0; i < n; i++) {
      final x = (0.04 + 0.92 * ((i * 0.618) % 1.0)) * s.width;
      final y = ground + rnd.nextDouble() * s.height * 0.2;
      final start = 0.30 + 0.60 * i / n;
      final g = ((f - start) / 0.12).clamp(0.0, 1.0);
      if (g <= 0) continue;
      final h = (50 + rnd.nextDouble() * 40) * g * (0.7 + (y - ground) / s.height * 2);
      final trunk = Paint()..color = const Color(0xFF7A4B2A);
      c.drawRect(Rect.fromLTWH(x - h * 0.06, y - h, h * 0.12, h), trunk);
      final crown = Paint()..color = Color.lerp(const Color(0xFF6BAA55), const Color(0xFF3F8F4A), (i % 4) / 3)!;
      c.drawCircle(Offset(x, y - h), h * 0.42, crown);
      c.drawCircle(Offset(x - h * 0.25, y - h * 0.8), h * 0.28, crown);
      c.drawCircle(Offset(x + h * 0.25, y - h * 0.8), h * 0.28, crown);
      if (f > 0.7 && g >= 1) {
        final fruit = Paint()..color = const Color(0xFFE85D4A);
        for (var k = 0; k < 4; k++) {
          c.drawCircle(Offset(x + (k - 1.5) * h * 0.16, y - h * (0.95 + (k % 2) * 0.12)), h * 0.05, fruit);
        }
      }
    }
  }

  @override
  bool shouldRepaint(TreesPainter o) => o.f != f;
}


/// بئر حجري مرسوم: يرتفع الماء داخله مع تقدم الدورة.
class AnimatedWell extends StatefulWidget {
  final double prog;
  final bool lush;
  const AnimatedWell({super.key, required this.prog, this.lush = false});
  @override
  State<AnimatedWell> createState() => _AnimatedWellState();
}

class _AnimatedWellState extends State<AnimatedWell> with SingleTickerProviderStateMixin {
  late final AnimationController ctl;
  @override
  void initState() {
    super.initState();
    ctl = AnimationController(vsync: this, duration: const Duration(seconds: 4))..repeat();
  }

  @override
  void dispose() {
    ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        child: CustomPaint(painter: WellPainter(widget.prog, lush: widget.lush, t: ctl)),
      );
}

class WellPainter extends CustomPainter {
  final double prog;
  final bool lush;
  final Animation<double>? t;
  WellPainter(this.prog, {this.lush = false, this.t}) : super(repaint: t);
  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height;
    final tt = t?.value ?? 0.0;
    // ظل تحت البئر
    c.drawOval(Rect.fromLTWH(w * 0.05, h * 0.86, w * 0.9, h * 0.10), Paint()..color = const Color(0x55000000));
    // جسم البئر الحجري بتدرج
    final body = Rect.fromLTWH(w * 0.12, h * 0.40, w * 0.76, h * 0.50);
    c.drawRRect(
        RRect.fromRectAndRadius(body, const Radius.circular(12)),
        Paint()
          ..shader = const LinearGradient(colors: [Color(0xFF857A6B), Color(0xFFB3A793), Color(0xFF857A6B)]).createShader(body));
    final line = Paint()
      ..color = const Color(0xFF5E564B)
      ..strokeWidth = 1.8;
    for (var r = 1; r < 4; r++) {
      final y = body.top + body.height * r / 4;
      c.drawLine(Offset(body.left + 4, y), Offset(body.right - 4, y), line);
      for (var k = 0; k < 5; k++) {
        final x = body.left + body.width * (k + (r.isEven ? 0.5 : 0.0)) / 5;
        if (x > body.left + 4 && x < body.right - 4) c.drawLine(Offset(x, y - body.height / 4), Offset(x, y), line);
      }
    }
    if (lush) {
      final moss = Paint()..color = const Color(0xCC4E9A4A);
      for (var i = 0; i < 6; i++) {
        c.drawOval(Rect.fromLTWH(body.left + 6 + i * body.width / 6.5, body.bottom - 10, 22, 9), moss);
      }
    }
    // الفوهة
    final rim = Rect.fromLTWH(w * 0.08, h * 0.30, w * 0.84, h * 0.20);
    c.drawOval(rim, Paint()..color = const Color(0xFFC9BEAA));
    final hole = rim.deflate(8);
    c.drawOval(hole, Paint()..color = const Color(0xFF4A423A));
    // الماء بموجة جيبية متحركة
    final lvl = 0.25 + 0.65 * prog.clamp(0.0, 1.0);
    final top = hole.bottom - hole.height * lvl;
    c.save();
    c.clipPath(Path()..addOval(hole));
    for (var layer = 0; layer < 2; layer++) {
      final path = Path()..moveTo(hole.left, hole.bottom);
      for (var x = 0.0; x <= hole.width; x += 3) {
        final ph = (tt + layer * 0.5) * 2 * math.pi;
        final y = top + math.sin(x / hole.width * 2 * math.pi * 2 + ph * (layer == 0 ? 1 : -1)) * (layer == 0 ? 3.0 : 2.0);
        path.lineTo(hole.left + x, y);
      }
      path.lineTo(hole.right, hole.bottom);
      path.close();
      c.drawPath(path, Paint()..color = layer == 0 ? const Color(0xFF3FA9F5) : const Color(0x884FC3F7));
    }
    // لمعة على الماء
    c.drawOval(Rect.fromLTWH(hole.left + hole.width * 0.2, top + 2, hole.width * 0.25, 3), Paint()..color = Colors.white38);
    c.restore();
    c.drawOval(
        hole,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = const Color(0xFF8A7F70));
    // قطرات ماء تسقط وتتكوّن حلقات عند السطح
    final cx = hole.center.dx;
    for (var i = 0; i < 3; i++) {
      final ph = (tt + i / 3) % 1.0;
      final x = cx + (i - 1) * hole.width * 0.22;
      final y0 = h * 0.12, y1 = top - 2;
      if (ph < 0.75) {
        final y = y0 + (y1 - y0) * (ph / 0.75) * (ph / 0.75);
        final dp = Path()
          ..moveTo(x, y - 7)
          ..quadraticBezierTo(x + 4, y, x, y + 3)
          ..quadraticBezierTo(x - 4, y, x, y - 7);
        c.drawPath(dp, Paint()..color = const Color(0xFF8FD3FF));
      } else {
        final k = (ph - 0.75) / 0.25;
        c.drawOval(Rect.fromCenter(center: Offset(x, y1 + 2), width: 6 + 18 * k, height: 2 + 5 * k),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.5
              ..color = Colors.white.withValues(alpha: 1 - k));
      }
    }
    // أعمدة وسقف مثلث وبكرة ودلو
    final post = Paint()..color = const Color(0xFF7A4B2A);
    c.drawRect(Rect.fromLTWH(w * 0.14, h * 0.10, w * 0.05, h * 0.28), post);
    c.drawRect(Rect.fromLTWH(w * 0.81, h * 0.10, w * 0.05, h * 0.28), post);
    c.drawRect(Rect.fromLTWH(w * 0.20, h * 0.15, w * 0.60, h * 0.025), Paint()..color = const Color(0xFF5E3A1E));
    final roof = Path()
      ..moveTo(w * 0.06, h * 0.12)
      ..lineTo(w * 0.5, h * 0.00)
      ..lineTo(w * 0.94, h * 0.12)
      ..close();
    c.drawPath(roof, Paint()..color = const Color(0xFFA0622D));
    c.drawPath(roof, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = const Color(0xFF6B3F18));
    // الحبل والدلو يتأرجحان قليلاً
    final sw = math.sin(tt * 2 * math.pi) * 2;
    c.drawLine(Offset(w * 0.5, h * 0.165), Offset(w * 0.5 + sw, h * 0.27), Paint()..color = const Color(0xFFD9C49A)..strokeWidth = 2);
    final bk = Rect.fromCenter(center: Offset(w * 0.5 + sw, h * 0.295), width: w * 0.10, height: h * 0.055);
    c.drawRRect(RRect.fromRectAndRadius(bk, const Radius.circular(4)), Paint()..color = const Color(0xFF8B5A2B));
    c.drawCircle(Offset(w * 0.5, h * 0.165), 5, Paint()..color = const Color(0xFF3A2A1A));
  }

  @override
  bool shouldRepaint(WellPainter o) => o.prog != prog || o.lush != lush;
}

/// الماء يخرج من شقوق الأرض تحت البئر ويجري يميناً ويساراً، وكلما زاد الاستغفار طال المجرى واخضرّت الأرض حوله.
class StreamsPainter extends CustomPainter {
  final double f, started, round;
  StreamsPainter(double growth, bool st, this.round)
      : f = growth,
        started = st ? 1 : 0;
  @override
  void paint(Canvas c, Size s) {
    final cx = s.width / 2, y0 = 8.0;
    final crack = Paint()
      ..color = const Color(0xFF5A3E26)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    for (final dir in [-1.0, 1.0]) {
      final path = Path()..moveTo(cx + dir * 30, y0);
      var x = cx + dir * 30, y = y0;
      final pts = <Offset>[Offset(x, y)];
      final half = s.width / 2 - 30;
      final len = started == 0 ? 0.0 : (half * (0.12 + 0.88 * f) + round * 18).clamp(0.0, half);
      var d = 0.0;
      var i = 0;
      while (d < len) {
        final dx = dir * (14 + (i % 3) * 6.0);
        final dy = (i % 2 == 0 ? 7.0 : -3.0) + 2;
        x += dx;
        y = (y + dy).clamp(y0, s.height - 30);
        d += dx.abs();
        pts.add(Offset(x, y));
        i++;
      }
      // أرض خضراء حول المجرى
      final green = Paint()..color = const Color(0xFF5DA34F).withValues(alpha: .85);
      for (var k = 0; k < pts.length; k++) {
        final gr = (6 + (k % 3) * 3) * (0.3 + f);
        c.drawOval(Rect.fromCenter(center: pts[k] + const Offset(0, -2), width: gr * 3, height: gr * 1.4), green);
        if (f > 0.35 && k % 2 == 0) {
          final tuft = Paint()
            ..color = const Color(0xFF3F8F4A)
            ..strokeWidth = 2
            ..strokeCap = StrokeCap.round;
          c.drawLine(pts[k] + const Offset(0, -2), pts[k] + Offset(-2, -10 - 6 * f), tuft);
          c.drawLine(pts[k] + const Offset(0, -2), pts[k] + Offset(3, -9 - 6 * f), tuft);
        }
      }
      if (pts.length > 1) {
        path.reset();
        path.moveTo(pts.first.dx, pts.first.dy);
        for (final p in pts.skip(1)) {
          path.lineTo(p.dx, p.dy);
        }
        c.drawPath(path, crack..strokeWidth = 7);
        c.drawPath(path, Paint()
          ..color = const Color(0xFF3FA9F5)
          ..strokeWidth = 4
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round);
        c.drawPath(path, Paint()
          ..color = Colors.white54
          ..strokeWidth = 1.2
          ..style = PaintingStyle.stroke);
      }
    }
    // شقوق صغيرة قبل خروج الماء
    final base = Paint()
      ..color = const Color(0xFF5A3E26)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    for (final dir in [-1.0, 1.0]) {
      c.drawLine(Offset(cx + dir * 8, y0 - 2), Offset(cx + dir * 22, y0 + 4), base);
      c.drawLine(Offset(cx + dir * 22, y0 + 4), Offset(cx + dir * 30, y0), base);
    }
  }

  @override
  bool shouldRepaint(StreamsPainter o) => o.f != f || o.started != started || o.round != round;
}


const kVersion = '1.7.1';
const kRepo = 'wsalahe/sibha1';
const nativeCh = MethodChannel('sibha/native');

List<int> verParts(String v) {
  final p = v.replaceAll(RegExp(r'[^0-9.]'), '').split('.');
  return [for (var i = 0; i < 3; i++) i < p.length ? (int.tryParse(p[i]) ?? 0) : 0];
}

bool verNewer(String a, String b) {
  final x = verParts(a), y = verParts(b);
  for (var i = 0; i < 3; i++) {
    if (x[i] != y[i]) return x[i] > y[i];
  }
  return false;
}

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});
  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  String status = 'اضغط للتحقق من آخر تحديث';
  bool busy = false, hasUpdate = false, dlBusy = false;
  double? progress;
  String? apkUrl, newVer, msg;

  Future<void> check() async {
    setState(() { busy = true; status = 'جاري التحقق...'; msg = null; });
    try {
      final c = HttpClient()..connectionTimeout = const Duration(seconds: 15);
      final rq = await c.getUrl(Uri.parse('https://api.github.com/repos/$kRepo/releases/latest'));
      rq.headers.set('Accept', 'application/vnd.github+json');
      rq.headers.set('User-Agent', 'sibha-app');
      final rs = await rq.close().timeout(const Duration(seconds: 25));
      final body = await rs.transform(utf8.decoder).join();
      c.close();
      if (rs.statusCode != 200) throw 'HTTP ${rs.statusCode}';
      final j = jsonDecode(body) as Map<String, dynamic>;
      final tag = '${j['tag_name']}';
      final assets = (j['assets'] as List?) ?? [];
      String? url;
      for (final a in assets) {
        if ('${a['name']}'.endsWith('.apk')) url = '${a['browser_download_url']}';
      }
      newVer = tag.replaceAll('v', '');
      apkUrl = url;
      hasUpdate = url != null && verNewer(tag, kVersion);
      status = hasUpdate ? 'يوجد تحديث جديد.' : 'أنت على آخر إصدار.';
      status += '\nالمثبّت: $kVersion · المتاح: $newVer';
    } catch (e) {
      hasUpdate = false;
      status = 'تعذّر التحقق. تأكد من الإنترنت.';
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> install() async {
    if (apkUrl == null) return;
    setState(() { dlBusy = true; progress = 0; msg = null; });
    String? err;
    var stage = 'تجهيز';
    try {
      final dir = await nativeCh.invokeMethod<String>('cacheDir') ?? Directory.systemTemp.path;
      final f = File('$dir/Sibha-update.apk');
      stage = 'تحميل';
      if (f.existsSync()) f.deleteSync();
      final c = HttpClient()..connectionTimeout = const Duration(seconds: 20);
      var rq = await c.getUrl(Uri.parse(apkUrl!));
      var rs = await rq.close().timeout(const Duration(seconds: 60));
      var hops = 0;
      while (rs.isRedirect && hops < 5) {
        final loc = rs.headers.value('location')!;
        await rs.drain();
        rq = await c.getUrl(Uri.parse(loc));
        rs = await rq.close().timeout(const Duration(seconds: 60));
        hops++;
      }
      if (rs.statusCode != 200) throw 'HTTP ${rs.statusCode}';
      final total = rs.contentLength;
      var got = 0;
      final sink = f.openWrite();
      await for (final ch in rs.timeout(const Duration(seconds: 60))) {
        sink.add(ch);
        got += ch.length;
        if (total > 0 && mounted) setState(() => progress = got / total);
      }
      await sink.close();
      c.close();
      if (got < 1024 * 1024) throw 'incomplete';
      stage = 'فتح المثبّت';
      final r = await nativeCh.invokeMethod<String>('installApk', {'path': f.path});
      if (r == 'perm') err = 'فعّل «السماح بالتثبيت من هذا التطبيق» ثم ارجع واضغط تحميل مرة أخرى';
    } catch (e) {
      err = 'فشل في مرحلة «$stage»: ${e.toString().split('\n').first}\nيمكنك الضغط على «فتح صفحة الإصدار» وتحميله يدوياً.';
    }
    if (mounted) setState(() { dlBusy = false; msg = err ?? 'اكتمل التحميل. سيظهر مثبّت أندرويد: اضغط «تحديث» لتأكيد التثبيت.'; });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('الإعدادات')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(children: [
            const Icon(Icons.system_update, color: gold, size: 40),
            const SizedBox(height: 8),
            const Text('سبحة $kVersion', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text(status, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(style: FilledButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black), onPressed: busy ? null : check, child: const Text('التحقق من التحديثات')),
            if (hasUpdate) ...[
              const SizedBox(height: 8),
              if (dlBusy || progress != null) Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: LinearProgressIndicator(value: progress, color: gold, minHeight: 8)),
              FilledButton.icon(onPressed: dlBusy ? null : install, icon: const Icon(Icons.download), label: Text(dlBusy ? 'جاري التحميل...' : 'تحميل وتثبيت التحديث')),
              TextButton(onPressed: () => nativeCh.invokeMethod('openUrl', {'url': 'https://github.com/$kRepo/releases/latest'}), child: const Text('فتح صفحة الإصدار')),
              const Padding(padding: EdgeInsets.only(top: 6), child: Text('بعد التحميل سيفتح مثبّت أندرويد ويطلب تأكيدك. إن طلب السماح بالتثبيت من هذا التطبيق، فعّل الخيار ثم ارجع.', textAlign: TextAlign.center, style: TextStyle(fontSize: 12))),
            ],
            if (msg != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(msg!, textAlign: TextAlign.center)),
          ]))),
          Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(children: [
            const Icon(Icons.translate, color: gold, size: 36),
            const SizedBox(height: 6),
            const Text('لغة التطبيق / Language', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Directionality(textDirection: TextDirection.ltr, child: Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
              for (final e in kLangs.entries)
                ChoiceChip(label: Text(e.value, textDirection: (e.key == 'ar' || e.key == 'ur') ? TextDirection.rtl : TextDirection.ltr), selected: lang == e.key, onSelected: (_) async { await setLang(e.key); if (mounted) setState(() {}); }),
            ])),
          ]))),
          Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(children: [
            const Icon(Icons.location_on, color: gold, size: 36),
            const SizedBox(height: 6),
            Text('المكان: ${currentPlace.name}${currentPlace.cc.isEmpty ? '' : ' (${currentPlace.cc})'}', style: const TextStyle(fontWeight: FontWeight.bold)),
            Text('الشروق ${fmtHour(sunHour(currentPlace.localNow, currentPlace.lat, currentPlace.lon, currentPlace.offsetHours, true))} · الغروب ${fmtHour(sunHour(currentPlace.localNow, currentPlace.lat, currentPlace.lon, currentPlace.offsetHours, false))} · القمر: ${moonPhaseName(moonAge(DateTime.now().toUtc()))}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 13)),
            const SizedBox(height: 4),
            const Text('الشمس والقمر في الشاشة الرئيسية تُحسب محلياً من هذا المكان. لو ما اخترتش مدينة يُستخدم القاهرة.', textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: Colors.white60)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, children: [
              FilledButton.icon(style: FilledButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black), onPressed: () async { await Navigator.push(context, MaterialPageRoute(builder: (_) => const CityPage())); if (mounted) setState(() {}); }, icon: const Icon(Icons.public), label: const Text('اختيار المدينة / موقعي')),
              FilledButton.icon(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const QiblaPage())), icon: const Icon(Icons.explore), label: const Text('اتجاه القبلة')),
            ]),
          ]))),
          const Padding(padding: EdgeInsets.only(top: 20), child: Text('تصميم: وليد صلاح\nDesigned by Waleed Salah', textAlign: TextAlign.center, style: TextStyle(color: gold, fontWeight: FontWeight.bold, height: 1.6))),
        ]),
      );
}
