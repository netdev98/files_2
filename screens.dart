import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import '../providers/trip_provider.dart';
import '../main.dart' show kTabNotifier;
import '../services/billing_service.dart';
import 'ai_itinerary_screen.dart';
import 'packing_screen.dart';
import 'expense_screen.dart';
import 'flight_tracker_screen.dart';
import 'wandr_check_screen.dart';
import 'deal_finder_screen.dart';
import '../models/models.dart';
import '../data/destinations.dart';
import '../theme/theme.dart';
import '../widgets/widgets.dart';

// ── File-level billing singleton — shared across all screens ─────────────────
final _billing = BillingService.instance;

// ─────────────────────────── HOME ───────────────────────────
// ── Global plan label helper ─────────────────────────────────────────────────
String planLabel(String? plan) {
  switch (plan) {
    case 'lifetime_early': return 'Early Bird Pro ₱399';
    case 'lifetime':       return 'Lifetime Pro ₱799';
    case 'per_trip':       return 'Per Trip Pro';
    default:               return 'Pro member';
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override State<HomeScreen> createState() => _HS();
}

class _HS extends State<HomeScreen> {
  Timer? _timer;
  Duration _left = Duration.zero;

  @override void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _updateCD());
  }
  @override void dispose() { _timer?.cancel(); super.dispose(); }

  void _updateCD() {
    final date = context.read<TripProvider>().trip?.date;
    if (date == null || date.isEmpty) { if (mounted) setState(() => _left = Duration.zero); return; }
    final travel = DateTime.tryParse(date);
    if (travel == null) return;
    final diff = travel.difference(DateTime.now());
    if (mounted) setState(() => _left = diff.isNegative ? Duration.zero : diff);
  }

  @override Widget build(BuildContext ctx) {
    final tp  = ctx.watch<TripProvider>();
    final d   = tp.dest;
    final b   = tp.budget;

    return Scaffold(
      backgroundColor: (Theme.of(ctx).brightness == Brightness.dark ? W.darkBg : W.bg),
      body: CustomScrollView(slivers: [

        // ── Hero app bar ────────────────────────────────────────────────────
        SliverAppBar(
          expandedHeight: 200,
          pinned: true,
          backgroundColor: (Theme.of(ctx).brightness == Brightness.dark) ? const Color(0xFF14181F) : W.brand,
          flexibleSpace: FlexibleSpaceBar(
            background: Stack(fit: StackFit.expand, children: [
              // Background pattern
              Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: (Theme.of(ctx).brightness == Brightness.dark) ? [Color(0xFF0F1117), Color(0xFF1A1F32), Color(0xFF0F1117)] : [W.brand, Color(0xFF1A3FD4), W.brand],
                    begin: Alignment.topLeft, end: Alignment.bottomRight,
                  ),
                ),
              ),
              // Accent orb
              Positioned(top: -30, right: -20, child: Container(
                width: 180, height: 180,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [
                    Colors.white.withOpacity((Theme.of(ctx).brightness == Brightness.dark) ? 0.3 : 0.2),
                    Colors.transparent,
                  ]),
                ),
              )),
              // Content
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 54, 20, 16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  // Top bar — logo + user
                  Row(children: [
                    Row(children: [
                      Container(
                        width: 32, height: 32,
                        decoration: BoxDecoration(
                          color: W.brand,
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: const Icon(Icons.explore, color: Colors.white, size: 18),
                      ),
                      const SizedBox(width: 8),
                      Row(children: [
                        Text('wandr', style: W.h(18, c: Colors.white, w: FontWeight.w800)),
                        Text('.', style: W.h(19, c: W.teal, w: FontWeight.w800)),
                      ]),
                    ]),
                    const Spacer(),
                    GestureDetector(
                      onTap: () => _showUserProfile(ctx, tp),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(100),
                          border: Border.all(color: Colors.white.withOpacity(0.12), width: 0.5),
                        ),
                        child: Row(children: [
                          WUserAvatar(profile: tp.userProfile, sz: 24),
                          const SizedBox(width: 7),
                          Text(
                            tp.userProfile?.name.split(' ').first ?? 'Traveler',
                            style: W.b(12, c: Colors.white, w: FontWeight.w600),
                          ),
                          const SizedBox(width: 4),
                          const Icon(Icons.keyboard_arrow_down, color: Colors.white70, size: 15),
                        ]),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 16),
                  // Greeting
                  Text(
                    d != null ? 'Next stop' : 'Hello, traveler ✈️',
                    style: W.b(12, c: Colors.white.withOpacity(0.5)),
                  ),
                  const SizedBox(height: 2),
                  d != null
                    ? Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                        Text(d.flag, style: const TextStyle(fontSize: 22)),
                        const SizedBox(width: 8),
                        Expanded(child: Text(d.name, style: W.h(22, c: Colors.white, w: FontWeight.w800), overflow: TextOverflow.ellipsis)),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(
                            color: tp.mode == 'local' ? W.teal.withOpacity(0.2) : W.brand.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(100),
                            border: Border.all(
                              color: tp.mode == 'local' ? W.teal.withOpacity(0.5) : W.brand.withOpacity(0.5),
                              width: 0.5,
                            ),
                          ),
                          child: Text(
                            tp.mode == 'local' ? 'Local PH' : 'International',
                            style: W.b(10, c: tp.mode == 'local' ? W.teal : W.brand, w: FontWeight.w600),
                          ),
                        ),
                      ])
                    : Text('Where are we going?', style: W.h(22, c: Colors.white.withOpacity(0.4), w: FontWeight.w800)),
                ]),
              ),
            ]),
          ),
        ),

        SliverToBoxAdapter(child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

            // ── Trip card ────────────────────────────────────────────────────
            _TripCard(left: _left, tp: tp, d: d, b: b, onDatePick: (dt) {
              tp.setDate(dt.toIso8601String().split('T').first);
              _updateCD();
            }, onNightsChange: (n) => tp.setNights(n)),
            const SizedBox(height: 16),

            // ── Stats row ────────────────────────────────────────────────────
            _StatsRow(tp: tp, ctx: ctx),
            const SizedBox(height: 16),

            // ── Budget pill ──────────────────────────────────────────────────
            if (b != null && b.total > 0) ...[
              _BudgetPill(b: b, onTap: () => kTabNotifier.value = 2),
              const SizedBox(height: 16),
            ],

            // ── Countries carousel ────────────────────────────────────────
            _SectionLabel(label: "Countries I've been to", trailing: GestureDetector(
              onTap: () => Navigator.push(ctx, MaterialPageRoute(builder: (_) => const PassportScreen())),
              child: Text('See all', style: W.b(12, c: W.brand)),
            )),
            const SizedBox(height: 8),
            if (tp.visited.isEmpty)
              _EmptyChip(label: 'Add first country', icon: Icons.add, onTap: () => _addCountry(ctx, tp))
            else _CountryCarousel(visited: tp.visited, onAdd: () => _addCountry(ctx, tp)),
            const SizedBox(height: 16),

            // ── No trip selected prompt ──────────────────────────────────────
            if (d == null) ...[
              _NoTripCard(onTap: () => kTabNotifier.value = 1),
              const SizedBox(height: 16),
            ],

            // ── Quick actions ─────────────────────────────────────────────
            _SectionLabel(label: 'Quick actions'),
            const SizedBox(height: 8),
            _QuickActions(ctx: ctx, tp: tp),
            const SizedBox(height: 16),

            // ── Travel tips ──────────────────────────────────────────────────
            _SectionLabel(label: 'Traveler tip'),
            const SizedBox(height: 8),
            _TravelTipsCard(),
            const SizedBox(height: 80),
          ]),
        )),
      ]),
    );
  }

  // ── helpers ────────────────────────────────────────────────────────────────
  String _passportLevel(int n) {
    if (n >= 15) return 'World Explorer';
    if (n >= 10) return 'Globe-trotter';
    if (n >= 7)  return 'Wanderlust';
    if (n >= 4)  return 'Adventurer';
    if (n >= 2)  return 'Explorer';
    return 'First Steps';
  }

  Widget _buildDateDisplay(String iso) {
    try {
      final d = DateTime.parse(iso);
      const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
      const days = ['Mon','Tue','Wed','Thu','Fri','Sat','Sun'];
      return Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Text('${d.day}', style: W.h(28)),
        const SizedBox(width: 6),
        Padding(padding: const EdgeInsets.only(bottom: 2), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(months[d.month - 1], style: W.b(13, w: FontWeight.w700)),
          Text('${days[d.weekday - 1]} · ${d.year}', style: W.b(10, c: Colors.white.withOpacity(0.6))),
        ])),
      ]);
    } catch (_) { return Text(iso, style: W.b(13, c: Colors.white)); }
  }

  // ── Country management ──────────────────────────────────────────────────────
  void _addCountry(BuildContext ctx, TripProvider tp) {
    showModalBottomSheet(context: ctx, isScrollControlled: true, backgroundColor: W.bg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _AddCountrySheet(tp: tp));
  }

  void _showCountryDetail(BuildContext ctx, VisitedCountry v) {
    final parentCtx = ctx;
    showModalBottomSheet(
      context: ctx, isScrollControlled: true,
      backgroundColor: (Theme.of(ctx).brightness == Brightness.dark) ? const Color(0xFF0F1117) : W.bg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (sheetCtx) => _CountryDetailSheet(
        v: v,
        onEdit: () {
          Navigator.pop(sheetCtx);
          _showEditCountrySheet(parentCtx, v);
        },
      ),
    );
  }

  void _showEditCountrySheet(BuildContext ctx, VisitedCountry v) {
    final tp = ctx.read<TripProvider>();
    showModalBottomSheet(context: ctx, isScrollControlled: true, backgroundColor: W.bg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (bctx) => _EditCountrySheet(tp: tp, visited: v));
  }

  void _showUserProfile(BuildContext ctx, TripProvider tp) {
    showModalBottomSheet(context: ctx, isScrollControlled: true, backgroundColor: W.bg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _ProfileSheet(tp: tp));
  }

  Widget _budgetBreakdownRow(IconData icon, String label, double v, Color c) =>
    Padding(padding: const EdgeInsets.only(bottom: 6), child: Row(children: [
      Icon(icon, size: 13, color: c), const SizedBox(width: 7),
      Expanded(child: Text(label, style: W.b(12))),
      Text('₱${v.toStringAsFixed(0)}', style: W.b(12, c: c, w: FontWeight.w600)),
    ]));

  Widget _stat(IconData icon, String label, String value, Color color) =>
    Column(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 16, color: color), const SizedBox(height: 3),
      Text(value, style: W.h(14, c: color)), Text(label, style: W.b(9, c: W.txMuted)),
    ]);

  Widget _tripRow(IconData ic, String l, String v) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(children: [
      Icon(ic, size: 14, color: W.txMuted), const SizedBox(width: 8),
      Text(l, style: W.b(12, c: W.txMuted)),
      const Spacer(),
      Text(v, style: W.b(12, w: FontWeight.w600)),
    ]),
  );

  String _fmt(String? iso) {
    if (iso == null || iso.isEmpty) return '';
    try {
      final d = DateTime.parse(iso);
      const m = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
      return '${m[d.month-1]} ${d.year}';
    } catch (_) { return ''; }
  }
}

// ── Sub-widgets ─────────────────────────────────────────────────────────────

class _TripCard extends StatelessWidget {
  final Duration left;
  final TripProvider tp;
  final Dest? d;
  final Budget? b;
  final ValueChanged<DateTime> onDatePick;
  final ValueChanged<int> onNightsChange;
  const _TripCard({required this.left, required this.tp, required this.d, required this.b,
    required this.onDatePick, required this.onNightsChange});

  @override Widget build(BuildContext ctx) {
    if (d == null) return const SizedBox.shrink();
    return GestureDetector(
      onTap: () async {
        final dt = await showDatePicker(
          context: ctx,
          initialDate: tp.trip?.date?.isNotEmpty == true
            ? (DateTime.tryParse(tp.trip!.date!) ?? DateTime.now().add(const Duration(days: 30)))
            : DateTime.now().add(const Duration(days: 30)),
          firstDate: DateTime.now(),
          lastDate: DateTime.now().add(const Duration(days: 730)),
        );
        if (dt != null) onDatePick(dt);
      },
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: (Theme.of(ctx).brightness == Brightness.dark) ? const Color(0xFF1A1F32) : W.bg,
          borderRadius: BorderRadius.circular(W.rLg),
          border: Border.all(color: (Theme.of(ctx).brightness == Brightness.dark) ? Colors.white.withOpacity(0.07) : W.bdr, width: 0.5),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Label row
          Row(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.08),
                borderRadius: BorderRadius.circular(100),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.flight_takeoff_rounded, color: Colors.white54, size: 11),
                const SizedBox(width: 4),
                Text('Trip details', style: W.b(9, c: (Theme.of(ctx).brightness == Brightness.dark ? W.darkTx : W.tx)Muted)),
              ]),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: W.brand.withOpacity(0.15),
                borderRadius: BorderRadius.circular(100),
                border: Border.all(color: W.brand.withOpacity(0.3), width: 0.5),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.edit_calendar_outlined, color: W.brand, size: 10),
                const SizedBox(width: 3),
                Text('Edit date', style: W.b(9, c: W.brand)),
              ]),
            ),
          ]),
          const SizedBox(height: 14),
          // Date + Nights
          Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Departure', style: W.b(9, c: (Theme.of(ctx).brightness == Brightness.dark ? W.darkTx : W.tx)Muted)),
              const SizedBox(height: 4),
              tp.trip?.date?.isNotEmpty == true
                ? _dateDisplay(tp.trip!.date!)
                : Text('Tap to set date', style: W.b(14, c: (Theme.of(ctx).brightness == Brightness.dark ? W.darkTx : W.tx)Hint)),
            ])),
            Container(width: 1, height: 40, color: (Theme.of(ctx).brightness == Brightness.dark ? W.darkBdr : W.bdr), margin: const EdgeInsets.symmetric(horizontal: 16)),
            Column(crossAxisAlignment: CrossAxisAlignment.center, children: [
              Text('Duration', style: W.b(9, c: (Theme.of(ctx).brightness == Brightness.dark ? W.darkTx : W.tx)Muted)),
              const SizedBox(height: 4),
              Row(children: [
                _stepBtn(Icons.remove, () { final n = (tp.trip?.nights ?? 5) - 1; if (n >= 1) onNightsChange(n); }),
                Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: Column(children: [
                  Text('${tp.trip?.nights ?? 5}', style: W.h(22)),
                  Text('nights', style: W.b(9, c: (Theme.of(ctx).brightness == Brightness.dark ? W.darkTx : W.tx)Muted)),
                ])),
                _stepBtn(Icons.add, () { final n = (tp.trip?.nights ?? 5) + 1; if (n <= 30) onNightsChange(n); }),
              ]),
            ]),
          ]),
          // Countdown
          if (left.inSeconds > 0) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.05),
                borderRadius: BorderRadius.circular(W.rSm),
                border: Border.all(color: Colors.white.withOpacity(0.06), width: 0.5),
              ),
              child: Row(children: [
                Container(
                  width: 6, height: 6,
                  decoration: BoxDecoration(color: (Theme.of(ctx).brightness == Brightness.dark) ? W.teal : W.brand, shape: BoxShape.circle),
                ),
                const SizedBox(width: 8),
                Text(
                  '${left.inDays}d ${left.inHours % 24}h ${left.inMinutes % 60}m until departure',
                  style: W.b(11, c: (Theme.of(ctx).brightness == Brightness.dark ? W.darkTx : W.tx)Muted),
                ),
              ]),
            ),
          ],
        ]),
      ),
    );
  }

  Widget _dateDisplay(String iso) {
    try {
      final d = DateTime.parse(iso);
      const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
      const days = ['Mon','Tue','Wed','Thu','Fri','Sat','Sun'];
      return Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Text('${d.day}', style: W.h(28, c: (Theme.of(ctx).brightness == Brightness.dark ? W.darkTx : W.tx))),
        const SizedBox(width: 6),
        Padding(padding: const EdgeInsets.only(bottom: 3), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(months[d.month - 1], style: W.b(13, c: (Theme.of(ctx).brightness == Brightness.dark ? W.darkTx : W.tx), w: FontWeight.w700)),
          Text('${days[d.weekday - 1]} · ${d.year}', style: W.b(10, c: (Theme.of(ctx).brightness == Brightness.dark ? W.darkTx : W.tx)Muted)),
        ])),
      ]);
    } catch (_) { return Text(iso, style: W.b(13, c: (Theme.of(ctx).brightness == Brightness.dark ? W.darkTx : W.tx))); }
  }

  Widget _stepBtn(IconData icon, VoidCallback onTap) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: 26, height: 26,
      decoration: BoxDecoration(
        color: (Theme.of(ctx).brightness == Brightness.dark) ? Colors.white.withOpacity(0.08) : W.surface,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: (Theme.of(ctx).brightness == Brightness.dark ? W.darkBdr : W.bdr), width: 0.5),
      ),
      child: Icon(icon, color: (Theme.of(ctx).brightness == Brightness.dark ? W.darkTx : W.tx), size: 13),
    ),
  );
}

