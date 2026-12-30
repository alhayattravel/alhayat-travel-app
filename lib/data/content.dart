import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

/// محتوى الموقع (الوجهات، المقالات، الصفحات) من ملفات assets/data المولّدة من الموقع نفسه.
class Content {
  static List<Map<String, dynamic>>? _dest;
  static List<Map<String, dynamic>>? _articles;
  static List<List<String>>? _why;
  static Map<String, dynamic>? _pages;

  static Future<List<Map<String, dynamic>>> destinations() async {
    _dest ??= (jsonDecode(await rootBundle.loadString('assets/data/destinations.json')) as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    return _dest!;
  }

  static Future<List<Map<String, dynamic>>> articles() async {
    _articles ??= (jsonDecode(await rootBundle.loadString('assets/data/articles.json')) as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    return _articles!;
  }

  static Future<List<List<String>>> whyUs() async {
    _why ??= (jsonDecode(await rootBundle.loadString('assets/data/whyus.json')) as List)
        .map((e) => (e as List).map((x) => '$x').toList())
        .toList();
    return _why!;
  }

  /// صفحة ثابتة: about / how-it-works / contact / terms / privacy / cookies / refunds
  static Future<Map<String, dynamic>?> page(String lang, String slug) async {
    _pages ??= Map<String, dynamic>.from(jsonDecode(await rootBundle.loadString('assets/data/pages.json')) as Map);
    final l = _pages![lang] ?? _pages!['en'];
    final p = (l as Map)[slug];
    return p == null ? null : Map<String, dynamic>.from(p as Map);
  }
}

/// اختيار النص حسب اللغة (التركية تعود للإنجليزية حين لا توجد ترجمة في بيانات الموقع).
String pick(String lang, String ar, String en) => lang == 'ar' ? ar : en;
