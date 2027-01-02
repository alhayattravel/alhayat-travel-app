import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';

import '../car_models.dart';
import '../links.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/car_widgets.dart';
import 'web_screen.dart';

class CarFilters {
  String sort = 'rec';
  bool terminal = false, unlimited = false, fc = false, pl = false, ff = false, ac = false, fwd = false;
  Set<String> seats = {}, trans = {}, types = {}, pick = {}, sup = {};
  double? pmin, pmax;

  CarFilters copy() => CarFilters()
    ..sort = sort
    ..terminal = terminal
    ..unlimited = unlimited
    ..fc = fc
    ..pl = pl
    ..ff = ff
    ..ac = ac
    ..fwd = fwd
    ..seats = {...seats}
    ..trans = {...trans}
    ..types = {...types}
    ..pick = {...pick}
    ..sup = {...sup}
    ..pmin = pmin
    ..pmax = pmax;

  int get active =>
      [terminal, unlimited, fc, pl, ff, ac, fwd].where((e) => e).length + seats.length + trans.length + types.length + pick.length + sup.length + (pmin != null || pmax != null ? 1 : 0);

  bool pass(CarOffer o) {
    if (terminal && o.pick != 'term') return false;
    if (unlimited && !o.unlimited) return false;
    if (fc && !o.freeCancel) return false;
    if (pl && !((o.payLater ?? 0) > 0)) return false;
    if (ff && !RegExp('full.?to.?full|like.?for.?like', caseSensitive: false).hasMatch(o.fuel)) return false;
    if (seats.isNotEmpty) {
      final n = (o.seats ?? 0).toInt();
      if (!seats.any((k) => k == '1-3' ? n >= 1 && n <= 3 : (k == '4-5' ? n >= 4 && n <= 5 : n >= 6))) return false;
    }
    if (pmin != null && o.total < pmin!) return false;
    if (pmax != null && o.total > pmax!) return false;
    if (trans.isNotEmpty && !trans.contains(o.isAuto ? 'a' : 'm')) return false;
    if (types.isNotEmpty && !types.contains(o.kind)) return false;
    if (pick.isNotEmpty && !pick.contains(o.pick)) return false;
    if (ac && o.ac == false) return false;
    if (fwd && !(o.kind == 'suv' || RegExp('4x4|awd|4wd', caseSensitive: false).hasMatch('${o.name} ${o.category}'))) return false;
    if (sup.isNotEmpty && !sup.contains(o.supplier)) return false;
    return true;
  }

  /// مجموعات (سيارة واحدة بعدة عروض) مرتبة حسب [sort].
  List<List<CarOffer>> groups(List<CarOffer> all) {
    final by = <String, List<CarOffer>>{};
    var n = 0;
    for (final o in all.where(pass)) {
      (by[o.key] ??= []).add(o);
      n++;
    }
    double key(CarOffer o) => sort == 'low' ? o.total : (sort == 'top' ? -(o.rating ?? 0) * 1000 + o.total / 1e4 : o.score);
    final g = by.values.toList();
    for (final a in g) {
      a.sort((x, y) => key(x).compareTo(key(y)));
    }
    g.sort((a, b) => key(a.first).compareTo(key(b.first)));
    _n = n;
    return g;
  }

  int _n = 0;
  int get lastCount => _n;
}

class CarResultsScreen extends StatefulWidget {
  const CarResultsScreen({super.key, required this.search});
  final CarSearch search;
  @override
  State<CarResultsScreen> createState() => _CarResultsScreenState();
}

class _CarResultsScreenState extends State<CarResultsScreen> {
  List<CarOffer> offers = [];
  String state = 'load';
  CarFilters f = CarFilters();
  int vis = 20;
  Set<String> favs = {};
  final Set<String> open = {};
  String _cur = '';