class _StatsRow extends StatelessWidget {
  final TripProvider tp;
  final BuildContext ctx;
  const _StatsRow({required this.tp, required this.ctx});

  @override Widget build(BuildContext context) => Row(children: [
    _stat(Icons.checklist_rounded,   'Requirements',  tp.checks.isEmpty ? '—' : '${tp.checksDone}/${tp.checks.length}',
      const Color(0xFF22C55E), () => Navigator.push(ctx, MaterialPageRoute(builder: (_) => const DocsScreen()))),
    const SizedBox(width: 8),
    _stat(Icons.public_rounded,      'Countries',     '${tp.visited.length}',
      W.brand, () => Navigator.push(ctx, MaterialPageRoute(builder: (_) => const PassportScreen()))),
    const SizedBox(width: 8),
    _stat(Icons.folder_open_rounded, 'Documents',     '${tp.docs.length}',
      W.coral, () => Navigator.push(ctx, MaterialPageRoute(builder: (_) => const DocsScreen()))),
    const SizedBox(width: 8),
    _stat(Icons.people_outline,      'Buddies',       '${tp.buddies.length}',
      W.teal, () => Navigator.push(ctx, MaterialPageRoute(builder: (_) => const TeamScreen()))),
  ]);

  Widget _stat(IconData icon, String label, String value, Color color, VoidCallback onTap) =>
    Expanded(child: GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: (Theme.of(context).brightness == Brightness.dark) ? const Color(0xFF1A1F32) : W.bg,
          borderRadius: BorderRadius.circular(W.rMd),
          border: Border.all(color: (Theme.of(context).brightness == Brightness.dark) ? Colors.white.withOpacity(0.06) : W.bdr, width: 0.5),
        ),
        child: Column(children: [
          Container(
            width: 30, height: 30,
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, color: color, size: 15),
          ),
          const SizedBox(height: 6),
          Text(value, style: W.h(16, c: (Theme.of(context).brightness == Brightness.dark ? W.darkTx : W.tx))),
          Text(label, style: W.b(8, c: (Theme.of(context).brightness == Brightness.dark ? W.darkTx : W.tx)Muted), overflow: TextOverflow.ellipsis),
        ]),
      ),
    ));
}

class _BudgetPill extends StatelessWidget {
  final Budget b;
  final VoidCallback onTap;
  const _BudgetPill({required this.b, required this.onTap});

  @override Widget build(BuildContext ctx) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: (Theme.of(ctx).brightness == Brightness.dark) ? const Color(0xFF1A1F32) : W.bg,
        borderRadius: BorderRadius.circular(W.rMd),
        border: Border.all(color: (Theme.of(ctx).brightness == Brightness.dark) ? Colors.white.withOpacity(0.06) : W.bdr, width: 0.5),
      ),
      child: Row(children: [
        Container(
          width: 32, height: 32,
          decoration: BoxDecoration(color: W.teal.withOpacity(0.15), borderRadius: BorderRadius.circular(9)),
          child: const Icon(Icons.account_balance_wallet_outlined, color: W.teal, size: 15),
        ),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Estimated budget', style: W.b(11, c: (Theme.of(ctx).brightness == Brightness.dark ? W.darkTx : W.tx)Muted)),
          Text('₱\${b.total.toStringAsFixed(0)}', style: W.h(18, c: (Theme.of(ctx).brightness == Brightness.dark ? W.darkTx : W.tx))),
        ])),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: W.teal.withOpacity(0.15),
            borderRadius: BorderRadius.circular(100),
          ),
          child: Text('Edit →', style: W.b(11, c: W.teal, w: FontWeight.w600)),
        ),
      ]),
    ),
  );
}

class _NoTripCard extends StatelessWidget {
  final VoidCallback onTap;
  const _NoTripCard({required this.onTap});

  @override Widget build(BuildContext ctx) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: (Theme.of(ctx).brightness == Brightness.dark) ? const Color(0xFF1A1F32) : W.brandLight,
        borderRadius: BorderRadius.circular(W.rLg),
        border: Border.all(color: W.brand.withOpacity(0.2), width: 0.5),
      ),
      child: Row(children: [
        Container(
          width: 44, height: 44,
          decoration: BoxDecoration(color: W.brand.withOpacity(0.15), borderRadius: BorderRadius.circular(13)),
          child: const Icon(Icons.add_location_alt_outlined, color: W.brand, size: 22),
        ),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Plan your next trip', style: W.b(14, c: (Theme.of(ctx).brightness == Brightness.dark ? W.darkTx : W.tx), w: FontWeight.w700)),
          Text('Browse destinations and start planning →', style: W.b(11, c: W.txMuted)),
        ])),
      ]),
    ),
  );
}

class _QuickActions extends StatelessWidget {
  final BuildContext ctx;
  final TripProvider tp;
  const _QuickActions({required this.ctx, required this.tp});

  @override Widget build(BuildContext context) {
    final actions = [
      (Icons.auto_fix_high,                    'Auto-gen',      'AI itinerary',  W.ai,     () => Navigator.push(ctx, MaterialPageRoute(builder: (_) => const AiItineraryScreen()))),
      (Icons.backpack_outlined,                'Packing',       'Smart list',    W.brand,  () => Navigator.push(ctx, MaterialPageRoute(builder: (_) => const PackingScreen()))),
      (Icons.receipt_long_outlined,            'Expenses',      'Split costs',   W.teal,   () => Navigator.push(ctx, MaterialPageRoute(builder: (_) => const ExpenseScreen()))),
      (Icons.flight_outlined,                  'Flights',       'My bookings',   W.coral,  () => Navigator.push(ctx, MaterialPageRoute(builder: (_) => const FlightTrackerScreen()))),
      (Icons.verified_user_outlined,           'Wandr Check',   'Visa & docs',   const Color(0xFF7C3AED), () => Navigator.push(ctx, MaterialPageRoute(builder: (_) => const WandrCheckScreen()))),
      (Icons.local_offer_outlined,             'Best Deals',    'Klook vs KKday', W.amber, () => Navigator.push(ctx, MaterialPageRoute(builder: (_) => const DealFinderScreen()))),
    ];
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 3,
      childAspectRatio: 1.05,
      crossAxisSpacing: 8,
      mainAxisSpacing: 8,
      padding: EdgeInsets.zero,
      children: actions.map((a) => GestureDetector(
        onTap: a.$5,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: (Theme.of(context).brightness == Brightness.dark) ? const Color(0xFF1A1F32) : W.bg,
            borderRadius: BorderRadius.circular(W.rMd),
            border: Border.all(color: (Theme.of(context).brightness == Brightness.dark) ? Colors.white.withOpacity(0.06) : W.bdr, width: 0.5),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 32, height: 32,
              decoration: BoxDecoration(
                color: a.$4.withOpacity(0.15),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(a.$1, color: a.$4, size: 16),
            ),
            const Spacer(),
            Text(a.\$2, style: W.b(12, c: (Theme.of(context).brightness == Brightness.dark ? W.darkTx : W.tx), w: FontWeight.w700)),
            Text(a.\$3, style: W.b(9, c: (Theme.of(context).brightness == Brightness.dark ? W.darkTx : W.tx)Muted)),
          ]),
        ),
      )).toList(),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String label;
  final Widget? trailing;
  const _SectionLabel({required this.label, this.trailing});

  @override Widget build(BuildContext ctx) => Row(children: [
    Container(width: 3, height: 14,
      decoration: BoxDecoration(color: W.brand, borderRadius: BorderRadius.circular(2)),
    ),
    const SizedBox(width: 8),
    Text(label, style: W.b(13, c: Colors.white.withOpacity(0.7), w: FontWeight.w600)),
    if (trailing != null) ...[const Spacer(), trailing!],
  ]);
}

class _EmptyChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  const _EmptyChip({required this.label, required this.icon, required this.onTap});

  @override Widget build(BuildContext ctx) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: (Theme.of(ctx).brightness == Brightness.dark) ? const Color(0xFF1A1F32) : W.brandLight,
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: W.brand.withOpacity(0.3), width: 1),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, color: W.brand, size: 14),
        const SizedBox(width: 6),
        Text(label, style: W.b(12, c: W.brand, w: FontWeight.w600)),
      ]),
    ),
  );
}

// ─────────────────────────── PROFILE SHEET ──────────────────────────────────
class _ProfileSheet extends StatelessWidget {
  final TripProvider tp;
  const _ProfileSheet({required this.tp});

  String _fmtDate(String? iso) {
    if (iso == null || iso.isEmpty) return '';
    try {
      final d = DateTime.parse(iso);
      const m = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
      return '${m[d.month-1]} ${d.year}';
    } catch (_) { return ''; }
  }

  @override Widget build(BuildContext ctx) {
    final p = tp.userProfile;
    return Container(
      decoration: BoxDecoration(
        color: (Theme.of(ctx).brightness == Brightness.dark) ? const Color(0xFF14181F) : W.bg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        // Handle
        Center(child: Container(width: 36, height: 4, margin: const EdgeInsets.only(bottom: 20),
          decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), borderRadius: BorderRadius.circular(2)))),

        // Avatar + name
        WUserAvatar(profile: p, sz: 68),
        const SizedBox(height: 12),
        Text(p?.name ?? 'Traveler',
          style: W.h(20, c: Colors.white, w: FontWeight.w800), textAlign: TextAlign.center),
        if (p?.email != null && p!.email!.isNotEmpty) ...[
          const SizedBox(height: 3),
          Text(p.email!, style: W.b(13, c: Colors.white.withOpacity(0.45)), textAlign: TextAlign.center),
        ],
        const SizedBox(height: 10),

        // Plan badge
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
          decoration: BoxDecoration(
            color: tp.isPro ? W.ai.withOpacity(0.15) : W.brand.withOpacity(0.12),
            borderRadius: BorderRadius.circular(100),
            border: Border.all(color: tp.isPro ? W.ai.withOpacity(0.35) : W.brand.withOpacity(0.3), width: 0.5),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(tp.isPro ? Icons.workspace_premium : Icons.person_outline,
              size: 13, color: tp.isPro ? W.ai : W.brand),
            const SizedBox(width: 5),
            Text(tp.isPro ? planLabel(tp.sub?.displayPlan) : 'No plan yet',
              style: W.b(11, c: tp.isPro ? W.ai : W.brand, w: FontWeight.w600)),
          ]),
        ),
        const SizedBox(height: 20),

        // Stats row
        Row(children: [
          _statTile('${tp.visited.length}', 'Countries', Icons.public_outlined),
          const SizedBox(width: 8),
          _statTile('${tp.history.length}', 'Past trips', Icons.history_outlined),
          const SizedBox(width: 8),
          _statTile('${tp.itin.length}', 'Activities', Icons.list_alt_outlined),
        ]),
        const SizedBox(height: 16),

        // Info rows
        _row(Icons.verified_user_outlined, 'Sign-in method',
          p?.provider == 'google' ? 'Google' : 'Email / Password'),
        if (p?.createdAt != null && p!.createdAt.isNotEmpty)
          _row(Icons.calendar_today_outlined, 'Member since', _fmtDate(p.createdAt)),
        const SizedBox(height: 8),

        // Sign out
        GestureDetector(
          onTap: () {
            Navigator.pop(ctx);
            ctx.read<TripProvider>().setUser(null);
          },
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 13),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(W.rMd),
              border: Border.all(color: Colors.white.withOpacity(0.08), width: 0.5),
            ),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Icon(Icons.logout_outlined, size: 16, color: Colors.white54),
              const SizedBox(width: 7),
              Text('Sign out', style: W.b(13, c: Colors.white54, w: FontWeight.w600)),
            ]),
          ),
        ),
      ]),
    );
  }

  Widget _statTile(String val, String lbl, IconData icon) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.04),
        borderRadius: BorderRadius.circular(W.rMd),
        border: Border.all(color: Colors.white.withOpacity(0.07), width: 0.5),
      ),
      child: Column(children: [
        Icon(icon, size: 16, color: Colors.white.withOpacity(0.4)),
        const SizedBox(height: 5),
        Text(val, style: W.h(18, c: Colors.white)),
        Text(lbl, style: W.b(9, c: Colors.white.withOpacity(0.4))),
      ]),
    ),
  );

  Widget _row(IconData icon, String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(children: [
      Container(width: 32, height: 32,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: Colors.white.withOpacity(0.08), width: 0.5),
        ),
        child: Icon(icon, size: 15, color: Colors.white.withOpacity(0.4))),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: W.b(10, c: Colors.white.withOpacity(0.4))),
        Text(value, style: W.b(13, c: Colors.white, w: FontWeight.w600)),
      ])),
    ]),
  );
}

class _CountryDetailSheet extends StatelessWidget {
  final VisitedCountry v;
  final VoidCallback onEdit;
  const _CountryDetailSheet({required this.v, required this.onEdit});

  String _fmt(String? iso) {
    if (iso == null || iso.isEmpty) return '';
    try {
      final d = DateTime.parse(iso);
      const m = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
      return '${m[d.month-1]} ${d.year}';
    } catch (_) { return ''; }
  }

