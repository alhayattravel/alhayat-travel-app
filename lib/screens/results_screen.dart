import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../services/api_service.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';

class ResultsScreen extends StatefulWidget {
  const ResultsScreen({super.key, required this.query});
  final FlightQuery query;
  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> {
  List<FlightOffer> _offers = [];
  bool _loading = true;
  bool _error = false;
  String _sort = 'price';
  bool _directOnly = false;
  String _key = '';

  Future<void> _load(AppState s) async {
    final key = '${s.currency}|${s.lang}';
    _key = key;
    setState(() {
      _loading = true;
      _error = false;
    });
    final q = widget.query;
    try {
      final r = await s.api.flights(
        origin: q.origin,
        destination: q.destination,
        departure: ymd(q.departure),
        returnDate: q.type == 'round' && q.returnDate != null ? ymd(q.returnDate!) : null,
        currency: s.currency,
        lang: s.lang,
      );
      if (!mounted || _key != key) return;
      setState(() {
        _offers = r;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || _key != key) return;
      setState(() {
        _error = true;
        _loading = false;
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final s = Provider.of<AppState>(context);
    final key = '${s.currency}|${s.lang}';
    if (key != _key) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _load(s);
      });
      _key = key; // يمنع التكرار قبل بدء التحميل
    }
  }

  List<FlightOffer> get _view {
    var l = List<FlightOffer>.from(_offers);
    if (_directOnly) l = l.where((o) => o.transfers == 0).toList();
    if (_sort == 'price') {
      l.sort((a, b) => a.price.compareTo(b.price));
    } else {
      l.sort((a, b) => (a.durationTo ?? 1 << 30).compareTo(b.durationTo ?? 1 << 30));
    }
    return l;
  }

  Map<String, dynamic> _item(AppState s, FlightOffer o) {
    final q = widget.query;
    return {
      'id': s.offerId(q.origin, q.destination, o.depDate, o.retDate, o.airline, o.price),
      'o': q.origin,
      'd': q.destination,
      'oName': q.legs.first.from!.title,
      'dName': q.legs.last.to!.title,
      'dep': o.depDate,
      'ret': o.retDate,
      'price': o.price,
      'cur': s.currency,
      'airline': o.airline,
      'adults': q.adults,
      'children': q.children,
      'infants': q.infants,
      'cabin': q.cabin,
    };
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final q = widget.query;
    final list = _view;
    final route = '${q.legs.first.from!.title} ${q.type == 'round' ? '⇄' : '→'} ${q.legs.last.to!.title}';
    final dates = q.type == 'round' && q.returnDate != null ? '${s.dateLabel(q.departure)} – ${s.dateLabel(q.returnDate!)}' : s.dateLabel(q.departure);
    return Scaffold(
      appBar: AppBar(title: Text(s.t('results')), actions: const [LangCurrencyActions()]),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Panel(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              const Icon(Icons.flight, color: kGold),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(route, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15.5)),
                  const SizedBox(height: 3),
                  Text('$dates • ${q.adults + q.children + q.infants} • ${s.t('class_${q.cabin}')}', style: const TextStyle(color: kMuted, fontSize: 12.5)),
                ]),
              ),
            ]),
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 16), children: [
            _chip(s.t('sort_cheapest'), _sort == 'price', () => setState(() => _sort = 'price')),
            const SizedBox(width: 8),
            _chip(s.t('sort_fastest'), _sort == 'time', () => setState(() => _sort = 'time')),
            const SizedBox(width: 8),
            _chip(s.t('direct_only'), _directOnly, () => setState(() => _directOnly = !_directOnly)),
          ]),
        ),
        Expanded(child: _body(s, list)),
      ]),
    );
  }

  Widget _chip(String label, bool on, VoidCallback f) => FilterChip(
        label: Text(label),
        selected: on,
        onSelected: (_) => f(),
        selectedColor: kGold,
        checkmarkColor: kNavy,
        backgroundColor: kCard,
        side: const BorderSide(color: kLine),
        labelStyle: TextStyle(color: on ? kNavy : Colors.white, fontWeight: FontWeight.w800, fontSize: 12.5),
      );

  Widget _body(AppState s, List<FlightOffer> list) {
    if (_loading) return const Center(child: CircularProgressIndicator(color: kGold));
    if (_error) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(s.t('load_error'), textAlign: TextAlign.center, style: const TextStyle(color: kMuted)),
            const SizedBox(height: 14),
            SizedBox(width: 200, child: GoldButton(label: s.t('retry'), onPressed: () => _load(s))),
          ]),
        ),
      );
    }
    if (list.isEmpty) {
      return Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(s.t('no_results'), textAlign: TextAlign.center, style: const TextStyle(color: kMuted, fontSize: 15, height: 1.6))));
    }
    final q = widget.query;
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      itemCount: list.length + 1,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, i) {
        if (i == list.length) {
          return Padding(padding: const EdgeInsets.only(top: 6), child: Text(s.t('per_person_note'), textAlign: TextAlign.center, style: const TextStyle(color: kMuted, fontSize: 12)));
        }
        final o = list[i];
        final item = _item(s, o);
        final saved = s.isSaved(item['id'] as String);
        final info = [o.depTime, s.duration(o.durationTo), s.stops(o.transfers)].where((e) => e.isNotEmpty).join(' • ');
        return Panel(
          child: Column(children: [
            Row(children: [
              AirlineLogo(o.airline),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(o.retDate.isNotEmpty ? '${o.depDate}  ⇄  ${o.retDate}' : o.depDate, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14.5)),
                  const SizedBox(height: 3),
                  Text(info, style: const TextStyle(color: kMuted, fontSize: 12.5)),
                ]),
              ),
              IconButton(
                icon: Icon(saved ? Icons.star : Icons.star_border, color: kGold),
                onPressed: () {
                  final added = s.toggleSaved(item);
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(duration: const Duration(seconds: 1), content: Text(s.t(added ? 'saved' : 'removed'))));
                },
              ),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              Text(s.money(o.price), style: const TextStyle(color: kGold, fontSize: 21, fontWeight: FontWeight.w900)),
              const Spacer(),
              SizedBox(
                width: 150,
                child: GoldButton(
                  label: s.t('book_now'),
                  onPressed: () => openUrl(
                    context,
                    Links.flight(q, s.currency, s.lang, depOverride: DateTime.tryParse(o.depDate), retOverride: DateTime.tryParse(o.retDate)),
                  ),
                ),
              ),
            ]),
          ]),
        );
      },
    );
  }
}

