import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart' hide Text;
import 'i18n.dart';
import 'package:flutter/services.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;
import 'astro.dart';

const _gold = Color(0xFFD4AF37);
const _ch = MethodChannel('sibha/native');

class Place {
  final String name, cc, tzName;
  final double lat, lon;
  final bool gps;
  const Place(this.name, this.cc, this.lat, this.lon, this.tzName, {this.gps = false});

  /// فرق التوقيت عن UTC بالساعات الآن.
  double get offsetHours {
    if (gps || tzName.isEmpty) return DateTime.now().timeZoneOffset.inMinutes / 60;
    try {
      return tz.TZDateTime.now(tz.getLocation(tzName)).timeZoneOffset.inMinutes / 60;
    } catch (_) {
      return DateTime.now().timeZoneOffset.inMinutes / 60;
    }
  }

  DateTime get localNow => DateTime.now().toUtc().add(Duration(minutes: (offsetHours * 60).round()));
}

/// الاحتياطي لو ما اختارش حاجة: القاهرة.
const cairo = Place('Cairo', 'EG', 30.044, 31.236, 'Africa/Cairo');
Place currentPlace = cairo;
SharedPreferences? _p;

Future<void> loadPlace() async {
  _p = await SharedPreferences.getInstance();
  final p = _p!;
  if (p.containsKey('pl_lat')) {
    currentPlace = Place(p.getString('pl_name') ?? '', p.getString('pl_cc') ?? '', p.getDouble('pl_lat')!, p.getDouble('pl_lon')!, p.getString('pl_tz') ?? '', gps: p.getBool('pl_gps') ?? false);
  }
}

Future<void> savePlace(Place pl) async {
  currentPlace = pl;
  final p = _p ??= await SharedPreferences.getInstance();
  await p.setString('pl_name', pl.name);
  await p.setString('pl_cc', pl.cc);
  await p.setDouble('pl_lat', pl.lat);
  await p.setDouble('pl_lon', pl.lon);
  await p.setString('pl_tz', pl.tzName);
  await p.setBool('pl_gps', pl.gps);
}

List<List<String>>? _cities;
Future<List<List<String>>> loadCities() async {
  if (_cities != null) return _cities!;
  final txt = await rootBundle.loadString('assets/cities.csv');
  _cities = txt.split('\n').map((l) => l.split('|')).where((f) => f.length >= 6).toList();
  return _cities!;
}

/// السماء: الشمس تشرق وتغرب بالوقت الفعلي للمكان، والقمر بطوره الحقيقي. يتحدّث كل ٣٠ ثانية.
class SkyOverlay extends StatefulWidget {
  const SkyOverlay({super.key});
  @override
  State<SkyOverlay> createState() => _SkyOverlayState();
}

class _SkyOverlayState extends State<SkyOverlay> {
  Timer? t;
  @override
  void initState() {
    super.initState();
    t = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = currentPlace;
    final sky = skyAt(p.localNow, p.lat, p.lon, p.offsetHours);
    return IgnorePointer(child: CustomPaint(size: Size.infinite, painter: SkyPainter(sky, p.lat)));
  }
}

class SkyPainter extends CustomPainter {
  final SkyState s;
  final double lat;
  SkyPainter(this.s, this.lat);
  @override
  void paint(Canvas c, Size z) {
    final w = z.width, h = z.height;
    // تعتيم الليل فوق الخلفية
    if (s.night > 0) {
      c.drawRect(Rect.fromLTWH(0, 0, w, h), Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color.fromRGBO(5, 12, 40, 0.78 * s.night), Color.fromRGBO(10, 20, 45, 0.55 * s.night)]).createShader(Rect.fromLTWH(0, 0, w, h)));
      // نجوم
      final rnd = math.Random(5);
      final sp = Paint()..color = Colors.white.withValues(alpha: 0.85 * s.night);
      for (var i = 0; i < 40; i++) {
        c.drawCircle(Offset(rnd.nextDouble() * w, rnd.nextDouble() * h * 0.45), rnd.nextDouble() * 1.2 + 0.4, sp);
      }
    }
    final horizon = h * 0.50, peak = h * 0.10;
    Offset pos(double f) {
      final x = w * (0.10 + 0.80 * f);
      final y = horizon - (horizon - peak) * math.sin(math.pi * f);
      return Offset(x, y);
    }

    if (s.sunFrac >= 0) {
      final o = pos(s.sunFrac);
      final low = (1 - math.sin(math.pi * s.sunFrac)).clamp(0.0, 1.0);
      final col = Color.lerp(const Color(0xFFFFE07A), const Color(0xFFFF8A3D), low)!;
      c.drawCircle(o, 46, Paint()..color = col.withValues(alpha: .25)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 22));
      c.drawCircle(o, 22, Paint()..color = col);
    }
    if (s.moonFrac >= 0 && s.night > 0.3) {
      final o = pos(s.moonFrac);
      drawMoon(c, o, 22, s.age, s.night);
    }
  }

  static void drawMoon(Canvas c, Offset o, double r, double age, double alpha) {
    final p = age / synodic;
    c.save();
    c.translate(o.dx, o.dy);
    c.drawCircle(Offset.zero, r * 1.9, Paint()..color = Colors.white.withValues(alpha: .10 * alpha)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14));
    c.drawCircle(Offset.zero, r, Paint()..color = const Color(0xFF2B3550).withValues(alpha: .9));
    final waxing = p < 0.5;
    final q = waxing ? p : 1 - p;
    final cosv = math.cos(2 * math.pi * q);
    if (!waxing) c.scale(-1, 1);
    final rx = r * cosv.abs();
    final path = Path()..moveTo(0, -r);
    path.arcTo(Rect.fromCircle(center: Offset.zero, radius: r), -math.pi / 2, math.pi, false);
    path.arcTo(Rect.fromLTRB(-rx, -r, rx, r), math.pi / 2, cosv > 0 ? -math.pi : math.pi, false);
    path.close();
    c.drawPath(path, Paint()..color = const Color(0xFFF5F1DC));
    c.restore();
  }

  @override
  bool shouldRepaint(SkyPainter o) => true;
}