  @override Widget build(BuildContext ctx) => DraggableScrollableSheet(
    expand: false, initialChildSize: 0.55, maxChildSize: 0.85,
    builder: (_, scroll) => ListView(controller: scroll, padding: const EdgeInsets.all(20), children: [
      Center(child: Container(width: 36, height: 4, margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(2)))),
      Row(children: [
        Text(v.flag, style: const TextStyle(fontSize: 40)),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(v.name, style: W.h(22, c: Colors.white)),
          if (_fmt(v.visitedAt).isNotEmpty) Text('Visited ${_fmt(v.visitedAt)}', style: W.b(13, c: Colors.white.withOpacity(0.5))),
        ])),
        GestureDetector(onTap: onEdit, child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: W.brand.withOpacity(0.15),
            borderRadius: BorderRadius.circular(W.rSm),
            border: Border.all(color: W.brand.withOpacity(0.3), width: 0.5),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.edit_outlined, size: 14, color: W.brand),
            const SizedBox(width: 5),
            Text('Edit', style: W.b(12, c: W.brand, w: FontWeight.w600)),
          ]),
        )),
      ]),
      const SizedBox(height: 16),
      Row(children: [
        Expanded(child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: W.brand.withOpacity(0.1), borderRadius: BorderRadius.circular(W.rMd),
            border: Border.all(color: W.brand.withOpacity(0.2), width: 0.5)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Nights', style: W.b(10, c: Colors.white.withOpacity(0.5))),
            const SizedBox(height: 4),
            Text(v.nights != null ? '${v.nights}' : '—', style: W.h(20, c: Colors.white)),
          ]),
        )),
        const SizedBox(width: 8),
        Expanded(child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: W.teal.withOpacity(0.1), borderRadius: BorderRadius.circular(W.rMd),
            border: Border.all(color: W.teal.withOpacity(0.2), width: 0.5)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Spent', style: W.b(10, c: Colors.white.withOpacity(0.5))),
            const SizedBox(height: 4),
            Text(v.totalSpent != null && v.totalSpent! > 0 ? '₱${v.totalSpent!.toStringAsFixed(0)}' : '—', style: W.h(20, c: Colors.white)),
          ]),
        )),
      ]),
      if (v.notes != null && v.notes!.isNotEmpty) ...[
        const SizedBox(height: 14),
        Text('Notes', style: W.b(12, c: Colors.white.withOpacity(0.5))),
        const SizedBox(height: 6),
        Text(v.notes!, style: W.b(13, c: Colors.white)),
      ],
      const SizedBox(height: 20),
      GestureDetector(onTap: onEdit, child: Container(
        width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 13),
        decoration: BoxDecoration(color: W.brand, borderRadius: BorderRadius.circular(W.rMd)),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Icon(Icons.edit_outlined, color: Colors.white, size: 16),
          const SizedBox(width: 7),
          Text('Update trip details', style: W.b(13, c: Colors.white, w: FontWeight.w600)),
        ]),
      )),
    ]),
  );
}


// ─────────────────────────── TRAVEL TIPS CARD ────────────────────────────────
class _TravelTipsCard extends StatefulWidget {
  @override State<_TravelTipsCard> createState() => _TTCS();
}
class _TTCS extends State<_TravelTipsCard> {
  static const _tips = [
    ('💳', 'Always carry a small amount of local cash — many local markets and transport options are cash-only.'),
    ('📋', 'Register on eTravel (etravel.gov.ph) before every international departure from the Philippines.'),
    ('📸', 'Photograph all your documents and email them to yourself before the trip.'),
    ('🔋', 'Pack a power bank — airports and long bus rides can leave your phone dead at the worst time.'),
    ('💊', 'Bring a basic medical kit: paracetamol, antidiarrheal, antihistamine, and bandages.'),
    ('🌐', 'Buy a local SIM at the airport on arrival — it is almost always cheaper than roaming.'),
    ('🎒', 'Roll your clothes instead of folding them — saves 30% more space in your bag.'),
    ('🏧', 'Inform your bank before traveling internationally to avoid your card being blocked.'),
    ('⛽', 'When renting a motorcycle, always check the fuel level and tire condition before leaving.'),
    ('🤝', 'Learn 3–5 local words (hello, thank you, excuse me) — locals always appreciate the effort.'),
  ];
  int _idx = 0;
  @override Widget build(BuildContext ctx) => GestureDetector(
    onTap: () => setState(() => _idx = (_idx + 1) % _tips.length),
    child: Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: W.amberLight,
        borderRadius: BorderRadius.circular(W.rLg),
        border: Border.all(color: W.amber.withOpacity(0.3), width: 0.5),
      ),
      child: Column(children: [
        Row(children: [
          Text(_tips[_idx].$1, style: const TextStyle(fontSize: 22)),
          const SizedBox(width: 10),
          Expanded(child: Text(_tips[_idx].$2, style: W.b(12, c: W.tx))),
        ]),
        const SizedBox(height: 8),
        Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          Text('Tap for next tip', style: W.b(10, c: W.amber)),
          const SizedBox(width: 4),
          const Icon(Icons.arrow_forward_ios, size: 10, color: W.amber),
          const SizedBox(width: 6),
          Text('${_idx + 1}/${_tips.length}', style: W.b(10, c: W.amber)),
        ]),
      ]),
    ),
  );
}

// ─────────────────────────── COUNTRY CAROUSEL ──────────────────────────────
class _CountryCarousel extends StatefulWidget {
  final List<VisitedCountry> visited;
  final VoidCallback onAdd;
  const _CountryCarousel({required this.visited, required this.onAdd});
  @override State<_CountryCarousel> createState() => _CCS();
}
class _CCS extends State<_CountryCarousel> {
  @override void dispose() { super.dispose(); }

  String _fmt(String? iso) {
    if (iso == null || iso.isEmpty) return '';
    try {
      final d = DateTime.parse(iso);
      const m = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
      return '${m[d.month-1]} ${d.year}';
    } catch (_) { return ''; }
  }

  // Country color by region/continent derived from the country code
  Color _countryColor(String code) {
    const sea  = Color(0xFF1B7FD4); // Southeast Asia — ocean blue
    const eas  = Color(0xFFE05C2A); // East Asia — terracotta
    const eur  = Color(0xFF2D6CA5); // Europe — slate blue
    const afr  = Color(0xFFC4882F); // Africa — amber earth
    const ame  = Color(0xFF2A9E6A); // Americas — green
    const oce  = Color(0xFF1A9BAE); // Oceania — teal
    const mid  = Color(0xFFB5601A); // Middle East — sand orange
    const sa   = Color(0xFF7B3FA0); // South Asia — purple

    const Map<String, Color> map = {
      // Southeast Asia
      'PH': sea, 'SG': sea, 'TH': sea, 'VN': sea, 'MY': sea, 'ID': sea,
      'MM': sea, 'KH': sea, 'LA': sea, 'BN': sea, 'TL': sea,
      // East Asia
      'JP': eas, 'KR': eas, 'CN': eas, 'TW': eas, 'HK': eas, 'MO': eas,
      'MN': eas,
      // Europe
      'GB': eur, 'FR': eur, 'DE': eur, 'IT': eur, 'ES': eur, 'PT': eur,
      'NL': eur, 'CH': eur, 'AT': eur, 'BE': eur, 'SE': eur, 'NO': eur,
      'DK': eur, 'FI': eur, 'PL': eur, 'CZ': eur, 'GR': eur, 'RU': eur,
      'UA': eur, 'HR': eur, 'HU': eur, 'RO': eur,
      // Middle East / Gulf
      'AE': mid, 'SA': mid, 'QA': mid, 'KW': mid, 'BH': mid, 'OM': mid,
      'TR': mid, 'IL': mid, 'JO': mid, 'LB': mid,
      // South Asia
      'IN': sa, 'PK': sa, 'BD': sa, 'LK': sa, 'NP': sa, 'BT': sa, 'MV': sa,
      // Oceania
      'AU': oce, 'NZ': oce, 'FJ': oce, 'PG': oce, 'WS': oce,
      // Americas
      'US': ame, 'CA': ame, 'MX': ame, 'BR': ame, 'AR': ame, 'CO': ame,
      'CL': ame, 'PE': ame, 'VE': ame, 'EC': ame, 'BO': ame, 'UY': ame,
      // Africa
      'ZA': afr, 'KE': afr, 'NG': afr, 'EG': afr, 'GH': afr, 'TZ': afr,
      'MA': afr, 'ET': afr, 'UG': afr, 'MZ': afr, 'CI': afr,
    };
    return map[code.toUpperCase()] ?? const Color(0xFF6B7280);
  }

  void _showCountryDetail(BuildContext ctx, VisitedCountry v) {
    final parentCtx = ctx; // capture before any pops
    showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      backgroundColor: W.bg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        maxChildSize: 0.9,
        builder: (_, scroll) => ListView(
          controller: scroll,
          padding: const EdgeInsets.all(20),
          children: [
            Center(child: Container(
              width: 36, height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(color: W.bdrMid, borderRadius: BorderRadius.circular(2)),
            )),
            // Header
            Row(children: [
              Text(v.flag, style: const TextStyle(fontSize: 40)),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(v.name, style: W.h(22)),
                if (_fmt(v.visitedAt).isNotEmpty)
                  Text('Visited ${_fmt(v.visitedAt)}', style: W.b(13, c: W.txMuted)),
              ])),
              // Edit button
              GestureDetector(
                onTap: () {
                  Navigator.pop(ctx);
                  _showEditCountrySheet(parentCtx, v);
                },
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.edit_outlined, size: 14, color: W.brand),
                    const SizedBox(width: 5),
                    Text('Edit', style: W.b(12, c: W.brand, w: FontWeight.w600)),
                  ]),
                ),
              ),
            ]),
            const SizedBox(height: 16),
            // Stats row
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: W.brandLight,
                borderRadius: BorderRadius.circular(W.rMd),
              ),
              child: Row(children: [
                Expanded(child: _stat(
                  Icons.nights_stay_outlined, 'Nights stayed',
                  v.nights != null ? '${v.nights} nights' : '—', W.brand)),
                Container(width: 1, height: 40, color: W.brandBorder),
                Expanded(child: _stat(
                  Icons.account_balance_wallet_outlined, 'Total spent',
                  v.totalSpent != null && v.totalSpent! > 0
                    ? '₱${v.totalSpent!.toStringAsFixed(0)}'
                    : '—', W.brand)),
              ]),
            ),
            const SizedBox(height: 12),
            // Notes
            if (v.notes != null && v.notes!.isNotEmpty) ...[
              WSecHdr(title: 'My notes', icon: Icons.notes_outlined),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: W.surface,
                  borderRadius: BorderRadius.circular(W.rMd),
                  border: Border.all(color: W.bdr, width: 0.5),
                ),
                child: Text(v.notes!, style: W.b(13), maxLines: 10),
              ),
              const SizedBox(height: 12),
            ],
            // Trip summary
            WSecHdr(title: 'Trip summary', icon: Icons.photo_album_outlined),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: W.surface,
                borderRadius: BorderRadius.circular(W.rMd),
                border: Border.all(color: W.bdr, width: 0.5),
              ),
              child: Column(children: [
                _tripRow(Icons.flight_takeoff_outlined, 'Visited', _fmt(v.visitedAt)),
                _tripRow(Icons.nights_stay_outlined, 'Duration',
                  v.nights != null ? '${v.nights} nights' : 'Not recorded'),
                _tripRow(Icons.monetization_on_outlined, 'Total budget',
                  v.totalSpent != null ? '₱${v.totalSpent!.toStringAsFixed(0)}' : 'Not recorded'),
              ]),
            ),
            const SizedBox(height: 12),
            // Edit CTA
            GestureDetector(
              onTap: () {
                Navigator.pop(ctx);
                _showEditCountrySheet(parentCtx, v);
              },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: W.brand,
                  borderRadius: BorderRadius.circular(W.rMd),
                ),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Icon(Icons.edit_outlined, color: Colors.white, size: 16),
                  const SizedBox(width: 7),
                  Text('Update trip details', style: W.b(13, c: Colors.white, w: FontWeight.w600)),
                ]),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  void _showEditCountrySheet(BuildContext ctx, VisitedCountry v) {
    final tp = ctx.read<TripProvider>();
    showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      backgroundColor: W.bg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (bctx) => _EditCountrySheet(tp: tp, visited: v),
    );
  }

  Widget _stat(IconData icon, String label, String value, Color color) =>
    Column(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 18, color: color),
      const SizedBox(height: 4),
      Text(value, style: W.h(16, c: color)),
      Text(label, style: W.b(10, c: color.withOpacity(0.8))),
    ]);

  Widget _tripRow(IconData icon, String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(children: [
      Icon(icon, size: 14, color: W.txMuted),
      const SizedBox(width: 8),
      Expanded(child: Text(label, style: W.b(12, c: W.txMuted))),
      Text(value, style: W.b(12, w: FontWeight.w600)),
    ]),
  );

  @override Widget build(BuildContext ctx) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
        ...widget.visited.map((v) {
          final color = _countryColor(v.code);
          return GestureDetector(
            onTap: () => _showCountryDetail(ctx, v),
            child: Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
              decoration: BoxDecoration(
                color: color.withOpacity(0.10),
                borderRadius: BorderRadius.circular(100),
                border: Border.all(color: color.withOpacity(0.32), width: 1),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Text(v.flag, style: const TextStyle(fontSize: 14)),
                const SizedBox(width: 6),
                Text(
                  v.name.length > 14 ? v.name.split(' ').first : v.name,
                  style: W.b(12, c: color, w: FontWeight.w600),
                ),
                if (_fmt(v.visitedAt).isNotEmpty) ...[
                  const SizedBox(width: 5),
                  Text(_fmt(v.visitedAt), style: W.b(10, c: color.withOpacity(0.65))),
                ],
              ]),
            ),
          );
        }),
        GestureDetector(
          onTap: widget.onAdd,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: W.brandLight,
              borderRadius: BorderRadius.circular(100),
              border: Border.all(color: W.brand.withOpacity(0.25), width: 1),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.add, size: 13, color: W.brand),
              const SizedBox(width: 4),
              Text('Add', style: W.b(12, c: W.brand, w: FontWeight.w600)),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _AddCountrySheet extends StatefulWidget {
  final TripProvider tp;
  const _AddCountrySheet({required this.tp});
  @override State<_AddCountrySheet> createState() => _ACS();
}
class _ACS extends State<_AddCountrySheet> {
  String _q = '';
  @override Widget build(BuildContext ctx) {
    final filtered = kAllCountries.where((c) => c.name.toLowerCase().contains(_q.toLowerCase()) && !widget.tp.hasVisited(c.code)).toList();
    return SizedBox(height: MediaQuery.of(ctx).size.height * 0.75, child: Column(children: [
      const SizedBox(height: 4), Container(width: 36, height: 4, decoration: BoxDecoration(color: W.bdrMid, borderRadius: BorderRadius.circular(2))),
      Padding(padding: const EdgeInsets.fromLTRB(16, 14, 16, 8), child: Row(children: [Text('Add country visited', style: W.h(16)), const Spacer(), GestureDetector(onTap: () => Navigator.pop(ctx), child: const Icon(Icons.close, color: W.txMuted))])),
      Padding(padding: const EdgeInsets.symmetric(horizontal: 14), child: TextField(onChanged: (v) => setState(() => _q = v), style: W.b(13), decoration: InputDecoration(hintText: 'Search country...', hintStyle: W.b(13, c: W.txHint), prefixIcon: const Icon(Icons.search, size: 18), filled: true, fillColor: W.surface))),
      const SizedBox(height: 6),
      Expanded(child: ListView.builder(padding: const EdgeInsets.symmetric(horizontal: 14), itemCount: filtered.length, itemBuilder: (ctx, i) {
        final c = filtered[i];
        return ListTile(contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2), leading: Text(c.flag, style: const TextStyle(fontSize: 26)), title: Text(c.name, style: W.b(13)), trailing: const Icon(Icons.add_circle_outline, color: W.brand, size: 20),
          onTap: () { widget.tp.addVisited(c.name, c.flag, c.code); Navigator.pop(ctx); _showCelebration(context); });
      })),
    ]));
  }

  void _showCelebration(BuildContext ctx) {
    ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(backgroundColor: W.teal, behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(W.rMd)), content: Row(children: [const Text('🎉', style: TextStyle(fontSize: 20)), const SizedBox(width: 8), Expanded(child: Text('New country added! Your passport is growing!', style: W.b(13, c: Colors.white)))])));
  }
}

