import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;
import 'package:shared_preferences/shared_preferences.dart';
import 'tr_data.dart';

/// اللغات العشر الأكثر تحدثاً (إجمالي المتحدثين) + العربية: en zh hi es fr ar bn pt ru ur
const kLangs = <String, String>{
  'ar': 'العربية',
  'en': 'English',
  'zh': '中文',
  'hi': 'हिन्दी',
  'es': 'Español',
  'fr': 'Français',
  'bn': 'বাংলা',
  'pt': 'Português',
  'ru': 'Русский',
  'ur': 'اردو',
};
const _order = ['en', 'zh', 'hi', 'es', 'fr', 'bn', 'pt', 'ru', 'ur'];

final ValueNotifier<String> langN = ValueNotifier<String>('ar');
String get lang => langN.value;
bool get isRtl => lang == 'ar' || lang == 'ur';

Future<void> loadLang() async {
  final p = await SharedPreferences.getInstance();
  final c = p.getString('lang') ?? 'ar';
  langN.value = kLangs.containsKey(c) ? c : 'ar';
}

Future<void> setLang(String c) async {
  langN.value = c;
  final p = await SharedPreferences.getInstance();
  await p.setString('lang', c);
}

final _keys = (kTr.keys.where((k) => k.length >= 5).toList()..sort((a, b) => b.length.compareTo(a.length)));

String _digits(String s) {
  final b = StringBuffer();
  for (final r in s.runes) {
    if (r >= 0x660 && r <= 0x669) {
      b.writeCharCode(0x30 + r - 0x660);
    } else if (r == 0x66C) {
      b.write(',');
    } else if (r == 0x66A) {
      b.write('%');
    } else {
      b.writeCharCode(r);
    }
  }
  return b.toString();
}

/// يترجم نصاً عربياً (أو نصاً فيه أجزاء عربية معروفة) إلى اللغة الحالية.
String tr(String s) {
  if (lang == 'ar') return s;
  final i = _order.indexOf(lang);
  if (i < 0) return s;
  final exact = kTr[s];
  if (exact != null) return _digits(exact[i]);
  var out = s;
  if (out.contains('·')) {
    out = out.split('·').map((p) {
      final t = p.trim();
      final e = kTr[t];
      return e != null ? p.replaceFirst(t, e[i]) : p;
    }).join('·');
  }
  for (final k in _keys) {
    if (out.contains(k)) out = out.replaceAll(k, kTr[k]![i]);
  }
  return _digits(out);
}

/// بديل لـ Text: يترجم تلقائياً حسب لغة التطبيق.
class Text extends StatelessWidget {
  final String data;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final TextDirection? textDirection;
  final bool? softWrap;
  const Text(this.data, {super.key, this.style, this.textAlign, this.maxLines, this.overflow, this.textDirection, this.softWrap});
  @override
  Widget build(BuildContext context) => m.Text(tr(data), style: style, textAlign: textAlign, maxLines: maxLines, overflow: overflow, textDirection: textDirection, softWrap: softWrap);
}