class CityPage extends StatefulWidget {
  const CityPage({super.key});
  @override
  State<CityPage> createState() => _CityPageState();
}

class _CityPageState extends State<CityPage> {
  List<List<String>> all = [], shown = [];
  String q = '', msg = '';
  bool busy = false;
  @override
  void initState() {
    super.initState();
    loadCities().then((v) {
      if (mounted) setState(() { all = v; shown = v.take(60).toList(); });
    });
  }

  void filter(String s) {
    q = s.trim().toLowerCase();
    setState(() {
      shown = q.isEmpty ? all.take(60).toList() : all.where((f) => f[0].toLowerCase().contains(q) || f[1].toLowerCase().contains(q)).take(80).toList();
    });
  }

  Future<void> useGps() async {
    setState(() { busy = true; msg = 'جاري تحديد موقعك...'; });
    try {
      if (!await Geolocator.isLocationServiceEnabled()) throw 'خدمة الموقع مغلقة في الهاتف';
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) throw 'لم يُسمح بالوصول للموقع';
      final pos = await Geolocator.getCurrentPosition(locationSettings: const LocationSettings(accuracy: LocationAccuracy.low, timeLimit: Duration(seconds: 25)));
      await savePlace(Place('موقعي الحالي', '', pos.latitude, pos.longitude, '', gps: true));
      if (mounted) Navigator.pop(context, true);
      return;
    } catch (e) {
      msg = 'تعذّر تحديد الموقع: ${e.toString().split('\n').first}';
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('اختيار المدينة')),
        body: Column(children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(children: [
              TextField(onChanged: filter, decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: tr('ابحث باسم المدينة (بالإنجليزية)'), border: OutlineInputBorder())),
              const SizedBox(height: 8),
              FilledButton.icon(style: FilledButton.styleFrom(backgroundColor: _gold, foregroundColor: Colors.black), onPressed: busy ? null : useGps, icon: const Icon(Icons.my_location), label: const Text('استخدم موقعي الحالي')),
              if (msg.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(msg, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12))),
            ]),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: shown.length,
              itemBuilder: (_, i) {
                final f = shown[i];
                return ListTile(
                  title: Text(f[0]),
                  subtitle: Text('${f[2]} · ${f[5]}', textDirection: TextDirection.ltr, textAlign: TextAlign.start),
                  onTap: () async {
                    await savePlace(Place(f[0], f[2], double.parse(f[3]), double.parse(f[4]), f[5]));
                    if (mounted) Navigator.pop(context, true);
                  },
                );
              },
            ),
          ),
          const Padding(padding: EdgeInsets.all(6), child: Text('بيانات المدن: GeoNames (CC BY 4.0)', style: TextStyle(fontSize: 11, color: Colors.white54))),
        ]),
      );
}

class QiblaPage extends StatefulWidget {
  const QiblaPage({super.key});
  @override
  State<QiblaPage> createState() => _QiblaPageState();
}

class _QiblaPageState extends State<QiblaPage> {
  double decl = 0;
  StreamSubscription? sub;
  double? heading;
  double? acc;
  bool noSensor = false;
  @override
  void initState() {
    super.initState();
    final p = currentPlace;
    _ch.invokeMethod<double>('declination', {'lat': p.lat, 'lon': p.lon}).then((d) {
      if (mounted) setState(() => decl = d ?? 0);
    }).catchError((_) {});
    final st = FlutterCompass.events;
    if (st == null) {
      noSensor = true;
    } else {
      sub = st.listen((e) {
        if (!mounted) return;
        setState(() { heading = e.heading; acc = e.accuracy; });
      });
    }
  }