// ─────────────────────────── EDIT COUNTRY SHEET ──────────────────────────────
class _EditCountrySheet extends StatefulWidget {
  final TripProvider tp;
  final VisitedCountry visited;
  const _EditCountrySheet({required this.tp, required this.visited});
  @override State<_EditCountrySheet> createState() => _ECS();
}
class _ECS extends State<_EditCountrySheet> {
  late final TextEditingController _notesCtrl;
  late final TextEditingController _spentCtrl;
  late final TextEditingController _nightsCtrl;
  String? _visitedAt;
  bool _saving = false;

  @override void initState() {
    super.initState();
    _notesCtrl  = TextEditingController(text: widget.visited.notes ?? '');
    _spentCtrl  = TextEditingController(text: widget.visited.totalSpent != null && widget.visited.totalSpent! > 0 ? widget.visited.totalSpent!.toStringAsFixed(0) : '');
    _nightsCtrl = TextEditingController(text: widget.visited.nights != null ? widget.visited.nights.toString() : '');
    _visitedAt  = widget.visited.visitedAt;
  }
  @override void dispose() {
    _notesCtrl.dispose(); _spentCtrl.dispose(); _nightsCtrl.dispose();
    super.dispose();
  }

  String _fmt(String? iso) {
    if (iso == null || iso.isEmpty) return 'Not set';
    try {
      final d = DateTime.parse(iso);
      const m = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
      return '${m[d.month-1]} ${d.year}';
    } catch (_) { return iso; }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    if (widget.visited.id == null) { Navigator.pop(context); return; }
    try {
      final tp = context.read<TripProvider>();
      await tp.updateVisited(
        widget.visited.id!,
        visitedAt:  _visitedAt,
        notes:      _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
        totalSpent: double.tryParse(_spentCtrl.text),
        nights:     int.tryParse(_nightsCtrl.text),
      );
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          backgroundColor: W.teal,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(W.rMd)),
          content: Row(children: [
            const Icon(Icons.check_circle_outline, color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Text('${widget.visited.name} updated!', style: W.b(13, c: Colors.white)),
          ]),
        ));
      }
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          backgroundColor: W.danger,
          content: Text('Error saving: $e', style: W.b(13, c: Colors.white)),
        ));
      }
    }
  }

  @override Widget build(BuildContext ctx) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Handle
        Center(child: Container(width: 36, height: 4, margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(color: W.bdrMid, borderRadius: BorderRadius.circular(2)))),
        // Header
        Row(children: [
          Text(widget.visited.flag, style: const TextStyle(fontSize: 32)),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Edit trip details', style: W.h(18)),
            Text(widget.visited.name, style: W.b(13, c: W.txMuted)),
          ])),
          GestureDetector(onTap: () => Navigator.pop(ctx), child: const Icon(Icons.close, color: W.txMuted)),
        ]),
        const SizedBox(height: 20),

        // Visit date
        Text('When did you visit?', style: W.b(12, c: W.txMuted, w: FontWeight.w600)),
        const SizedBox(height: 6),
        GestureDetector(
          onTap: () async {
            final dt = await showDatePicker(
              context: ctx,
              initialDate: _visitedAt != null ? (DateTime.tryParse(_visitedAt!) ?? DateTime.now()) : DateTime.now(),
              firstDate: DateTime(2000),
              lastDate: DateTime.now(),
            );
            if (dt != null) setState(() => _visitedAt = dt.toIso8601String().split('T').first);
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: W.surface,
              borderRadius: BorderRadius.circular(W.rSm),
              border: Border.all(color: W.bdr, width: 0.5),
            ),
            child: Row(children: [
              const Icon(Icons.calendar_today_outlined, size: 16, color: W.txMuted),
              const SizedBox(width: 8),
              Expanded(child: Text(_fmt(_visitedAt), style: W.b(13))),
              const Icon(Icons.chevron_right, size: 16, color: W.txMuted),
            ]),
          ),
        ),
        const SizedBox(height: 14),

        // Nights
        Text('How many nights did you stay?', style: W.b(12, c: W.txMuted, w: FontWeight.w600)),
        const SizedBox(height: 6),
        TextField(
          controller: _nightsCtrl,
          keyboardType: TextInputType.number,
          style: W.b(13),
          decoration: InputDecoration(
            hintText: 'e.g. 5',
            hintStyle: W.b(13, c: W.txHint),
            prefixIcon: const Icon(Icons.nights_stay_outlined, size: 18),
            suffixText: 'nights',
          ),
        ),
        const SizedBox(height: 14),

        // Total spent
        Text('How much did you spend? (PHP)', style: W.b(12, c: W.txMuted, w: FontWeight.w600)),
        const SizedBox(height: 6),
        TextField(
          controller: _spentCtrl,
          keyboardType: TextInputType.number,
          style: W.b(13),
          decoration: InputDecoration(
            hintText: 'e.g. 25000',
            hintStyle: W.b(13, c: W.txHint),
            prefixText: '₱ ',
            prefixIcon: const Icon(Icons.account_balance_wallet_outlined, size: 18),
          ),
        ),
        const SizedBox(height: 14),

        // Notes
        Text('Trip notes (optional)', style: W.b(12, c: W.txMuted, w: FontWeight.w600)),
        const SizedBox(height: 6),
        TextField(
          controller: _notesCtrl,
          style: W.b(13),
          maxLines: 3,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            hintText: 'Memories, highlights, tips for next time…',
            hintStyle: W.b(13, c: W.txHint),
          ),
        ),
        const SizedBox(height: 20),

        // Save button
        GestureDetector(
          onTap: _saving ? null : _save,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              color: _saving ? W.txMuted : W.brand,
              borderRadius: BorderRadius.circular(W.rMd),
            ),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              if (_saving) ...[
                const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
                const SizedBox(width: 8),
              ] else
                const Icon(Icons.check, color: Colors.white, size: 18),
              const SizedBox(width: 8),
              Text(_saving ? 'Saving…' : 'Save trip details', style: W.b(14, c: Colors.white, w: FontWeight.w700)),
            ]),
          ),
        ),
      ]),
    ),
  );
}

// ─────────────────────────── BUDGET ───────────────────────────
class BudgetScreen extends StatefulWidget {
  const BudgetScreen({super.key});
  @override State<BudgetScreen> createState() => _BudgetS();
}
class _BudgetS extends State<BudgetScreen> {
  final _accomCtrl  = TextEditingController();
  final _transCtrl  = TextEditingController();
  final _foodCtrl   = TextEditingController();
  final _flightCtrl = TextEditingController();
  @override void dispose() { _accomCtrl.dispose(); _transCtrl.dispose(); _foodCtrl.dispose(); _flightCtrl.dispose(); super.dispose(); }
  @override Widget build(BuildContext ctx) {
    final tp = ctx.watch<TripProvider>();
    final d = tp.dest;
    final b = tp.budget;
    return Scaffold(
      backgroundColor: W.surface,
      appBar: AppBar(backgroundColor: W.brand, title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Budget planner', style: W.h(16, c: Colors.white)), if (d != null) Text('${d.name} · ${tp.trip?.nights ?? 5} nights', style: W.b(11, c: Colors.white.withOpacity(0.8)))])),
      body: b == null ? WEmpty(emoji: '💰', title: 'Select a destination', sub: 'Go to Plan tab to choose a destination') : ListView(padding: const EdgeInsets.all(14), children: [
        Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: W.brand, borderRadius: BorderRadius.circular(W.rLg)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(b.flights > 0 ? 'Grand total (incl. flights)' : b.total > 0 ? 'Trip total (excl. flights)' : 'Your trip budget', style: W.b(11, c: Colors.white.withOpacity(0.75))),
          Text(b.total == 0 && b.flights == 0 ? '₱0' : '₱${(b.flights > 0 ? b.grandTotal : b.total).toStringAsFixed(0)}', style: W.h(32, c: Colors.white)),
          if (b.flights > 0)
            Container(
              margin: const EdgeInsets.only(top: 6),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(color: Colors.white.withOpacity(0.18), borderRadius: BorderRadius.circular(W.rSm)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.flight_takeoff_outlined, size: 12, color: Colors.white),
                const SizedBox(width: 5),
                Text('Flights ₱${b.flights.toStringAsFixed(0)}  +  Trip ₱${b.total.toStringAsFixed(0)}', style: W.b(11, c: Colors.white)),
              ]),
            )
          else if (b.total == 0)
            Text('Add activities or fill in amounts below to build your budget', style: W.b(10, c: Colors.white.withOpacity(0.65)))
          else
            Text('Add flight cost below to see grand total', style: W.b(10, c: Colors.white.withOpacity(0.65))),
        ])),
        const SizedBox(height: 12),
        GridView.count(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), crossAxisCount: 2, childAspectRatio: 2.2, crossAxisSpacing: 8, mainAxisSpacing: 8, padding: EdgeInsets.zero, children: [
          WStatCard(label: 'Activities', value: b.acts > 0 ? '₱${b.acts.toStringAsFixed(0)}' : 'Add activities', vc: W.brand, icon: Icons.local_activity_outlined),
          WStatCard(label: 'Accommodation', value: b.accom > 0 ? '₱${b.accom.toStringAsFixed(0)}' : 'Not set', vc: W.teal, icon: Icons.hotel_outlined),
          WStatCard(label: 'Transport', value: b.transport > 0 ? '₱${b.transport.toStringAsFixed(0)}' : 'Not set', vc: W.coral, icon: Icons.directions_transit_outlined),
          WStatCard(label: 'Food & dining', value: b.food > 0 ? '₱${b.food.toStringAsFixed(0)}' : 'Not set', vc: W.ai, icon: Icons.restaurant_outlined),
        ]),
        const SizedBox(height: 12),
        WSecHdr(title: 'Customize budget', icon: Icons.tune),
        WCard(child: Column(children: [
          // ── Flight cost section ──────────────────────────────────────────
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: b.flights > 0 ? W.tealLight : W.surface,
              borderRadius: BorderRadius.circular(W.rMd),
              border: Border.all(
                color: b.flights > 0 ? W.tealBorder : W.bdr,
                width: b.flights > 0 ? 1.5 : 0.5,
              ),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              // Header row
              Padding(
                padding: const EdgeInsets.fromLTRB(13, 12, 13, 10),
                child: Row(children: [
                  Container(
                    width: 34, height: 34,
                    decoration: BoxDecoration(
                      color: b.flights > 0 ? W.teal : W.surface,
                      shape: BoxShape.circle,
                      border: Border.all(color: b.flights > 0 ? W.teal : W.bdr, width: 0.5),
                    ),
                    child: Icon(Icons.flight_takeoff_outlined, size: 16,
                      color: b.flights > 0 ? Colors.white : W.txMuted),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Flight / plane ticket', style: W.b(13, w: FontWeight.w700)),
                    Text(
                      b.flights > 0
                        ? '₱${b.flights.toStringAsFixed(0)} · included in grand total'
                        : 'Not yet added · excluded from total',
                      style: W.b(11, c: b.flights > 0 ? W.teal : W.txMuted),
                    ),
                  ])),
                  if (b.flights > 0)
                    const Icon(Icons.check_circle, color: W.teal, size: 18),
                ]),
              ),

              // Divider
              Container(height: 0.5, color: b.flights > 0 ? W.tealBorder : W.bdr),

              // Manual entry row
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Enter roundtrip cost for all passengers:', style: W.b(11, c: W.txMuted)),
                  const SizedBox(height: 8),
                  Row(children: [
                    Expanded(child: TextField(
                      controller: _flightCtrl,
                      keyboardType: TextInputType.number,
                      style: W.b(13),
                      decoration: InputDecoration(
                        hintText: 'e.g. 8500',
                        hintStyle: W.b(13, c: W.txHint),
                        prefixText: '₱ ',
                        filled: true,
                        fillColor: W.bg,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                    )),
                    const SizedBox(width: 7),
                    GestureDetector(
                      onTap: () {
                        final v = double.tryParse(_flightCtrl.text);
                        tp.setCustomFlights(v);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: W.teal,
                          borderRadius: BorderRadius.circular(W.rSm),
                        ),
                        child: Text('Save', style: W.b(12, c: Colors.white, w: FontWeight.w700)),
                      ),
                    ),
                    if (b.flights > 0) ...[
                      const SizedBox(width: 5),
                      GestureDetector(
                        onTap: () { _flightCtrl.clear(); tp.setCustomFlights(null); },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                          decoration: BoxDecoration(
                            border: Border.all(color: W.bdr, width: 0.5),
                            borderRadius: BorderRadius.circular(W.rSm),
                          ),
                          child: Text('Clear', style: W.b(12, c: W.txMuted)),
                        ),
                      ),
                    ],
                  ]),
                ]),
              ),

              // Divider + My Flights link
              Container(height: 0.5, color: b.flights > 0 ? W.tealBorder : W.bdr),
              GestureDetector(
                onTap: () => Navigator.push(ctx,
                  MaterialPageRoute(builder: (_) => const FlightTrackerScreen())),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
                  decoration: BoxDecoration(
                    color: b.flights > 0 ? W.teal.withOpacity(0.07) : W.brandLight,
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(W.rMd)),
                  ),
                  child: Row(children: [
                    Icon(Icons.airplane_ticket_outlined, size: 15,
                      color: b.flights > 0 ? W.teal : W.brand),
                    const SizedBox(width: 8),
                    Expanded(child: Text(
                      b.flights > 0
                        ? 'View in My Flights · manage flight details'
                        : 'Log your flight in My Flights tracker →',
                      style: W.b(12, c: b.flights > 0 ? W.teal : W.brand),
                    )),
                    Icon(Icons.chevron_right, size: 16,
                      color: b.flights > 0 ? W.teal : W.brand),
                  ]),
                ),
              ),
            ]),
          ),
          _budgetRow(ctx, tp, 'Accommodation cost / night', 'e.g. 1500', _accomCtrl, (v) => tp.setCustomAccom(v)),
          const SizedBox(height: 12),
          _budgetRow(ctx, tp, 'Transport cost / day', 'e.g. 300 (auto-fills from activities)', _transCtrl, (v) => tp.setCustomTransport(v)),
          const SizedBox(height: 12),
          _budgetRow(ctx, tp, 'Food budget / day', 'e.g. 500', _foodCtrl, (v) => tp.setCustomFood(v)),
        ])),
        const SizedBox(height: 4),
        WSecHdr(title: 'My hotel', icon: Icons.hotel_outlined, trailing: GestureDetector(onTap: () => _addHotel(ctx, tp), child: Row(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.add, size: 16, color: W.brand), Text('Add', style: W.b(12, c: W.brand))]))),
        if (tp.hotels.isEmpty) Container(padding: const EdgeInsets.all(14), decoration: wCard(), child: WEmpty(emoji: '🏨', title: 'No hotel added', sub: 'Add your accommodation details'))
        else ...tp.hotels.map((h) => _hotelCard(ctx, tp, h)),
        WBtn(label: 'Add hotel / accommodation', icon: Icons.add, outline: true, onTap: () => _addHotel(ctx, tp)),
        const SizedBox(height: 8),
        if (b.flights == 0) Container(padding: const EdgeInsets.all(11), decoration: BoxDecoration(color: W.amberLight, borderRadius: BorderRadius.circular(W.rMd), border: Border.all(color: W.amber.withOpacity(0.4), width: 0.5)), child: Row(children: [const Icon(Icons.flight_takeoff_outlined, size: 15, color: W.amber), const SizedBox(width: 8), Expanded(child: Text('Tap the flight field above to add your plane ticket cost', style: W.b(12, c: W.amber)))])),
        if (b.flights > 0) Container(padding: const EdgeInsets.all(11), decoration: BoxDecoration(color: W.tealLight, borderRadius: BorderRadius.circular(W.rMd), border: Border.all(color: W.tealBorder, width: 0.5)), child: Row(children: [const Icon(Icons.check_circle_outline, size: 15, color: W.teal), const SizedBox(width: 8), Expanded(child: Text('Flights included · Trip only: ₱${b.total.toStringAsFixed(0)}', style: W.b(12, c: W.teal)))])),
        const SizedBox(height: 80),
      ]),
    );
  }

  Widget _budgetRow(BuildContext ctx, TripProvider tp, String label, String hint, TextEditingController ctrl, void Function(double?) onSave) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: W.b(11, c: W.txMuted)), const SizedBox(height: 5),
      Row(children: [
        Expanded(child: TextField(controller: ctrl, keyboardType: TextInputType.number, style: W.b(13), decoration: InputDecoration(hintText: hint, hintStyle: W.b(13, c: W.txHint), prefixText: '₱ '))),
        const SizedBox(width: 7),
        GestureDetector(onTap: () { final v = double.tryParse(ctrl.text); onSave(v); }, child: Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9), decoration: BoxDecoration(color: W.brand, borderRadius: BorderRadius.circular(W.rSm)), child: Text('Save', style: W.b(12, c: Colors.white, w: FontWeight.w600)))),
        const SizedBox(width: 5),
        GestureDetector(onTap: () { ctrl.clear(); onSave(null); }, child: Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9), decoration: BoxDecoration(border: Border.all(color: W.bdr, width: 0.5), borderRadius: BorderRadius.circular(W.rSm)), child: Text('Reset', style: W.b(12, c: W.txMuted)))),
      ]),
    ]);
  }

  Widget _hotelCard(BuildContext ctx, TripProvider tp, HotelEntry h) => WCard(child: Row(children: [
    Container(width: 40, height: 40, decoration: BoxDecoration(color: W.brandLight, borderRadius: BorderRadius.circular(W.rSm)), child: const Icon(Icons.hotel_outlined, color: W.brand, size: 20)),
    const SizedBox(width: 10),
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(h.name, style: W.b(13, w: FontWeight.w600)), Text('${h.location ?? 'Location not set'} · ${h.stars}', style: W.b(11, c: W.txMuted))])),
    Column(crossAxisAlignment: CrossAxisAlignment.end, children: [Text('₱${h.pricePerNight.toStringAsFixed(0)}', style: W.h(14, c: W.brand)), Text('/night', style: W.b(10, c: W.txMuted))]),
    const SizedBox(width: 6),
    if (h.id != null) GestureDetector(onTap: () => tp.delHotel(h.id!), child: const Icon(Icons.close, size: 16, color: W.txMuted)),
  ]));

  void _addHotel(BuildContext ctx, TripProvider tp) {
    final nameCtrl = TextEditingController(); final locCtrl = TextEditingController(); final priceCtrl = TextEditingController(); String stars = '3 stars';
    showModalBottomSheet(context: ctx, isScrollControlled: true, backgroundColor: W.bg, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (bctx) => StatefulBuilder(builder: (bctx, setS) => Padding(padding: EdgeInsets.only(bottom: MediaQuery.of(bctx).viewInsets.bottom),
        child: SingleChildScrollView(padding: const EdgeInsets.all(20), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [Text('Add hotel', style: W.h(17)), const Spacer(), GestureDetector(onTap: () => Navigator.pop(bctx), child: const Icon(Icons.close, color: W.txMuted))]),
          const SizedBox(height: 14),
          TextField(controller: nameCtrl, style: W.b(13), decoration: InputDecoration(labelText: 'Hotel / resort name', labelStyle: W.b(13, c: W.txMuted))),
          const SizedBox(height: 10),
          TextField(controller: locCtrl, style: W.b(13), decoration: InputDecoration(labelText: 'Location / address', labelStyle: W.b(13, c: W.txMuted))),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(value: stars, items: ['1 star', '2 stars', '3 stars', '4 stars', '5 stars'].map((s) => DropdownMenuItem(value: s, child: Text(s, style: W.b(13)))).toList(), onChanged: (v) => setS(() => stars = v ?? stars), decoration: InputDecoration(labelText: 'Star rating', labelStyle: W.b(13, c: W.txMuted))),
          const SizedBox(height: 10),
          TextField(controller: priceCtrl, keyboardType: TextInputType.number, style: W.b(13), decoration: InputDecoration(labelText: 'Price per night (PHP)', labelStyle: W.b(13, c: W.txMuted))),
          const SizedBox(height: 16),
          WBtn(label: 'Save hotel', icon: Icons.check, onTap: () {
            if (nameCtrl.text.trim().isEmpty) return;
            tp.addHotel(HotelEntry(tripId: tp.trip?.id, name: nameCtrl.text.trim(), location: locCtrl.text.trim().isEmpty ? null : locCtrl.text.trim(), stars: stars, pricePerNight: double.tryParse(priceCtrl.text) ?? 0));
            Navigator.pop(bctx);
          }),
        ])))));
  }
}

