import 'dart:math' as math;

const kaabaLat = 21.4225, kaabaLon = 39.8262;
double _rad(double d) => d * math.pi / 180;
double _deg(double r) => r * 180 / math.pi;
double _mod(double a, double m) => ((a % m) + m) % m;

/// اتجاه القبلة (درجات من الشمال الحقيقي) من نقطة معينة.
double qiblaBearing(double lat, double lon) {
  final p1 = _rad(lat), p2 = _rad(kaabaLat), dl = _rad(kaabaLon - lon);
  final y = math.sin(dl) * math.cos(p2);
  final x = math.cos(p1) * math.sin(p2) - math.sin(p1) * math.cos(p2) * math.cos(dl);
  return _mod(_deg(math.atan2(y, x)), 360);
}

/// وقت الشروق/الغروب بالساعات المحلية (٠..٢٤) لتاريخ معين. null في المناطق القطبية.
double? sunHour(DateTime day, double lat, double lon, double utcOffsetHours, bool rise) {
  final n = DateTime.utc(day.year, day.month, day.day).difference(DateTime.utc(day.year, 1, 1)).inDays + 1;
  final lngHour = lon / 15;
  final t = n + ((rise ? 6 : 18) - lngHour) / 24;
  final m = 0.9856 * t - 3.289;
  var l = m + 1.916 * math.sin(_rad(m)) + 0.020 * math.sin(_rad(2 * m)) + 282.634;
  l = _mod(l, 360);
  var ra = _deg(math.atan(0.91764 * math.tan(_rad(l))));
  ra = _mod(ra, 360);
  ra += (((l / 90).floor()) * 90) - (((ra / 90).floor()) * 90);
  ra /= 15;
  final sinDec = 0.39782 * math.sin(_rad(l));
  final cosDec = math.cos(math.asin(sinDec));
  final cosH = (math.cos(_rad(90.833)) - sinDec * math.sin(_rad(lat))) / (cosDec * math.cos(_rad(lat)));
  if (cosH > 1 || cosH < -1) return null;
  var h = rise ? 360 - _deg(math.acos(cosH)) : _deg(math.acos(cosH));
  h /= 15;
  final tt = h + ra - 0.06571 * t - 6.622;
  final ut = _mod(tt - lngHour, 24);
  return _mod(ut + utcOffsetHours, 24);
}

const synodic = 29.530588853;

/// عمر القمر بالأيام (٠..٢٩.٥) تقريباً.
double moonAge(DateTime utc) {
  final jd = utc.millisecondsSinceEpoch / 86400000.0 + 2440587.5;
  return _mod(jd - 2451550.1, synodic);
}

double moonIllum(double age) => (1 - math.cos(2 * math.pi * age / synodic)) / 2;

String moonPhaseName(double age) {
  final p = age / synodic;
  if (p < 0.03 || p > 0.97) return 'محاق';
  if (p < 0.22) return 'هلال متزايد';
  if (p < 0.28) return 'تربيع أول';
  if (p < 0.47) return 'أحدب متزايد';
  if (p < 0.53) return 'بدر';
  if (p < 0.72) return 'أحدب متناقص';
  if (p < 0.78) return 'تربيع أخير';
  return 'هلال متناقص';
}

class SkyState {
  final bool day;
  final double? sunRise, sunSet;
  final double sunFrac; // موضع الشمس على القوس ٠..١ أو -1 لو مش ظاهرة
  final double moonFrac; // موضع القمر ٠..١ أو -1 لو تحت الأفق
  final double age;
  final double night; // ٠ نهار تام .. ١ ليل تام (مع تدرج الفجر والغروب)
  SkyState(this.day, this.sunRise, this.sunSet, this.sunFrac, this.moonFrac, this.age, this.night);
}

SkyState skyAt(DateTime localNow, double lat, double lon, double utcOffsetHours) {
  final r = sunHour(localNow, lat, lon, utcOffsetHours, true);
  final s = sunHour(localNow, lat, lon, utcOffsetHours, false);
  final h = localNow.hour + localNow.minute / 60 + localNow.second / 3600;
  final utc = localNow.toUtc();
  final age = moonAge(utc);
  var day = true, sunFrac = -1.0, night = 0.0;
  if (r == null || s == null) {
    // شمس منتصف الليل أو ليل قطبي: نقدّر من الميل الشمسي
    day = lat * (localNow.month >= 4 && localNow.month <= 9 ? 1 : -1) > 0;
    night = day ? 0 : 1;
  } else {
    final len = _mod(s - r, 24);
    final since = _mod(h - r, 24);
    day = since <= len;
    if (day) sunFrac = len == 0 ? 0 : since / len;
    final d1 = math.min(_mod(h - r, 24), _mod(r - h, 24));
    final d2 = math.min(_mod(h - s, 24), _mod(s - h, 24));
    final near = math.min(d1, d2);
    const tw = 0.75; // ٤٥ دقيقة تدرج
    final base = day ? 0.0 : 1.0;
    night = base;
    if (!day && near < tw) night = 0.5 + 0.5 * (near / tw);
    if (day && near < tw) night = 0.5 * (1 - near / tw);
  }
  // القمر: تقدير بدون إحداثيات دقيقة. عبوره عند ١٢ + (العمر/دورة)×٢٤.84 ساعة بالتوقيت الشمسي، ويظهر ±٦ ساعات.
  final solarH = _mod(h + (lon / 15 - utcOffsetHours), 24);
  final transit = _mod(12 + age / synodic * 24.84, 24);
  var dt = solarH - transit;
  if (dt > 12) dt -= 24;
  if (dt < -12) dt += 24;
  final moonFrac = dt.abs() <= 6 ? (dt + 6) / 12 : -1.0;
  return SkyState(day, r, s, sunFrac, moonFrac, age, night);
}

String fmtHour(double? h) {
  if (h == null) return '--';
  var m = (h * 60).round() % 1440;
  final hh = m ~/ 60, mm = m % 60;
  return '${hh.toString().padLeft(2, '0')}:${mm.toString().padLeft(2, '0')}';
}