  @override
  void dispose() {
    sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = currentPlace;
    final bearing = qiblaBearing(p.lat, p.lon);
    final trueHead = heading == null ? null : (heading! + decl + 360) % 360;
    final rel = trueHead == null ? null : ((bearing - trueHead + 540) % 360) - 180; // موجب = يمين
    final aligned = rel != null && rel.abs() < 5;
    return Scaffold(
      appBar: AppBar(title: const Text('اتجاه القبلة')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(children: [
          Text('${p.name}  ·  القبلة ${bearing.toStringAsFixed(1)}° من الشمال الحقيقي', textAlign: TextAlign.center, style: const TextStyle(fontSize: 16)),
          const SizedBox(height: 20),
          SizedBox(
            width: 280, height: 280,
            child: CustomPaint(painter: _CompassPainter(trueHead ?? 0, bearing, aligned, trueHead != null)),
          ),
          const SizedBox(height: 16),
          if (noSensor) const Text('لا يوجد حساس بوصلة في هذا الهاتف. الاتجاه المحسوب فقط: ضع السهم الأخضر للأعلى باستخدام بوصلة أخرى.', textAlign: TextAlign.center)
          else if (rel == null) const Text('بانتظار قراءة البوصلة...')
          else Text(aligned ? 'أنت في اتجاه القبلة ✓' : (rel > 0 ? 'لف يميناً ${rel.abs().round()}°' : 'لف يساراً ${rel.abs().round()}°'), style: TextStyle(fontSize: 22, color: aligned ? const Color(0xFF7BC47F) : _gold, fontWeight: FontWeight.bold)),
          const SizedBox(height: 14),
          Text('انحراف الشمال المغناطيسي المحسوب: ${decl.toStringAsFixed(1)}°${acc != null ? '  ·  دقة الحساس: ${acc!.round()}' : ''}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 12)),
          const SizedBox(height: 10),
          const Text('تنبيه: دقة البوصلة تتأثر بالمعادن والمغناطيس والأغطية المغناطيسية. حرّك الهاتف على شكل ٨ للمعايرة، وابعده عن الأجهزة، وتأكد بعلامة أخرى (محراب أو اتجاه مسجد) عند الإمكان. الحساب نفسه (من المدينة المختارة) أوفلاين ودقيق، لكن القراءة قد تنحرف بضع درجات.', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: Colors.white70)),
        ]),
      ),
    );
  }
}

class _CompassPainter extends CustomPainter {
  final double head, bearing;
  final bool aligned, live;
  _CompassPainter(this.head, this.bearing, this.aligned, this.live);
  @override
  void paint(Canvas c, Size s) {
    final o = Offset(s.width / 2, s.height / 2), r = s.width / 2 - 6;
    c.drawCircle(o, r, Paint()..color = const Color(0xFF14262B));
    c.drawCircle(o, r, Paint()..style = PaintingStyle.stroke..strokeWidth = 4..color = aligned ? const Color(0xFF7BC47F) : _gold);
    // قرص البوصلة يدور عكس اتجاه الهاتف: الشمال "ش" ثابت على الأرض
    c.save();
    c.translate(o.dx, o.dy);
    c.rotate(-head * math.pi / 180);
    for (var i = 0; i < 36; i++) {
      final a = i * 10 * math.pi / 180, len = i % 9 == 0 ? 16.0 : 8.0;
      c.drawLine(Offset(math.sin(a) * (r - 4), -math.cos(a) * (r - 4)), Offset(math.sin(a) * (r - 4 - len), -math.cos(a) * (r - 4 - len)), Paint()..color = Colors.white54..strokeWidth = 2);
    }
    final tp = TextPainter(text: const TextSpan(text: 'N', style: TextStyle(color: Colors.redAccent, fontSize: 20, fontWeight: FontWeight.bold)), textDirection: TextDirection.ltr)..layout();
    tp.paint(c, Offset(-tp.width / 2, -r + 22));
    // سهم القبلة على القرص
    c.rotate(bearing * math.pi / 180);
    final arrow = Path()..moveTo(0, -r + 40)..lineTo(14, -r + 80)..lineTo(-14, -r + 80)..close();
    c.drawPath(arrow, Paint()..color = const Color(0xFF3DD68C));
    c.drawLine(const Offset(0, 0), Offset(0, -r + 80), Paint()..color = const Color(0xFF3DD68C)..strokeWidth = 4);
    c.restore();
    // مؤشر ثابت للأمام
    c.drawLine(Offset(o.dx, o.dy - r), Offset(o.dx, o.dy - r + 14), Paint()..color = Colors.white..strokeWidth = 4);
    c.drawCircle(o, 6, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_CompassPainter o) => true;
}