// ─────────────────────────── DOCS ───────────────────────────
class DocsScreen extends StatelessWidget {
  const DocsScreen({super.key});
  @override Widget build(BuildContext ctx) {
    final tp = ctx.watch<TripProvider>();
    final done = tp.checksDone; final total = tp.checks.length;
    final pct = total > 0 ? done / total : 0.0;
    return Scaffold(
      backgroundColor: W.surface,
      appBar: AppBar(backgroundColor: W.brand, title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Documents', style: W.h(16, c: Colors.white)), Text('Requirements & travel files', style: W.b(11, c: Colors.white.withOpacity(0.8)))])),
      body: ListView(padding: const EdgeInsets.all(14), children: [
        WCard(child: Column(children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text('Requirements completed', style: W.b(13, w: FontWeight.w600)), Text('$done/$total', style: W.h(14, c: W.brand))]),
          const SizedBox(height: 7),
          ClipRRect(borderRadius: BorderRadius.circular(3), child: LinearProgressIndicator(value: pct, backgroundColor: W.surface, color: W.brand, minHeight: 6)),
          const SizedBox(height: 6),
          Text(pct == 1.0 ? "All requirements complete — you're good to go! ✈️" : '$done of $total items complete', style: W.b(11, c: W.txMuted)),
        ])),
        const SizedBox(height: 4),
        WSecHdr(title: 'Travel checklist', icon: Icons.checklist_outlined),
        WCard(child: Column(children: tp.checks.where((c) => c.id != null).toList().asMap().entries.map((e) => CheckTile(item: e.value, onToggle: (v) => tp.toggleCheck(e.value.id!, v), onDelete: () => tp.delCheck(e.value.id!))).toList())),
        _AddCheckRow(onAdd: (v) => tp.addCheck(v)),
        const SizedBox(height: 14),
        WSecHdr(title: 'Travel documents', icon: Icons.upload_file_outlined, trailing: GestureDetector(onTap: () => _upload(ctx, tp), child: Row(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.upload_outlined, size: 15, color: W.brand), Text(' Upload', style: W.b(12, c: W.brand))]))),
        WBtn(label: 'Upload document (passport, visa, etc.)', icon: Icons.file_upload_outlined, outline: true, onTap: () => _upload(ctx, tp)),
        if (tp.docs.isEmpty) WEmpty(emoji: '📁', title: 'No documents uploaded', sub: 'Upload your travel documents above')
        else ...tp.docs.where((d) => d.id != null).map((doc) => _DocCard(doc: doc, onDelete: () => tp.delDoc(doc.id!))),
        const SizedBox(height: 80),
      ]),
    );
  }

  void _upload(BuildContext ctx, TripProvider tp) async {
    try {
      final result = await FilePicker.platform.pickFiles(allowMultiple: false);
      if (result != null && result.files.isNotEmpty) {
        final file = result.files.first;
        tp.uploadDoc(TravelDoc(tripId: tp.trip?.id, fileName: file.name, uri: file.path, size: file.size > 0 ? '${(file.size / 1024).toStringAsFixed(0)} KB' : null));
      }
    } catch (e) {
      tp.uploadDoc(TravelDoc(tripId: tp.trip?.id, fileName: 'document_${DateTime.now().millisecondsSinceEpoch}.pdf', size: null));
    }
  }
}

class CheckTile extends StatelessWidget {
  final CheckItem item; final void Function(bool) onToggle; final VoidCallback onDelete;
  const CheckTile({super.key, required this.item, required this.onToggle, required this.onDelete});
  @override Widget build(BuildContext ctx) => Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Row(children: [
    Transform.scale(scale: 0.9, child: Checkbox(value: item.checked, onChanged: (v) => onToggle(v ?? false), activeColor: W.brand, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)))),
    const SizedBox(width: 4),
    Expanded(child: Text(item.label, style: W.b(12, c: item.checked ? W.txMuted : W.tx).copyWith(decoration: item.checked ? TextDecoration.lineThrough : null))),
    if (item.required) const Padding(padding: EdgeInsets.only(left: 4), child: WBadge(label: 'Required', v: WBv.danger)),
    if (!item.required) GestureDetector(onTap: onDelete, child: const Padding(padding: EdgeInsets.only(left: 6), child: Icon(Icons.close, size: 15, color: W.txMuted))),
  ]));
}

// ─────────────────────────── ADD CHECK ROW ──────────────────────────────────
class _AddCheckRow extends StatefulWidget {
  final ValueChanged<String> onAdd;
  const _AddCheckRow({required this.onAdd});
  @override State<_AddCheckRow> createState() => _ACRST();
}
class _ACRST extends State<_AddCheckRow> {
  final _ctrl = TextEditingController();
  @override void dispose() { _ctrl.dispose(); super.dispose(); }
  @override Widget build(BuildContext ctx) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Row(children: [
      Expanded(child: TextField(
        controller: _ctrl,
        style: W.b(13),
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(
          hintText: 'Add custom requirement…',
          hintStyle: W.b(13, c: W.txHint),
          filled: true, fillColor: W.bg,
        ),
        onSubmitted: (v) {
          if (v.trim().isEmpty) return;
          widget.onAdd(v.trim());
          _ctrl.clear();
        },
      )),
      const SizedBox(width: 8),
      GestureDetector(
        onTap: () {
          if (_ctrl.text.trim().isEmpty) return;
          widget.onAdd(_ctrl.text.trim());
          _ctrl.clear();
        },
        child: Container(
          width: 42, height: 42,
          decoration: BoxDecoration(color: W.brand, borderRadius: BorderRadius.circular(W.rSm)),
          child: const Icon(Icons.add, color: Colors.white, size: 20),
        ),
      ),
    ]),
  );
}

// ─────────────────────────── DOC CARD ────────────────────────────────────────
class _DocCard extends StatelessWidget {
  final TravelDoc doc;
  final VoidCallback onDelete;
  const _DocCard({required this.doc, required this.onDelete});

  IconData get _icon {
    final name = doc.fileName.toLowerCase();
    if (name.endsWith('.pdf'))  return Icons.picture_as_pdf_outlined;
    if (name.endsWith('.jpg') || name.endsWith('.jpeg') || name.endsWith('.png'))
      return Icons.image_outlined;
    return Icons.insert_drive_file_outlined;
  }
  Color get _iconColor {
    final name = doc.fileName.toLowerCase();
    if (name.endsWith('.pdf')) return W.danger;
    if (name.endsWith('.jpg') || name.endsWith('.jpeg') || name.endsWith('.png'))
      return W.teal;
    return W.brand;
  }

  @override Widget build(BuildContext ctx) => GestureDetector(
    onTap: () => _showDocDetail(ctx),
    child: WCard(child: Row(children: [
      Container(
        width: 40, height: 40,
        decoration: BoxDecoration(
          color: _iconColor.withOpacity(0.12),
          borderRadius: BorderRadius.circular(W.rSm),
        ),
        child: Icon(_icon, color: _iconColor, size: 20),
      ),
      const SizedBox(width: 10),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(doc.fileName, style: W.b(13, w: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
        Row(children: [
          if (doc.size != null) Text(doc.size!, style: W.b(10, c: W.txMuted)),
          if (doc.size != null) Text('  ·  ', style: W.b(10, c: W.txMuted)),
          Text('Tap to view', style: W.b(10, c: W.brand)),
        ]),
      ])),
      const Icon(Icons.chevron_right, size: 16, color: W.txMuted),
      const SizedBox(width: 4),
      GestureDetector(
        onTap: onDelete,
        child: Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(color: W.dangerLight, borderRadius: BorderRadius.circular(W.rSm)),
          child: const Icon(Icons.delete_outline, size: 15, color: W.danger),
        ),
      ),
    ])),
  );

  void _showDocDetail(BuildContext ctx) {
    showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      backgroundColor: W.bg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Center(child: Container(width: 36, height: 4, margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(color: W.bdrMid, borderRadius: BorderRadius.circular(2)))),
          Row(children: [
            Container(width: 48, height: 48, decoration: BoxDecoration(color: _iconColor.withOpacity(0.12), borderRadius: BorderRadius.circular(W.rMd)),
              child: Icon(_icon, color: _iconColor, size: 24)),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(doc.fileName, style: W.h(15)),
              if (doc.size != null) Text(doc.size!, style: W.b(12, c: W.txMuted)),
            ])),
          ]),
          const SizedBox(height: 20),
          // File info rows
          _infoRow(Icons.insert_drive_file_outlined, 'File name', doc.fileName),
          if (doc.size != null) _infoRow(Icons.data_usage_outlined, 'File size', doc.size!),
          if (doc.uri != null) _infoRow(Icons.folder_outlined, 'Saved as', doc.uri!.split('/').last),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: W.amberLight, borderRadius: BorderRadius.circular(W.rMd)),
            child: Row(children: [
              const Icon(Icons.info_outline, color: W.amber, size: 16),
              const SizedBox(width: 8),
              Expanded(child: Text('Document stored securely on your device. Open your file manager to view the actual file.', style: W.b(12, c: W.amber))),
            ]),
          ),
          const SizedBox(height: 14),
          WBtn(label: 'Done', icon: Icons.check, outline: true, onTap: () => Navigator.pop(ctx)),
          const SizedBox(height: 12),
        ]),
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(children: [
      Icon(icon, size: 15, color: W.txMuted),
      const SizedBox(width: 8),
      Expanded(child: Text(label, style: W.b(12, c: W.txMuted))),
      Expanded(flex: 2, child: Text(value, style: W.b(12, w: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis)),
    ]),
  );
}

// ─────────────────────────── TEAM ───────────────────────────
class TeamScreen extends StatefulWidget {
  const TeamScreen({super.key});
  @override State<TeamScreen> createState() => _TeamScreenState();
}

class _TeamScreenState extends State<TeamScreen> {
  final _ctrl = TextEditingController();
  @override void dispose() { _ctrl.dispose(); super.dispose(); }