  @override
  void initState() {
    super.initState();
    CarFavs.load().then((v) {
      if (mounted) setState(() => favs = v);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final s = context.read<AppState>();
    _cur = s.currency;
    setState(() => state = 'load');
    try {
      final r = await s.api.carSearch(widget.search, s.currency, s.lang);
      if (!mounted) return;
      setState(() {
        offers = r;
        f = CarFilters();
        vis = 20;
        state = 'ok';
      });
    } catch (_) {
      if (mounted) setState(() => state = 'fail');
    }
  }

  String _sortLabel(AppState s) => s.t(f.sort == 'low' ? 'cx_sLow' : (f.sort == 'top' ? 'cx_sTop' : 'cx_sRec'));

  Future<void> _filters(String section) async {
    final r = await Navigator.push<CarFilters>(
      context,
      MaterialPageRoute(fullscreenDialog: true, builder: (_) => CarFilterScreen(offers: offers, initial: f, section: section)),
    );
    if (r != null && mounted) setState(() {
      f = r;
      vis = 20;
    });
  }

  Widget _chip(String label, VoidCallback on, {bool active = false, int badge = 0}) => Padding(
        padding: const EdgeInsetsDirectional.only(end: 8),
        child: ActionChip(
          onPressed: on,
          backgroundColor: kField,
          side: BorderSide(color: active ? kGold : kLine),
          shape: const StadiumBorder(),
          label: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(label, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: active ? kGold : const Color(0xFFE2E8F0))),
            if (badge > 0) ...[
              const SizedBox(width: 6),
              CircleAvatar(radius: 9, backgroundColor: kGold, child: Text('$badge', style: const TextStyle(fontSize: 10.5, color: kNavy, fontWeight: FontWeight.w800))),
            ],
          ]),
        ),
      );

  Widget _card(AppState s, List<CarOffer> g, int i) {
    final o = g.first;
    final multi = g.length > 1;
    final isOpen = open.contains(o.key);
    final fav = favs.contains(CarFavs.favId(o));
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(16), border: Border.all(color: kGold.withValues(alpha: .25))),
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Stack(children: [
              CarImage(o.image, height: 118),
              PositionedDirectional(
                top: 6,
                end: 6,
                child: InkWell(
                  onTap: () async {
                    await CarFavs.toggle(o);
                    final v = await CarFavs.load();
                    if (mounted) setState(() => favs = v);
                  },
                  child: CircleAvatar(
                    radius: 16,
                    backgroundColor: kNavy.withValues(alpha: .85),
                    child: FaIcon(fav ? FontAwesomeIcons.solidHeart : FontAwesomeIcons.heart, size: 14, color: fav ? const Color(0xFFF43F5E) : const Color(0xFFCBD5E1)),
                  ),
                ),
              ),
            ]),
            const SizedBox(height: 10),
            Text(o.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            Text('${o.category.isEmpty ? s.t('cx_t_${o.kind}') : o.category} · ${s.t('cx_similar')}', style: const TextStyle(fontSize: 12, color: kMuted)),
            const SizedBox(height: 8),
            CarIcons(o, s),
            const SizedBox(height: 6),
            Text('${s.t('cx_pk')}: ${o.pickup.isNotEmpty ? o.pickup : (o.address.isNotEmpty ? o.address : widget.search.pu.name)}', style: const TextStyle(fontSize: 12, color: kMuted, height: 1.5)),
            const SizedBox(height: 8),
            CarBadges(o, s),
            const SizedBox(height: 10),
            SupplierLogo(o),
            const SizedBox(height: 10),
            Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${multi ? '${g.length} ${s.t('cx_offers')} · ' : ''}${s.t('cx_total')}', style: const TextStyle(fontSize: 11, color: kMuted)),
                  Text(carMoney(s, o), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                ]),
              ),
              FilledButton(
                onPressed: multi ? () => setState(() => isOpen ? open.remove(o.key) : open.add(o.key)) : (o.url.isEmpty ? null : () => bookCar(context, o)),
                style: FilledButton.styleFrom(backgroundColor: kGold, foregroundColor: kNavy, minimumSize: const Size(0, 44), padding: const EdgeInsets.symmetric(horizontal: 18), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                child: Text(multi ? s.t('cx_det') : s.t('cx_book'), style: const TextStyle(fontWeight: FontWeight.w800)),
              ),
            ]),
          ]),
        ),
        if (multi && isOpen)
          Container(
            decoration: const BoxDecoration(border: Border(top: BorderSide(color: kLine))),
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
            child: Column(
              children: g
                  .map((x) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(children: [
                          Expanded(child: SupplierLogo(x)),
                          Text(carMoney(s, x), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
                          const SizedBox(width: 10),
                          FilledButton(
                            onPressed: x.url.isEmpty ? null : () => bookCar(context, x),
                            style: FilledButton.styleFrom(backgroundColor: kGold, foregroundColor: kNavy, minimumSize: const Size(0, 36), padding: const EdgeInsets.symmetric(horizontal: 12)),
                            child: Text(s.t('cx_book'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
                          ),
                        ]),
                      ))
                  .toList(),
            ),
          ),
      ]),
    );
  }

  Widget _body(AppState s) {
    if (state == 'load') {
      return ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: 4,
        itemBuilder: (_, __) => Container(height: 250, margin: const EdgeInsets.only(bottom: 12), decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white10))),
      );
    }
    if (state == 'fail') {
      // بديل صامت: نتائج GetRentacar داخل نفس الشاشة
      final q = widget.search;
      return WebPane(url: Links.getRentacar(city: q.pu.name, from: q.from, to: q.to, currency: s.currency, lang: s.lang));
    }
    final g = f.groups(offers);
    final shown = g.take(vis).toList();
    return ListView(padding: const EdgeInsets.fromLTRB(14, 12, 14, 30), children: [
      Text('${f.lastCount} ${s.t('cx_rcount')} · ${_sortLabel(s)}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
      const SizedBox(height: 4),
      Text(s.t('cx_trn'), style: const TextStyle(fontSize: 11, color: kMuted, height: 1.6)),
      const SizedBox(height: 12),
      if (shown.isEmpty) Padding(padding: const EdgeInsets.all(20), child: Text(s.t('cx_empty'), textAlign: TextAlign.center, style: const TextStyle(color: kMuted, height: 1.7))),
      for (var i = 0; i < shown.length; i++) _card(s, shown[i], i),
      if (g.length > shown.length)
        OutlinedButton(
          onPressed: () => setState(() => vis += 20),
          style: OutlinedButton.styleFrom(foregroundColor: kGold, side: const BorderSide(color: kGold), minimumSize: const Size(0, 46)),
          child: Text(s.t('cx_more'), style: const TextStyle(fontWeight: FontWeight.w800)),
        ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    if (state == 'ok' && _cur != s.currency) WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? _load() : null);
    final q = widget.search;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${q.pu.name}${q.dof != null ? ' → ${q.dof!.name}' : ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
          Text('${s.dateLabel(q.from)}, ${q.pt} — ${s.dateLabel(q.to)}, ${q.dt}', style: const TextStyle(fontSize: 11, color: kMuted, fontWeight: FontWeight.w400)),
        ]),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(s.t('cx_edit'), style: const TextStyle(color: kGold, fontWeight: FontWeight.w800)))],
        bottom: state == 'ok'
            ? PreferredSize(
                preferredSize: const Size.fromHeight(50),
                child: SizedBox(
                  height: 50,
                  child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), children: [
                    _chip('⚙ ${s.t('cx_filters')}', () => _filters(''), active: f.active > 0, badge: f.active),
                    _chip('${s.t('cx_sort')}: ${_sortLabel(s)} ▾', () => _filters('sort')),
                    _chip('${s.t('cx_ctype')} ▾', () => _filters('type'), active: f.types.isNotEmpty),
                    _chip('${s.t('cx_cpick')} ▾', () => _filters('pick'), active: f.pick.isNotEmpty),
                  ]),
                ),
              )
            : null,
      ),
      body: _body(s),
    );
  }
}

