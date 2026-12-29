import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'home_screen.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    // العناصر القديمة من النسخة الأولى تحتوي o و d و dep أيضاً.
    final saved = s.saved.where((m) => m['o'] != null && m['d'] != null && m['dep'] != null).toList();
    return Scaffold(
      appBar: AppBar(title: Text(s.t('nav_saved')), actions: const [HeaderActions()]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        if (saved.isEmpty)
          Padding(
            padding: const EdgeInsets.all(32),
            child: Column(children: [
              const FaIcon(FontAwesomeIcons.heart, size: 44, color: kGold),
              const SizedBox(height: 14),
              Text(s.t('saved_empty'), textAlign: TextAlign.center, style: const TextStyle(color: kMuted, height: 1.8)),
            ]),
          ),
        for (final r in saved)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: SearchRow(
              search: r,
              trailing: IconButton(onPressed: () => s.toggleSaved(r), icon: const FaIcon(FontAwesomeIcons.solidHeart, size: 17, color: Color(0xFFF43F5E))),
            ),
          ),
        if (s.recents.isNotEmpty) ...[
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: Text(s.t('recent_searches'), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16))),
            TextButton(onPressed: s.clearRecents, child: Text(s.t('remove'))),
          ]),
          for (final r in s.recents) Padding(padding: const EdgeInsets.only(bottom: 8), child: SearchRow(search: r)),
        ],
      ]),
    );
  }
}