  @override Widget build(BuildContext ctx) {
    final tp = ctx.watch<TripProvider>();
    final pendReq = tp.pendingReq;
    final userName = tp.userProfile?.name ?? '';

    return Scaffold(
      backgroundColor: W.surface,
      appBar: AppBar(backgroundColor: W.brand, title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Travel buddies', style: W.h(16, c: Colors.white)), Text('Team up & share requirements', style: W.b(11, c: Colors.white.withOpacity(0.8)))])),
      body: ListView(padding: const EdgeInsets.all(14), children: [
        if (pendReq > 0) Container(margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: W.dangerLight, borderRadius: BorderRadius.circular(W.rMd), border: Border.all(color: W.danger.withOpacity(0.3), width: 0.5)), child: Row(children: [const Icon(Icons.warning_amber_rounded, color: W.danger, size: 18), const SizedBox(width: 8), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Team has $pendReq pending requirements', style: W.b(12, c: W.danger, w: FontWeight.w600)), Text('Notify buddies to complete docs', style: W.b(11, c: W.danger))])), GestureDetector(onTap: () => _notify(ctx, tp), child: Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), decoration: BoxDecoration(color: W.danger, borderRadius: BorderRadius.circular(W.rSm)), child: Text('Notify', style: W.b(11, c: Colors.white, w: FontWeight.w600))))])),
        WSecHdr(title: 'Buddies (${tp.buddies.length})', icon: Icons.people_outline),
        ...tp.buddies.asMap().entries.map((e) {
          final isOrganizer = e.key == 0;
          // Show organizer name — use logged-in user's name if buddy name is empty
          final displayName = (isOrganizer && e.value.name.isEmpty && userName.isNotEmpty)
              ? userName : e.value.name;
          return WCard(child: Row(children: [
            WAva(name: displayName.isNotEmpty ? displayName : '?', hexBg: e.value.bgHex, hexFg: e.value.fgHex, sz: 40),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text(displayName.isNotEmpty ? displayName : userName, style: W.b(13, w: FontWeight.w600)),
                if (isOrganizer) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(color: W.tealLight, borderRadius: BorderRadius.circular(100)),
                    child: Text('You', style: W.b(9, c: W.teal, w: FontWeight.w700)),
                  ),
                ],
              ]),
              Text(
                isOrganizer ? 'Trip organizer · that\'s you!' : 'Travel buddy',
                style: W.b(11, c: isOrganizer ? W.teal : W.txMuted),
              ),
            ])),
            Container(width: 8, height: 8, decoration: BoxDecoration(
              color: isOrganizer ? W.teal : W.txMuted,
              shape: BoxShape.circle,
            )),
            const SizedBox(width: 8),
            if (!isOrganizer)
              GestureDetector(
                onTap: () { if (e.value.id != null) tp.delBuddy(e.value.id!); },
                child: const Icon(Icons.close, size: 16, color: W.txMuted),
              ),
          ]));
        }),
        const SizedBox(height: 8),
        // ── Add buddy row — persistent controller ───────────────────────────
        Row(children: [
          Expanded(child: TextField(
            controller: _ctrl,
            style: W.b(13),
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              hintText: 'Add buddy name',
              hintStyle: W.b(13, c: W.txHint),
              prefixIcon: const Icon(Icons.person_outline, size: 18, color: W.txMuted),
            ),
            onSubmitted: (v) {
              if (v.trim().isNotEmpty) {
                tp.addBuddy(v.trim());
                _ctrl.clear();
              }
            },
          )),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () {
              if (_ctrl.text.trim().isNotEmpty) {
                tp.addBuddy(_ctrl.text.trim());
                _ctrl.clear();
              }
            },
            child: Container(
              width: 42, height: 42,
              decoration: BoxDecoration(color: W.teal, borderRadius: BorderRadius.circular(W.rSm)),
              child: const Icon(Icons.person_add_outlined, color: Colors.white, size: 20),
            ),
          ),
        ]),
        const SizedBox(height: 12),
        Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: W.aiLight, borderRadius: BorderRadius.circular(W.rMd), border: Border.all(color: W.aiBorder, width: 0.5)), child: Row(children: [const Icon(Icons.smart_toy_outlined, color: W.ai, size: 18), const SizedBox(width: 8), Expanded(child: Text('Use Wandr AI (purple button) for group travel advice', style: W.b(12, c: W.ai)))])),
        const SizedBox(height: 80),
      ]),
    );
  }

  void _notify(BuildContext ctx, TripProvider tp) {
    ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(backgroundColor: W.teal, behavior: SnackBarBehavior.floating, content: Text('Notification sent to ${tp.buddies.length} buddies!', style: W.b(13, c: Colors.white))));
  }
}

// ─────────────────────────── HOTEL ───────────────────────────
class HotelScreen extends StatelessWidget {
  const HotelScreen({super.key});
  @override Widget build(BuildContext ctx) => const BudgetScreen();
}

// ─────────────────────────── WEATHER ───────────────────────────
class WeatherScreen extends StatelessWidget {
  const WeatherScreen({super.key});
  @override Widget build(BuildContext ctx) {
    final tp = ctx.watch<TripProvider>();
    final d = tp.dest;
    if (d == null) return Scaffold(backgroundColor: W.surface, appBar: AppBar(backgroundColor: W.brand, title: Text('Best time & wear', style: W.h(16, c: Colors.white))), body: WEmpty(emoji: '🌤️', title: 'Select a destination', sub: 'Choose a destination in the Plan tab'));
    return Scaffold(
      backgroundColor: W.surface,
      appBar: AppBar(backgroundColor: W.brand, title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Best time & what to wear', style: W.h(15, c: Colors.white)), Text('${d.flag} ${d.name}', style: W.b(11, c: Colors.white.withOpacity(0.8)))])),
      body: ListView(padding: const EdgeInsets.all(14), children: [
        Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: W.brandLight, borderRadius: BorderRadius.circular(W.rLg), border: Border.all(color: W.brandBorder, width: 0.5)), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [const Icon(Icons.calendar_today_outlined, color: W.brand, size: 18), const SizedBox(width: 10), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Best time to visit', style: W.b(12, c: W.brand, w: FontWeight.w600)), const SizedBox(height: 3), Text(d.bestTime, style: W.b(13))]))])),
        const SizedBox(height: 12),
        WSecHdr(title: 'Seasons & what to wear', icon: Icons.wb_cloudy_outlined),
        ...d.seasons.map((s) => WCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [Text(s.icon, style: const TextStyle(fontSize: 22)), const SizedBox(width: 8), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(s.name, style: W.b(13, w: FontWeight.w600)), Text(s.temp, style: W.b(12, c: W.brand))]))]),
          const SizedBox(height: 8), Row(crossAxisAlignment: CrossAxisAlignment.start, children: [const Icon(Icons.checkroom_outlined, size: 14, color: W.txMuted), const SizedBox(width: 6), Expanded(child: Text(s.wear, style: W.b(12, c: W.txMuted)))]),
        ]))),
        const SizedBox(height: 4),
        WSecHdr(title: 'Month-by-month guide', icon: Icons.event_outlined),
        WCard(child: Column(children: d.months.asMap().entries.map((e) => Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Row(children: [SizedBox(width: 28, child: Text(['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'][e.key], style: W.b(11, c: W.txMuted, w: FontWeight.w600))), const SizedBox(width: 8), Expanded(child: Text(e.value, style: W.b(12)))]))).toList())),
        const SizedBox(height: 80),
      ]),
    );
  }
}

// ─────────────────────────── INFO ───────────────────────────
class InfoScreen extends StatefulWidget {
  const InfoScreen({super.key});
  @override State<InfoScreen> createState() => _InfoS();
}
class _InfoS extends State<InfoScreen> with SingleTickerProviderStateMixin {
  late TabController _tc;
  String _lang = '';
  @override void initState() { super.initState(); _tc = TabController(length: 4, vsync: this); }
  @override void dispose() { _tc.dispose(); super.dispose(); }

  @override Widget build(BuildContext ctx) {
    final tp = ctx.watch<TripProvider>();
    final d = tp.dest;
    if (d == null) return Scaffold(backgroundColor: W.surface, appBar: AppBar(backgroundColor: W.brand, title: Text('Destination info', style: W.h(16, c: Colors.white))), body: WEmpty(emoji: '📍', title: 'Select a destination', sub: 'Choose a destination in the Plan tab'));
    if (_lang.isEmpty) _lang = kPhrases.keys.first;
    return Scaffold(
      backgroundColor: W.surface,
      appBar: AppBar(backgroundColor: W.brand, title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('${d.flag} ${d.name}', style: W.h(15, c: Colors.white)), Text('Language · Do\'s · Booking · Currency', style: W.b(10, c: Colors.white.withOpacity(0.75)))]), bottom: TabBar(controller: _tc, indicatorColor: W.teal, labelColor: Colors.white, unselectedLabelColor: Colors.white.withOpacity(0.65), labelStyle: W.b(11, w: FontWeight.w600), tabs: const [Tab(text: 'Language'), Tab(text: "Do's & Don'ts"), Tab(text: 'Booking'), Tab(text: 'Currency')])),
      body: TabBarView(controller: _tc, children: [
        // Language
        ListView(padding: const EdgeInsets.all(14), children: [
          WSecHdr(title: 'Select language', icon: Icons.language_outlined),
          SizedBox(height: 38, child: ListView(scrollDirection: Axis.horizontal, children: kPhrases.keys.map((l) => GestureDetector(onTap: () => setState(() => _lang = l), child: Container(margin: const EdgeInsets.only(right: 7), padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7), decoration: BoxDecoration(color: _lang == l ? W.brand : W.bg, borderRadius: BorderRadius.circular(100), border: Border.all(color: _lang == l ? W.brand : W.bdr, width: 0.5)), child: Text(l, style: W.b(12, c: _lang == l ? Colors.white : W.tx, w: FontWeight.w500))))).toList())),
          const SizedBox(height: 10),
          WCard(child: Column(children: (kPhrases[_lang] ?? []).map((p) => Padding(padding: const EdgeInsets.symmetric(vertical: 7), child: Row(children: [Expanded(child: Text(p[0], style: W.b(13, w: FontWeight.w600))), Expanded(child: Text(p[1], style: W.b(12, c: W.brand), textAlign: TextAlign.right))]))).toList())),
          const SizedBox(height: 80),
        ]),
        // Do's & Don'ts
        ListView(padding: const EdgeInsets.all(14), children: [
          WCard(border: W.greenBdr, bg: W.greenLight, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(children: [const Icon(Icons.thumb_up_outlined, color: W.teal, size: 16), const SizedBox(width: 6), Text("Do's", style: W.b(13, c: W.teal, w: FontWeight.w700))]), const SizedBox(height: 8), ...d.dos.map((x) => Padding(padding: const EdgeInsets.only(bottom: 6), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [const Icon(Icons.check, color: W.teal, size: 16), const SizedBox(width: 7), Expanded(child: Text(x, style: W.b(12, c: W.success)))])))]),
          WCard(border: W.danger.withOpacity(0.25), bg: W.dangerLight, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(children: [const Icon(Icons.thumb_down_outlined, color: W.danger, size: 16), const SizedBox(width: 6), Text("Don'ts", style: W.b(13, c: W.danger, w: FontWeight.w700))]), const SizedBox(height: 8), ...d.donts.map((x) => Padding(padding: const EdgeInsets.only(bottom: 6), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [const Icon(Icons.close, color: W.danger, size: 15), const SizedBox(width: 7), Expanded(child: Text(x, style: W.b(12, c: W.danger)))])))])),
          const SizedBox(height: 80),
        ]),
        // Booking
        ListView(padding: const EdgeInsets.all(14), children: [
          WSecHdr(title: 'Where to book', icon: Icons.open_in_browser_outlined),
          ...d.bookings.map((b) => WCard(child: GestureDetector(onTap: () { try { launchUrl(Uri.parse(b.code), mode: LaunchMode.externalApplication); } catch (_) {} }, child: Row(children: [Container(width: 38, height: 38, decoration: BoxDecoration(color: W.brandLight, borderRadius: BorderRadius.circular(W.rSm)), child: const Icon(Icons.language, color: W.brand, size: 20)), const SizedBox(width: 10), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(b.name, style: W.b(13, w: FontWeight.w600)), Text(b.flag, style: W.b(11, c: W.txMuted))])), const Icon(Icons.open_in_new, size: 16, color: W.brand)]))),
          ),
          const SizedBox(height: 80),
        ]),
        // Currency
        ListView(padding: const EdgeInsets.all(14), children: [
          Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: W.brandLight, borderRadius: BorderRadius.circular(W.rMd), border: Border.all(color: W.brandBorder, width: 0.5)), child: Text('1 ${d.currency} = ₱${d.phpPerUnit} PHP', style: W.b(13, c: W.brand, w: FontWeight.w600))),
          const SizedBox(height: 10),
          WCard(child: Column(children: [1, 5, 10, 50, 100, 500, 1000].map((a) => Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text('${d.sym}${a.toStringAsFixed(0)} ${d.currency}', style: W.b(13)), Text('₱${(a * d.phpPerUnit).toStringAsFixed(0)} PHP', style: W.b(13, c: W.brand, w: FontWeight.w600))]))).toList())),
          const SizedBox(height: 80),
        ]),
      ]),
    );
  }
}

// ─────────────────────────── PASSPORT ───────────────────────────
class PassportScreen extends StatefulWidget {
  const PassportScreen({super.key});
  @override State<PassportScreen> createState() => _PassportS();
}
class _PassportS extends State<PassportScreen> {

  String _level(int n) {
    if (n >= 15) return 'World Explorer 🏅';
    if (n >= 10) return 'Globe-trotter 🌏';
    if (n >= 7)  return 'Wanderlust 🗺️';
    if (n >= 4)  return 'Adventurer ✈️';
    if (n >= 2)  return 'Explorer 🌍';
    return 'First Steps 🌱';
  }

  String _fmt(String? iso) {
    if (iso == null || iso.isEmpty) return '';
    try {
      final d = DateTime.parse(iso);
      const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
      return '${months[d.month-1]} ${d.year}';
    } catch (_) { return iso; }
  }