/// لوحة التصفية الشاملة (ملء الشاشة).
class CarFilterScreen extends StatefulWidget {
  const CarFilterScreen({super.key, required this.offers, required this.initial, this.section = ''});
  final List<CarOffer> offers;
  final CarFilters initial;
  final String section;
  @override
  State<CarFilterScreen> createState() => _CarFilterScreenState();
}

class _CarFilterScreenState extends State<CarFilterScreen> {
  late CarFilters f = widget.initial.copy();
  bool allSup = false;
  final _keys = {'sort': GlobalKey(), 'type': GlobalKey(), 'pick': GlobalKey()};
  late final double lo, hi;

  @override
  void initState() {
    super.initState();
    final p = widget.offers.map((o) => o.total);
    lo = p.isEmpty ? 0 : p.reduce((a, b) => a < b ? a : b).floorToDouble();
    hi = p.isEmpty ? 0 : p.reduce((a, b) => a > b ? a : b).ceilToDouble();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final c = _keys[widget.section]?.currentContext;
      if (c != null) Scrollable.ensureVisible(c, duration: const Duration(milliseconds: 250));
    });
  }

  int get _count {
    f.groups(widget.offers);
    return f.lastCount;
  }

  Widget _h(String t, {GlobalKey? k}) => Padding(key: k, padding: const EdgeInsets.only(top: 18, bottom: 8), child: Text(t, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)));

  Widget _pill(String label, bool on, VoidCallback tap) => ChoiceChip(
        label: Text(label, style: TextStyle(fontWeight: FontWeight.w700, color: on ? kGold : const Color(0xFFE2E8F0))),
        selected: on,
        showCheckmark: false,
        backgroundColor: kField,
        selectedColor: kGold.withValues(alpha: .1),
        side: BorderSide(color: on ? kGold : kLine),
        onSelected: (_) => setState(tap),
      );

  void _tog(Set<String> set, String v) => set.contains(v) ? set.remove(v) : set.add(v);

  Widget _sw(String title, String sub, bool v, ValueChanged<bool> on) => SwitchListTile(
        contentPadding: EdgeInsets.zero,
        dense: true,
        activeColor: kGold,
        value: v,
        onChanged: (x) => setState(() => on(x)),
        title: Text(title, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
        subtitle: sub.isEmpty ? null : Text(sub, style: const TextStyle(fontSize: 11.5, color: kMuted)),
      );

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final O = widget.offers;
    final kinds = <String, ({int n, String img, double p})>{};
    for (final o in O) {
      final k = kinds[o.kind];
      final better = o.image.isNotEmpty && (k == null || k.img.isEmpty || o.total < k.p);
      kinds[o.kind] = (n: (k?.n ?? 0) + 1, img: better ? o.image : (k?.img ?? ''), p: better ? o.total : (k?.p ?? 1e12));
    }
    final sup = <String, ({double min, String logo})>{};
    for (final o in O) {
      final x = sup[o.supplier];
      sup[o.supplier] = (min: x == null || o.total < x.min ? o.total : x.min, logo: (x?.logo.isNotEmpty ?? false) ? x!.logo : o.logo);
    }
    final names = sup.keys.toList()..sort((a, b) => sup[a]!.min.compareTo(sup[b]!.min));
    final listed = allSup || names.length <= 6 ? names : names.take(6).toList();
    final cur = O.isEmpty ? s.currency.toUpperCase() : (O.first.currency.isEmpty ? s.currency.toUpperCase() : O.first.currency);
    final rv = RangeValues((f.pmin ?? lo).clamp(lo, hi).toDouble(), (f.pmax ?? hi).clamp(lo, hi).toDouble());
    return Scaffold(
      appBar: AppBar(title: Text(s.t('cx_filters'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
        _h(s.t('cx_sort'), k: _keys['sort']),
        Wrap(spacing: 8, children: [
          _pill(s.t('cx_sRec'), f.sort == 'rec', () => f.sort = 'rec'),
          _pill(s.t('cx_sLow'), f.sort == 'low', () => f.sort = 'low'),
          _pill(s.t('cx_sTop'), f.sort == 'top', () => f.sort = 'top'),
        ]),
        const Divider(height: 28, color: kLine),
        _sw(s.t('cx_fTerm'), s.t('cx_fTermS'), f.terminal, (v) => f.terminal = v),
        _sw(s.t('cx_fUnl'), s.t('cx_fUnlS'), f.unlimited, (v) => f.unlimited = v),
        _sw(s.t('cx_fFc'), s.t('cx_fFcS'), f.fc, (v) => f.fc = v),
        _sw(s.t('cx_fPl'), s.t('cx_fPlS'), f.pl, (v) => f.pl = v),
        _sw(s.t('cx_fFf'), s.t('cx_fFfS'), f.ff, (v) => f.ff = v),
        _h(s.t('cx_seats')),
        Wrap(spacing: 8, children: [for (final k in ['1-3', '4-5', '6+']) _pill(k == '6+' ? '+6' : k, f.seats.contains(k), () => _tog(f.seats, k))]),
        _h('${s.t('cx_price')} ($cur)'),
        if (hi > lo) ...[
          RangeSlider(
            values: rv,
            min: lo,
            max: hi,
            activeColor: kGold,
            inactiveColor: kLine,
            labels: RangeLabels(rv.start.round().toString(), rv.end.round().toString()),
            onChanged: (v) => setState(() {
              f.pmin = v.start <= lo ? null : v.start.roundToDouble();
              f.pmax = v.end >= hi ? null : v.end.roundToDouble();
            }),
          ),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('${s.t('cx_min')}: ${rv.start.round()}', style: const TextStyle(color: kMuted, fontSize: 12)),
            Text('${s.t('cx_max')}: ${rv.end.round()}', style: const TextStyle(color: kMuted, fontSize: 12)),
          ]),
        ],
        _h(s.t('cx_trans')),
        Wrap(spacing: 8, children: [_pill(s.t('cx_man'), f.trans.contains('m'), () => _tog(f.trans, 'm')), _pill(s.t('cx_auto'), f.trans.contains('a'), () => _tog(f.trans, 'a'))]),
        _h(s.t('cx_ctype'), k: _keys['type']),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final k in ['small', 'medium', 'large', 'suv', 'lux', 'people', 'van'])
            if (kinds[k] != null)
              InkWell(
                onTap: () => setState(() => _tog(f.types, k)),
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  width: 104,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: kField, borderRadius: BorderRadius.circular(16), border: Border.all(color: f.types.contains(k) ? kGold : kLine)),
                  child: Column(children: [
                    SizedBox(height: 46, child: kinds[k]!.img.isEmpty ? const Center(child: FaIcon(FontAwesomeIcons.car, color: kMuted, size: 22)) : Image.network(kinds[k]!.img, fit: BoxFit.contain, errorBuilder: (_, __, ___) => const Center(child: FaIcon(FontAwesomeIcons.car, color: kMuted, size: 22)))),
                    const SizedBox(height: 4),
                    Text(s.t('cx_t_$k'), textAlign: TextAlign.center, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: f.types.contains(k) ? kGold : Colors.white)),
                    Text('${kinds[k]!.n}', style: const TextStyle(fontSize: 10.5, color: kMuted)),
                  ]),
                ),
              ),
        ]),
        _h(s.t('cx_cpick'), k: _keys['pick']),
        Wrap(spacing: 8, children: [
          _pill(s.t('cx_pShuttle'), f.pick.contains('shuttle'), () => _tog(f.pick, 'shuttle')),
          _pill(s.t('cx_pTerm'), f.pick.contains('term'), () => _tog(f.pick, 'term')),
          _pill(s.t('cx_pMeet'), f.pick.contains('meet'), () => _tog(f.pick, 'meet')),
        ]),
        _h(s.t('cx_feat')),
        _sw(s.t('cx_ac'), '', f.ac, (v) => f.ac = v),
        _sw(s.t('cx_f4'), '', f.fwd, (v) => f.fwd = v),
        _h(s.t('cx_sup')),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          dense: true,
          activeColor: kGold,
          checkColor: kNavy,
          value: f.sup.isEmpty,
          onChanged: (_) => setState(() => f.sup.clear()),
          title: Text(s.t('cx_selAll'), style: const TextStyle(fontWeight: FontWeight.w700)),
        ),
        for (final n in listed)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            activeColor: kGold,
            checkColor: kNavy,
            value: f.sup.contains(n),
            onChanged: (_) => setState(() => _tog(f.sup, n)),
            title: Row(children: [
              if (sup[n]!.logo.isNotEmpty)
                Container(
                  height: 22,
                  width: 52,
                  margin: const EdgeInsetsDirectional.only(end: 8),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(5)),
                  padding: const EdgeInsets.all(2),
                  child: Image.network(sup[n]!.logo, fit: BoxFit.contain, errorBuilder: (_, __, ___) => const SizedBox.shrink()),
                ),
              Expanded(child: Text(n, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13))),
              Text('$cur ${s.number(sup[n]!.min)}', style: const TextStyle(fontSize: 12, color: kMuted)),
            ]),
          ),
        if (!allSup && names.length > 6)
          TextButton(onPressed: () => setState(() => allSup = true), child: Text(s.t('cx_showAll'), style: const TextStyle(color: kGold, fontWeight: FontWeight.w800))),
      ]),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          decoration: const BoxDecoration(color: kNavy, border: Border(top: BorderSide(color: kLine))),
          child: Row(children: [
            Expanded(child: OutlinedButton(onPressed: () => setState(() => f = CarFilters()), style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48), foregroundColor: Colors.white, side: const BorderSide(color: kLine)), child: Text(s.t('cx_reset'), style: const TextStyle(fontWeight: FontWeight.w800)))),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: FilledButton(
                onPressed: () => Navigator.pop(context, f),
                style: FilledButton.styleFrom(backgroundColor: kGold, foregroundColor: kNavy, minimumSize: const Size(0, 48), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                child: Text('${s.t('cx_show')} $_count ${s.t('cx_rcount')}', style: const TextStyle(fontWeight: FontWeight.w800)),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