/// نتائج السيارات: تعرض بطاقات حقيقية فقط عند توفر مسار /cars في الـ Worker؛
/// وإلا تظهر حالة "قريباً" مع واتساب (بلا أسعار وهمية).
class CarResultsScreen extends StatefulWidget {
  const CarResultsScreen({super.key, required this.pickup, required this.dropoff, required this.from, required this.to, required this.age});
  final Airport pickup, dropoff;
  final DateTime from, to;
  final int age;
  @override
  State<CarResultsScreen> createState() => _CarResultsScreenState();
}

class _CarResultsScreenState extends State<CarResultsScreen> {
  List<CarOffer>? _cars;
  bool _loading = true;
  String _key = '';

  Future<void> _load(AppState s) async {
    setState(() => _loading = true);
    final r = await s.api.cars(
      pickup: widget.pickup.code,
      dropoff: widget.dropoff.code,
      pickupDate: ymd(widget.from),
      dropoffDate: ymd(widget.to),
      driverAge: widget.age,
      currency: s.currency,
      lang: s.lang,
    );
    if (mounted) {
      setState(() {
        _cars = r;
        _loading = false;
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final s = Provider.of<AppState>(context);
    final key = '${s.currency}|${s.lang}';
    if (key != _key) {
      _key = key;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _load(s);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final msg = '${widget.pickup.title} → ${widget.dropoff.title}, ${ymd(widget.from)} – ${ymd(widget.to)}';
    return Scaffold(
      appBar: AppBar(title: Text(s.t('tab_cars')), actions: const [LangCurrencyActions()]),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: kGold))
          : (_cars == null || _cars!.isEmpty)
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Panel(
                      padding: const EdgeInsets.all(22),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        const CircleAvatar(radius: 30, backgroundColor: kNavy, child: Icon(Icons.directions_car, color: kGold, size: 30)),
                        const SizedBox(height: 14),
                        Text(s.t('cars_soon_title'), textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
                        const SizedBox(height: 8),
                        Text(s.t('cars_soon_body'), textAlign: TextAlign.center, style: const TextStyle(color: kMuted, height: 1.7)),
                        const SizedBox(height: 18),
                        GoldButton(label: s.t('cars_whatsapp'), icon: Icons.chat, onPressed: () => openUrl(context, Links.wa(msg))),
                      ]),
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: _cars!.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final c = _cars![i];
                    return Panel(
                      child: Row(children: [
                        if (c.imageUrl.isNotEmpty)
                          SizedBox(width: 96, child: Image.network(c.imageUrl, errorBuilder: (_, __, ___) => const Icon(Icons.directions_car, color: kGold, size: 40)))
                        else
                          const Icon(Icons.directions_car, color: kGold, size: 40),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(c.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                            Text([c.category, c.supplier].where((e) => e.isNotEmpty).join(' • '), style: const TextStyle(color: kMuted, fontSize: 12)),
                            const SizedBox(height: 6),
                            Text(s.money(c.price, c.currency.isEmpty ? s.currency : c.currency), style: const TextStyle(color: kGold, fontWeight: FontWeight.w900, fontSize: 18)),
                          ]),
                        ),
                        SizedBox(
                          width: 104,
                          child: GoldButton(label: s.t('book_car'), onPressed: c.bookUrl.isEmpty ? null : () => openUrl(context, Uri.parse(c.bookUrl))),
                        ),
                      ]),
                    );
                  },
                ),
    );
  }
}