  @override Widget build(BuildContext ctx) {
    final tp = ctx.watch<TripProvider>();
    return Scaffold(
      backgroundColor: W.surface,
      appBar: AppBar(
        backgroundColor: W.ai,
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Passport — Been There', style: W.h(16, c: Colors.white)),
          Text('Track every country visited', style: W.b(11, c: Colors.white.withOpacity(0.8))),
        ]),
        actions: [IconButton(icon: const Icon(Icons.add, color: Colors.white), onPressed: () => _addCountry(ctx, tp))],
      ),
      body: ListView(padding: const EdgeInsets.all(14), children: [
        // Hero stats
        Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: W.ai, borderRadius: BorderRadius.circular(W.rLg)), child: Column(children: [
          Text(tp.visited.length.toString(), style: W.h(48, c: Colors.white)),
          Text('countries visited', style: W.b(13, c: Colors.white.withOpacity(0.8))),
          const SizedBox(height: 8),
          Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5), decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(100)),
            child: Text(_level(tp.visited.length), style: W.b(13, c: Colors.white, w: FontWeight.w600))),
        ])),
        const SizedBox(height: 12),
        WBtn(label: 'Add country visited', icon: Icons.add, outline: true, onTap: () => _addCountry(ctx, tp)),
        const SizedBox(height: 8),
        if (tp.visited.isEmpty)
          WEmpty(emoji: '🌍', title: 'No countries yet', sub: 'Add the first country you've visited!')
        else ...[
          WSecHdr(title: 'My countries (${tp.visited.length})', icon: Icons.public_outlined),
          ...tp.visited.map((v) => Container(
            margin: const EdgeInsets.only(bottom: 10),
            decoration: wCard(),
            child: Column(children: [
              // Header row with flag + name
              Container(padding: const EdgeInsets.all(13), child: Row(children: [
                Text(v.flag, style: const TextStyle(fontSize: 28)),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(v.name, style: W.b(14, w: FontWeight.w700)),
                  if (v.visitedAt != null && v.visitedAt!.isNotEmpty)
                    Row(children: [const Icon(Icons.calendar_today_outlined, size: 11, color: W.txMuted), const SizedBox(width: 4), Text(_fmt(v.visitedAt), style: W.b(11, c: W.txMuted))]),
                ])),
                // Total spent badge
                if (v.totalSpent != null && v.totalSpent! > 0)
                  Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Text('₱${v.totalSpent!.toStringAsFixed(0)}', style: W.h(15, c: W.brand)),
                    Text('total spent', style: W.b(10, c: W.txMuted)),
                  ]),
                const SizedBox(width: 8),
                GestureDetector(onTap: () => _editVisited(ctx, v, tp), child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(color: W.brandLight, borderRadius: BorderRadius.circular(W.rSm), border: Border.all(color: W.brandBorder, width: 0.5)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.edit_outlined, size: 13, color: W.brand),
                    const SizedBox(width: 4),
                    Text('Edit', style: W.b(11, c: W.brand, w: FontWeight.w600)),
                  ]),
                )),
                const SizedBox(width: 6),
                if (v.id != null) GestureDetector(onTap: () => tp.delVisited(v.id!), child: const Icon(Icons.close, size: 16, color: W.txMuted)),
              ])),
              // Notes if any
              if (v.notes != null && v.notes!.isNotEmpty)
                Container(width: double.infinity, padding: const EdgeInsets.fromLTRB(13, 0, 13, 12),
                  child: Text(v.notes!, style: W.b(12, c: W.txMuted))),
            ]),
          )),
        ],
        const SizedBox(height: 80),
      ]),
    );
  }

  // ── User profile sheet ──────────────────────────────────────────────────
  void _showUserProfile(BuildContext ctx, TripProvider tp) {
    final p = tp.userProfile;
    showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      backgroundColor: W.bg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          // Handle
          Container(width: 36, height: 4, decoration: BoxDecoration(color: W.bdr, borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 18),
          // Avatar + name
          WUserAvatar(profile: p, sz: 72),
          const SizedBox(height: 12),
          Text(p?.name ?? 'Traveler', style: W.h(20, w: FontWeight.w800)),
          if (p?.email != null && p!.email!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(p.email!, style: W.b(13, c: W.txMuted)),
          ],
          const SizedBox(height: 6),
          // Plan badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            decoration: BoxDecoration(
              color: tp.isPro ? W.aiLight : W.brandLight,
              borderRadius: BorderRadius.circular(100),
              border: Border.all(color: tp.isPro ? W.aiBorder : W.brandBorder, width: 0.5),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(tp.isPro ? Icons.workspace_premium : Icons.person_outline,
                  size: 14, color: tp.isPro ? W.ai : W.brand),
              const SizedBox(width: 5),
              Text(tp.isPro ? planLabel(tp.sub?.displayPlan) : 'No plan yet', style: W.b(12, c: tp.isPro ? W.ai : W.brand, w: FontWeight.w600)),
            ]),
          ),
          const SizedBox(height: 20),
          const Divider(height: 1),
          const SizedBox(height: 16),
          // Info tiles
          _profileRow(Icons.flight_outlined, 'Countries visited', '${tp.visited.length} countries'),
          _profileRow(Icons.list_alt_outlined, 'Trips planned', '${tp.history.length} past trips'),
          _profileRow(Icons.verified_user_outlined, 'Sign-in method', p?.provider == 'google' ? 'Google' : 'Email / Password'),
          if (p?.createdAt != null) _profileRow(Icons.calendar_today_outlined, 'Member since', _fmtDate(p!.createdAt)),
          const SizedBox(height: 16),
          // Action buttons
          WBtn(label: 'Edit profile', icon: Icons.edit_outlined, outline: true, onTap: () => Navigator.pop(ctx)),
          const SizedBox(height: 8),
          WBtn(label: 'Sign out', icon: Icons.logout_outlined, danger: true, onTap: () {
            Navigator.pop(ctx);
            ctx.read<TripProvider>().setUser(null);
          }),
        ]),
      ),
    );
  }

  Widget _profileRow(IconData icon, String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(children: [
      Container(width: 34, height: 34, decoration: BoxDecoration(color: W.surface, borderRadius: BorderRadius.circular(9), border: Border.all(color: W.bdr, width: 0.5)),
        child: Icon(icon, size: 17, color: W.txMuted)),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: W.b(11, c: W.txMuted)),
        Text(value, style: W.b(13, w: FontWeight.w600)),
      ])),
    ]),
  );

  String _fmtDate(String? iso) {
    if (iso == null) return '';
    try {
      final d = DateTime.parse(iso);
      const m = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
      return '\${m[d.month-1]} \${d.year}';
    } catch (_) { return ''; }
  }





  void _addCountry(BuildContext ctx, TripProvider tp) {
    showModalBottomSheet(context: ctx, isScrollControlled: true, backgroundColor: W.bg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _AddCountrySheet(tp: tp));
  }

  void _editVisited(BuildContext ctx, VisitedCountry v, TripProvider tp) {
    showModalBottomSheet(context: ctx, isScrollControlled: true, backgroundColor: W.bg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _EditCountrySheet(tp: tp, visited: v));
  }
}

// ─────────────────────────── HISTORY ───────────────────────────
class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override Widget build(BuildContext ctx) {
    final tp = ctx.watch<TripProvider>();
    final totalAllTrips = tp.history.fold(0.0, (s, h) => s + h.totalSpent);
    return Scaffold(
      backgroundColor: W.surface,
      appBar: AppBar(
        backgroundColor: W.brand,
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Trip history', style: W.h(16, c: Colors.white)),
          Text('All your past adventures', style: W.b(11, c: Colors.white.withOpacity(0.8))),
        ]),
      ),
      body: tp.history.isEmpty
        ? WEmpty(emoji: '📖', title: 'No trip history yet',
            sub: 'Complete a trip and save it to see your history here',
            action: tp.trip != null ? WBtn(label: 'Save current trip to history', icon: Icons.save_outlined, outline: true, onTap: () { tp.saveTripToHistory(); Navigator.pop(ctx); }) : null)
        : ListView(padding: const EdgeInsets.all(14), children: [
            // All-time total card
            Container(padding: const EdgeInsets.all(16), margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(color: W.brand, borderRadius: BorderRadius.circular(W.rLg)),
              child: Row(children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('All-time total spent', style: W.b(12, c: Colors.white.withOpacity(0.75))),
                  Text('₱${totalAllTrips.toStringAsFixed(0)}', style: W.h(28, c: Colors.white)),
                  Text('across ${tp.history.length} trip${tp.history.length > 1 ? 's' : ''}', style: W.b(12, c: Colors.white.withOpacity(0.7))),
                ])),
                const Icon(Icons.flight, color: Colors.white, size: 40),
              ])),
            // Individual trip cards
            ...tp.history.map((h) => Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: wCard(),
              child: Column(children: [
                // Header
                Container(padding: const EdgeInsets.all(13), decoration: BoxDecoration(
                  color: W.brandLight, borderRadius: const BorderRadius.vertical(top: Radius.circular(W.rLg))),
                  child: Row(children: [
                    Text(h.destFlag, style: const TextStyle(fontSize: 26)),
                    const SizedBox(width: 10),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(h.destName, style: W.b(14, w: FontWeight.w700, c: W.brand)),
                      Row(children: [
                        WBadge(label: h.mode == 'local' ? 'Local PH' : 'International', v: WBv.brand),
                        const SizedBox(width: 6),
                        Text('${h.nights} nights', style: W.b(11, c: W.txMuted)),
                        if (h.date != null && h.date!.isNotEmpty) ...[
                          Text(' · ', style: W.b(11, c: W.txMuted)),
                          Text(h.date!, style: W.b(11, c: W.txMuted)),
                        ],
                      ]),
                    ])),
                    Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      Text('₱${h.totalSpent.toStringAsFixed(0)}', style: W.h(16, c: W.brand)),
                      Text('total spent', style: W.b(10, c: W.txMuted)),
                    ]),
                  ])),
                // Breakdown
                Padding(padding: const EdgeInsets.all(13), child: Column(children: [
                  _hRow('Activities', h.acts, Icons.local_activity_outlined),
                  _hRow('Accommodation', h.accom, Icons.hotel_outlined),
                  _hRow('Transport', h.transport, Icons.directions_transit_outlined),
                  _hRow('Food & dining', h.food, Icons.restaurant_outlined),
                  _hRow('Miscellaneous', h.misc, Icons.more_horiz),
                  const Divider(height: 14),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Text('TOTAL', style: W.h(13, w: FontWeight.w700)),
                    Text('₱${h.totalSpent.toStringAsFixed(0)}', style: W.h(16, c: W.brand)),
                  ]),
                ])),
                // Delete
                GestureDetector(onTap: () { if (h.id != null) tp.delHistory(h.id!); }, child: Container(
                  width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(color: W.dangerLight, borderRadius: const BorderRadius.vertical(bottom: Radius.circular(W.rLg))),
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const Icon(Icons.delete_outline, size: 15, color: W.danger),
                    const SizedBox(width: 5),
                    Text('Remove from history', style: W.b(12, c: W.danger)),
                  ]))),
              ]),
            )),
            // Save current trip button
            if (tp.trip != null) ...[
              const SizedBox(height: 4),
              WBtn(label: 'Save current trip to history', icon: Icons.save_outlined, outline: true,
                onTap: () => tp.saveTripToHistory()),
            ],
            const SizedBox(height: 28),
          ]),
    );
  }

  Widget _hRow(String label, double amount, IconData icon) => amount > 0
    ? Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Row(children: [
        Icon(icon, size: 13, color: W.txMuted), const SizedBox(width: 6),
        Expanded(child: Text(label, style: W.b(12, c: W.txMuted))),
        Text('₱${amount.toStringAsFixed(0)}', style: W.b(12, w: FontWeight.w600)),
      ])) : const SizedBox.shrink();
}

// ─────────────────────────── MORE ───────────────────────────
class MoreScreen extends StatefulWidget {
  const MoreScreen({super.key});
  @override State<MoreScreen> createState() => _MoreS();
}
class _MoreS extends State<MoreScreen> {

  void _confirmSignOut(BuildContext ctx) {
    showModalBottomSheet(
      context: ctx,
      backgroundColor: W.bg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 36, height: 4, decoration: BoxDecoration(color: W.bdrMid, borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 16),
          const Icon(Icons.logout_outlined, color: W.danger, size: 32),
          const SizedBox(height: 10),
          Text('Sign out?', style: W.h(18)),
          const SizedBox(height: 6),
          Text('You can always log back in with the same account', style: W.b(13, c: W.txMuted), textAlign: TextAlign.center),
          const SizedBox(height: 20),
          WBtn(label: 'Yes, sign out', icon: Icons.logout_outlined, danger: true, onTap: () {
            Navigator.pop(ctx);
            ctx.read<TripProvider>().setUser(null);
          }),
          const SizedBox(height: 8),
          WBtn(label: 'Cancel', icon: Icons.close, outline: true, onTap: () => Navigator.pop(ctx)),
        ]),
      ),
    );
  }

  void _showUserProfile(BuildContext ctx, TripProvider tp) {
    final p = tp.userProfile;
    showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      backgroundColor: W.bg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 36, height: 4, decoration: BoxDecoration(color: W.bdr, borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 18),
          WUserAvatar(profile: p, sz: 72),
          const SizedBox(height: 12),
          Text(p?.name ?? 'Traveler', style: W.h(20, w: FontWeight.w800)),
          if (p?.email != null && p!.email!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(p.email!, style: W.b(13, c: W.txMuted)),
          ],
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            decoration: BoxDecoration(
              color: tp.isPro ? W.aiLight : W.brandLight,
              borderRadius: BorderRadius.circular(100),
              border: Border.all(color: tp.isPro ? W.aiBorder : W.brandBorder, width: 0.5),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(tp.isPro ? Icons.workspace_premium : Icons.person_outline, size: 14, color: tp.isPro ? W.ai : W.brand),
              const SizedBox(width: 5),
              Text(tp.isPro ? planLabel(tp.sub?.displayPlan) : 'No plan yet',
                  style: W.b(12, c: tp.isPro ? W.ai : W.brand, w: FontWeight.w600)),
            ]),
          ),
          const SizedBox(height: 20),
          const Divider(height: 1),
          const SizedBox(height: 16),
          _profileRow(ctx, Icons.flight_outlined, 'Countries visited', '${tp.visited.length} countries'),
          _profileRow(ctx, Icons.list_alt_outlined, 'Trips planned', '${tp.history.length} past trips'),
          _profileRow(ctx, Icons.verified_user_outlined, 'Sign-in method', p?.provider == 'google' ? 'Google' : 'Email / Password'),
          if (p?.createdAt != null) _profileRow(ctx, Icons.calendar_today_outlined, 'Member since', _fmtDate(p!.createdAt)),
          const SizedBox(height: 16),
          WBtn(label: 'Sign out', icon: Icons.logout_outlined, danger: true, onTap: () {
            Navigator.pop(ctx);
            _confirmSignOut(ctx);
          }),
        ]),
      ),
    );
  }

  Widget _profileRow(BuildContext ctx, IconData icon, String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(children: [
      Container(width: 34, height: 34,
        decoration: BoxDecoration(color: W.surface, borderRadius: BorderRadius.circular(9), border: Border.all(color: W.bdr, width: 0.5)),
        child: Icon(icon, size: 17, color: W.txMuted)),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: W.b(11, c: W.txMuted)),
        Text(value, style: W.b(13, w: FontWeight.w600)),
      ])),
    ]),
  );

  String _fmtDate(String? iso) {
    if (iso == null) return '';
    try {
      final d = DateTime.parse(iso);
      const m = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
      return '${m[d.month-1]} ${d.year}';
    } catch (_) { return ''; }
  }

  @override Widget build(BuildContext ctx) {
    final tp = ctx.watch<TripProvider>();
    return Scaffold(
      backgroundColor: W.surface,
      appBar: AppBar(backgroundColor: W.brand, title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('More', style: W.h(16, c: Colors.white)), Text('Info, passport, settings', style: W.b(11, c: Colors.white.withOpacity(0.8)))])),
      body: ListView(padding: const EdgeInsets.all(14), children: [
        WSecHdr(title: 'Features', icon: Icons.apps_outlined),
        _tile(ctx, Icons.public_outlined, W.aiLight, W.ai, 'Passport — Been There', 'Track every country visited', () => Navigator.push(ctx, MaterialPageRoute(builder: (_) => const PassportScreen()))),
        _tile(ctx, Icons.history_outlined, W.coralLight, W.coral, 'Trip history', 'Past trips & total spending', () => Navigator.push(ctx, MaterialPageRoute(builder: (_) => const HistoryScreen()))),
        _tile(ctx, Icons.people_outline, W.tealLight, W.teal, 'Travel buddies', 'Team up & share requirements', () => Navigator.push(ctx, MaterialPageRoute(builder: (_) => const TeamScreen())), badge: tp.pendingReq > 0),
        _proTile(ctx, tp, Icons.auto_fix_high, W.aiLight, W.ai,
          'AI Itinerary', 'Claude AI builds your day-by-day plan',
          () => Navigator.push(ctx, MaterialPageRoute(builder: (_) => const AiItineraryScreen()))),
        _proTile(ctx, tp, Icons.backpack_outlined, W.tealLight, W.teal,
          'Smart Packing List', 'Auto-generated for your destination',
          () => Navigator.push(ctx, MaterialPageRoute(builder: (_) => const PackingScreen()))),
        _proTile(ctx, tp, Icons.receipt_long_outlined, W.coralLight, W.coral,
          'Group Expense Splitter', 'Split costs · settle debts instantly',
          () => Navigator.push(ctx, MaterialPageRoute(builder: (_) => const ExpenseScreen()))),
        _proTile(ctx, tp, Icons.flight_outlined, W.brandLight, W.brand,
          'My Flights', 'Log flight details · departure reminders',
          () => Navigator.push(ctx, MaterialPageRoute(builder: (_) => const FlightTrackerScreen()))),
        _proTile(ctx, tp, Icons.verified_user_outlined, W.tealLight, W.teal,
          'Wandr Check', 'Visa & requirements checker for Filipinos',
          () => Navigator.push(ctx, MaterialPageRoute(builder: (_) => const WandrCheckScreen()))),
        _proTile(ctx, tp, Icons.local_offer_outlined, W.coralLight, W.coral,
          'Best Deal Finder', 'Compare Klook vs KKday vs direct booking',
          () => Navigator.push(ctx, MaterialPageRoute(builder: (_) => const DealFinderScreen()))),
        const SizedBox(height: 8),
        WSecHdr(title: 'Explore', icon: Icons.explore_outlined),
        _tile(ctx, Icons.info_outline, W.brandLight, W.brand, 'Destination info', 'Language, do\'s & don\'ts, booking', () => Navigator.push(ctx, MaterialPageRoute(builder: (_) => const InfoScreen()))),
        _tile(ctx, Icons.wb_sunny_outlined, W.amberLight, W.amber, 'Best time & what to wear', 'Seasons, temperature, clothing guide', () => Navigator.push(ctx, MaterialPageRoute(builder: (_) => const WeatherScreen()))),
        const SizedBox(height: 8),
        WSecHdr(title: 'Account', icon: Icons.person_outline),
        GestureDetector(
          onTap: () => _showUserProfile(ctx, tp),
          child: WCard(child: Row(children: [
            WUserAvatar(profile: tp.userProfile, sz: 40),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(tp.userProfile?.name ?? 'Wandr User', style: W.b(13, w: FontWeight.w600)),
              Text(tp.isPro ? planLabel(tp.sub?.displayPlan) : 'No active plan',
                style: W.b(11, c: tp.isPro ? W.teal : W.txMuted)),
            ])),
            const Icon(Icons.chevron_right, color: W.txMuted, size: 18),
          ])),
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: () => _confirmSignOut(ctx),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: W.dangerLight,
              borderRadius: BorderRadius.circular(W.rMd),
              border: Border.all(color: W.danger.withOpacity(0.3), width: 0.5),
            ),
            child: Row(children: [
              const Icon(Icons.logout_outlined, color: W.danger, size: 18),
              const SizedBox(width: 10),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Sign out', style: W.b(13, c: W.danger, w: FontWeight.w600)),
                Text('You will need to log in again', style: W.b(11, c: W.danger.withOpacity(0.7))),
              ])),
            ]),
          ),
        ),
        const SizedBox(height: 8),
        WSecHdr(title: 'Settings', icon: Icons.settings_outlined),
        WCard(child: Consumer<ThemeProvider>(
          builder: (ctx, theme, _) => Row(children: [
            Container(
              width: 38, height: 38,
              decoration: BoxDecoration(
                color: theme.isDark ? const Color(0xFF2A2E3F) : W.amberLight,
                borderRadius: BorderRadius.circular(W.rSm),
              ),
              child: Icon(
                theme.isDark ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
                color: theme.isDark ? Colors.white70 : W.amber,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Dark mode', style: W.b(13, w: FontWeight.w600)),
              Text(theme.isDark ? 'Dark theme is on' : 'Light theme is on', style: W.b(11, c: W.txMuted)),
            ])),
            Switch(
              value: theme.isDark,
              onChanged: (_) => ctx.read<ThemeProvider>().toggle(),
              activeColor: W.brand,
            ),
          ]),
        )),
        const SizedBox(height: 80),
      ]),
    );
  }

  Widget _proTile(BuildContext ctx, TripProvider tp, IconData ic, Color bg, Color fg, String title, String sub, VoidCallback onTap) =>
    GestureDetector(onTap: () {
      if (!tp.isPro) { showSub(ctx); return; }
      onTap();
    }, child: WCard(child: Row(children: [
      Container(width: 38, height: 38, decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(W.rSm)), child: Icon(ic, color: fg, size: 20)),
      const SizedBox(width: 10),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: W.b(13, w: FontWeight.w600)),
        Text(sub, style: W.b(11, c: W.txMuted)),
      ])),
      if (!tp.isPro) const Icon(Icons.lock_outline, color: W.txMuted, size: 18)
      else const Icon(Icons.chevron_right, color: W.txMuted),
    ])));

  Widget _tile(BuildContext ctx, IconData ic, Color bg, Color fg, String title, String sub, VoidCallback onTap, {bool badge = false}) =>
    GestureDetector(onTap: onTap, child: WCard(child: Row(children: [
      Container(width: 38, height: 38, decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(W.rSm)), child: Icon(ic, color: fg, size: 20)),
      const SizedBox(width: 10),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: W.b(13, w: FontWeight.w600)), Text(sub, style: W.b(11, c: W.txMuted))])),
      Stack(children: [
        const Icon(Icons.chevron_right, color: W.txMuted),
        if (badge) Positioned(top: 0, right: 0, child: Container(width: 8, height: 8, decoration: const BoxDecoration(color: W.danger, shape: BoxShape.circle))),
      ]),
    ])));
}

// ─────────────────────────── SUB MODAL ───────────────────────────
void showSub(BuildContext ctx) {
  showModalBottomSheet(
    context: ctx,
    isScrollControlled: true,
    backgroundColor: W.bg,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
    builder: (bctx) => const _SubSheet(),
  );
}

class _SubSheet extends StatefulWidget {
  const _SubSheet();
  @override State<_SubSheet> createState() => _SS();
}

class _SS extends State<_SubSheet> {
  // 0 = early bird lifetime, 1 = full lifetime, 2 = per trip
  int _selected = 0;
  bool _loading = false;
  bool _restored = false;

  // Simulate slots remaining (in real app this comes from backend)
  static const int _earlyBirdTotal = 500;
  static const int _earlyBirdUsed = 312;
  static const int _slotsLeft = _earlyBirdTotal - _earlyBirdUsed;

  static const List<Map<String,dynamic>> _features = [
    {'icon': Icons.auto_fix_high,          'label': 'AI Itinerary — offline day-by-day plan generator'},
    {'icon': Icons.backpack_outlined,      'label': 'Smart Packing List — tailored to your destination'},
    {'icon': Icons.receipt_long_outlined,  'label': 'Group Expense Splitter — settle debts instantly'},
    {'icon': Icons.flight_outlined,        'label': 'My Flights — log details & get departure reminders'},
    {'icon': Icons.verified_user_outlined, 'label': 'Wandr Check — visa & requirements for Filipinos'},
    {'icon': Icons.local_offer_outlined,   'label': 'Best Deal Finder — Klook vs KKday vs direct'},
  ];

  @override void initState() {
    super.initState();
    _billing.onPurchaseSuccess = (plan) {
      final tp = context.read<TripProvider>();
      tp.subscribe(plan);
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Row(children: [
          const Text('🎉 ', style: TextStyle(fontSize: 18)),
          Expanded(child: Text(
            plan == 'per_trip'
              ? 'Trip unlocked! Happy planning ✈️'
              : 'Welcome to Wandr Pro! Happy traveling! ✈️',
            style: W.b(13, c: Colors.white, w: FontWeight.w600),
          )),
        ]),
        backgroundColor: W.teal,
        duration: const Duration(seconds: 3),
      ));
    };
    _billing.onPurchaseError = (error) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Payment failed: $error', style: W.b(13, c: Colors.white)),
        backgroundColor: W.danger,
      ));
    };
    _billing.onPurchasePending = () {
      if (!mounted) return;
      setState(() => _loading = true);
    };
  }

  @override void dispose() {
    _billing.onPurchaseSuccess = null;
    _billing.onPurchaseError   = null;
    _billing.onPurchasePending = null;
    super.dispose();
  }

  @override Widget build(BuildContext ctx) {
    final tp = ctx.watch<TripProvider>();

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.9,
      maxChildSize: 0.95,
      minChildSize: 0.6,
      builder: (_, scroll) => SingleChildScrollView(
        controller: scroll,
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 36),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Handle
          Center(child: Container(width: 36, height: 4, margin: const EdgeInsets.only(bottom: 16), decoration: BoxDecoration(color: W.bdrMid, borderRadius: BorderRadius.circular(2)))),

          // Header
          Row(children: [
            Container(width: 40, height: 40, decoration: BoxDecoration(color: W.aiLight, shape: BoxShape.circle), child: const Icon(Icons.workspace_premium, color: W.ai, size: 22)),
            const SizedBox(width: 10),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Upgrade to wandr. Pro', style: W.h(18)),
              Text('Plan smarter · Travel better', style: W.b(12, c: W.txMuted)),
            ]),
            const Spacer(),
            GestureDetector(onTap: () => Navigator.pop(ctx), child: const Icon(Icons.close, color: W.txMuted)),
          ]),
          const SizedBox(height: 18),

          // What you unlock
          Text('Everything you unlock', style: W.b(12, c: W.txMuted, w: FontWeight.w600)),
          const SizedBox(height: 10),
          ...(_features.map((f) => Padding(
            padding: const EdgeInsets.only(bottom: 9),
            child: Row(children: [
              Container(width: 30, height: 30, decoration: BoxDecoration(color: W.tealLight, borderRadius: BorderRadius.circular(8)), child: Icon(f['icon'] as IconData, size: 16, color: W.teal)),
              const SizedBox(width: 11),
              Expanded(child: Text(f['label'] as String, style: W.b(13))),
            ]),
          ))),
          const SizedBox(height: 18),

          // Pricing options
          Text('Choose your plan', style: W.b(12, c: W.txMuted, w: FontWeight.w600)),
          const SizedBox(height: 10),

          // Early bird lifetime
          _PriceCard(
            selected: _selected == 0,
            onTap: () => setState(() => _selected = 0),
            badge: '🔥 Early Bird — \$_slotsLeft slots left',
            badgeColor: W.coral,
            badgeTextColor: Colors.white,
            title: 'Lifetime Access',
            price: '₱399',
            originalPrice: '₱799',
            sub: 'One-time payment · never pay again',
            highlight: true,
          ),
          const SizedBox(height: 8),

          // Full lifetime
          _PriceCard(
            selected: _selected == 1,
            onTap: () => setState(() => _selected = 1),
            title: 'Lifetime Access',
            price: '₱799',
            sub: 'One-time payment · all future updates included',
          ),
          const SizedBox(height: 8),

          // Per trip
          _PriceCard(
            selected: _selected == 2,
            onTap: () => setState(() => _selected = 2),
            badge: 'Try before committing',
            badgeColor: W.brandLight,
            badgeTextColor: W.brand,
            title: 'Per Trip Unlock',
            price: '₱99',
            sub: 'Per trip · unlock all Pro features for one trip only',
          ),
          const SizedBox(height: 20),

          // CTA
          WBtn(
            label: _loading ? 'Processing…' : _ctaLabel(),
            icon: Icons.workspace_premium,
            ai: true,
            loading: _loading,
            onTap: () async {
              setState(() => _loading = true);
              final plan = _selected == 0 ? 'lifetime_early'
                         : _selected == 1 ? 'lifetime'
                         : 'per_trip';

              // ── Use real Google Play Billing ──────────────────────────────
              if (_billing.available) {
                // Real purchase via Play Store
                await _billing.purchase(plan);
                // Result handled by callbacks in initState
                // _loading will be reset by onPurchaseSuccess/onPurchaseError
              } else {
                // Play Store not available (emulator/debug) — use fake flow
                await Future.delayed(const Duration(milliseconds: 800));
                if (!ctx.mounted) return;
                tp.subscribe(plan);
                Navigator.pop(ctx);
                ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
                  content: Row(children: [
                    const Text('🎉 ', style: TextStyle(fontSize: 18)),
                    Expanded(child: Text(
                      plan == 'per_trip' ? 'Trip unlocked! Happy planning ✈️' : 'Welcome to Wandr Pro! Happy traveling! ✈️',
                      style: W.b(13, c: Colors.white, w: FontWeight.w600),
                    )),
                  ]),
                  backgroundColor: W.teal,
                duration: const Duration(seconds: 3),
              ));
            },
          ),
          const SizedBox(height: 10),
          // Restore purchases button
          GestureDetector(
            onTap: () async {
              setState(() => _restored = true);
              await _billing.restorePurchases();
              await Future.delayed(const Duration(seconds: 2));
              if (mounted) setState(() => _restored = false);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(
                  _restored ? Icons.check_circle_outline : Icons.restore_outlined,
                  size: 14, color: W.brand,
                ),
                const SizedBox(width: 5),
                Text(
                  _restored ? 'Checking purchases…' : 'Restore previous purchase',
                  style: W.b(12, c: W.brand),
                ),
              ]),
            ),
          ),
          Center(child: Text('Secured by Google Play · One-time payment', style: W.b(10, c: W.txMuted), textAlign: TextAlign.center)),
          if (_selected == 0) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(color: W.coralLight, borderRadius: BorderRadius.circular(W.rSm), border: Border.all(color: W.coralBorder, width: 0.5)),
              child: Row(children: [
                const Icon(Icons.timer_outlined, size: 16, color: W.coral),
                const SizedBox(width: 8),
                Expanded(child: Text('Early bird price ends when \$_slotsLeft remaining slots are claimed. Price goes to ₱799 after.', style: W.b(11, c: W.coral))),
              ]),
            ),
          ],
        ]),
      ),
    );
  }

  String _ctaLabel() => switch (_selected) {
    0 => 'Get Lifetime Access — ₱399',
    1 => 'Get Lifetime Access — ₱799',
    _ => 'Unlock this trip — ₱99',
  };
}

class _PriceCard extends StatelessWidget {
  final bool selected, highlight;
  final VoidCallback onTap;
  final String title, price, sub;
  final String? badge, originalPrice;
  final Color? badgeColor, badgeTextColor;
  const _PriceCard({
    required this.selected, required this.onTap,
    required this.title, required this.price, required this.sub,
    this.badge, this.originalPrice, this.highlight = false,
    this.badgeColor, this.badgeTextColor,
  });

  @override Widget build(BuildContext ctx) => GestureDetector(
    onTap: onTap,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: selected ? (highlight ? W.aiLight : W.brandLight) : W.bg,
        borderRadius: BorderRadius.circular(W.rMd),
        border: Border.all(
          color: selected ? (highlight ? W.ai : W.brand) : W.bdr,
          width: selected ? 2.0 : 0.5,
        ),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (badge != null) ...[
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
            decoration: BoxDecoration(color: badgeColor ?? W.aiLight, borderRadius: BorderRadius.circular(100)),
            child: Text(badge!, style: W.b(11, c: badgeTextColor ?? W.ai, w: FontWeight.w600)),
          ),
        ],
        Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: W.b(13, w: FontWeight.w700)),
            Text(sub, style: W.b(11, c: W.txMuted)),
          ])),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Row(children: [
              if (originalPrice != null) ...[
                Text(originalPrice!, style: W.b(12, c: W.txMuted).copyWith(decoration: TextDecoration.lineThrough)),
                const SizedBox(width: 6),
              ],
              Text(price, style: W.h(20, c: selected ? (highlight ? W.ai : W.brand) : W.tx)),
            ]),
            if (originalPrice != null) Text('You save ${_savings(originalPrice!, price)}', style: W.b(10, c: W.teal, w: FontWeight.w600)),
          ]),
          const SizedBox(width: 8),
          Container(
            width: 22, height: 22,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: selected ? (highlight ? W.ai : W.brand) : Colors.transparent,
              border: Border.all(color: selected ? (highlight ? W.ai : W.brand) : W.bdrMid, width: 2),
            ),
            child: selected ? const Icon(Icons.check, color: Colors.white, size: 14) : null,
          ),
        ]),
      ]),
    ),
  );

  String _savings(String orig, String curr) {
    final o = int.tryParse(orig.replaceAll('₱','').replaceAll(',','')) ?? 0;
    final cu = int.tryParse(curr.replaceAll('₱','').replaceAll(',','')) ?? 0;
    return '₱${o - cu}';
  }
}
