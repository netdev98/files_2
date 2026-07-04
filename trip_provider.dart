import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../data/database.dart';
import '../data/destinations.dart';
import '../services/firestore_service.dart';
import '../models/models.dart';

class TripProvider extends ChangeNotifier {
  final WDB _db = WDB();
  final _fs = FirestoreService.instance;
  bool ready = false;
  String? _userId;   // ← holds the Firebase UID of the logged-in user
  String? get userId => _userId;
  UserProfile? _userProfile;   // ← cached user profile for display in the UI
  UserProfile? get userProfile => _userProfile;

  Trip? trip;
  Dest? dest;
  List<ItinItem>     itin     = [];
  List<CheckItem>    checks   = [];
  List<TravelDoc>    docs     = [];
  List<Buddy>        buddies  = [];
  List<AiMsg>        aiMsgs   = [];
  List<HotelEntry>   hotels   = [];
  List<VisitedCountry> visited = [];
  List<TripHistory>  history = [];
  SubPlan? sub;
  List<PackingItem>  packingItems = [];
  List<GroupExpense> expenses     = [];
  bool aiTyping = false;
  String lang = 'English', pdfTheme = 'Ocean Blue', mode = 'local';

  TripProvider() { _init(); }

  // ── Init — called on app start ──────────────────────────────────────────────
  Future<void> _init() async {
    // Do NOT load sub here — it's user-specific and will be loaded in setUser
    // Loading it here causes all users on the same device to share one plan
    sub     = null;
    visited = await _db.getVisited();
    history = await _db.getTripHistory();
    final t = await _db.activeTrip(userId: _userId);
    if (t != null) await _load(t);
    ready = true;
    notifyListeners();
  }

  /// Call this from AuthProvider after successful login so trips are
  /// filtered to this user. Pass null on sign-out.
  Future<void> setUser(String? uid) async {
    _userId = uid;
    if (uid != null) {
      // Touch last_seen locally and in Firestore
      await _db.touchUser(uid);
      await _fs.touchUser(uid);

      // Load user profile from SQLite
      _userProfile = await _db.getUser(uid);

      // ── Restore subscription from Firestore only ──────────────────────────
      // IMPORTANT: Always start with null and only restore from Firestore
      // Never read from SQLite sub table — it's not per-user and will bleed
      // between accounts on the same device
      sub = null;
      final cloudPlan = await _fs.restoreSub(uid);
      if (cloudPlan != null) {
        // Restore to local SQLite for offline use
        await _db.activate(cloudPlan);
        sub = await _db.getSub();
        // Silently migrate old nested format to new flat format
        _fs.migrateSub(uid, cloudPlan).catchError((_) {});
      }

      // Reload trip for this specific user
      final t = await _db.activeTrip(userId: uid);
      // Retry any pending Firestore sub sync from a previous failed purchase
      final pending = await _db.getPendingSubSync();
      if (pending != null) {
        try {
          await _fs.saveSub(uid, pending);
          await _db.clearPendingSubSync();
          print('[wandr] pending sub sync SUCCESS ✅ plan: $pending');
        } catch (_) {
          print('[wandr] pending sub sync still failing — will retry next launch');
        }
      }

      // Always reload visited countries for this user
      visited = await _db.getVisited();
      // If SQLite visited is empty, restore from Firestore cloud backup
      if (visited.isEmpty) {
        try {
          final cloudVisited = await _fs.restoreVisited(uid);
          for (final v in cloudVisited) {
            await _db.addVisited(VisitedCountry.fromMap(v));
          }
          if (cloudVisited.isNotEmpty) visited = await _db.getVisited();
        } catch (_) {}
      }

      if (t != null) {
        await _load(t);
        // Run buddy name fix AFTER profile is loaded (in case _load ran before profile)
        await _fixOrganizerName();
      } else {
        // No active trip for this user — clear trip state only
        trip    = null;
        dest    = null;
        itin    = [];
        checks  = [];
        docs    = [];
        buddies = [];
        aiMsgs  = [];
        hotels  = [];
      }
    } else {
      // Sign out — clear in-memory state only; all data stays safe in SQLite
      // and will be reloaded when the user logs back in
      sub     = null;
      await _db.clearSub();
      trip    = null;
      dest    = null;
      itin    = [];
      checks  = [];
      docs    = [];
      buddies = [];
      aiMsgs  = [];
      hotels  = [];
      visited = [];
    }
    notifyListeners();
  }

  Future<void> _load(Trip t) async {
    trip = t;
    mode = t.mode;
    dest = kDests.where((d) => d.id == t.destId).firstOrNull;
    final r = await Future.wait([
      _db.getItin(t.id!),
      _db.getChecks(t.id!),
      _db.getDocs(t.id!),
      _db.getBuddies(t.id!),
      _db.getAIMsgs(t.id!),
      _db.getHotels(t.id!),
      _db.getPacking(t.id!),
      _db.getExpenses(t.id!),
    ]);
    itin         = r[0] as List<ItinItem>;
    checks       = r[1] as List<CheckItem>;
    docs         = r[2] as List<TravelDoc>;
    buddies      = r[3] as List<Buddy>;
    aiMsgs       = r[4] as List<AiMsg>;
    hotels       = r[5] as List<HotelEntry>;
    packingItems = r[6] as List<PackingItem>;
    expenses     = r[7] as List<GroupExpense>;

    // ── Fix old Maria Santos / Pedro Cruz placeholder ─────────────────────
    // If the first buddy is a placeholder name and we know the real user,
    // update it to the actual logged-in user's name
    if (buddies.isNotEmpty && _userProfile != null) {
      final organizer = buddies[0];
      const oldNames = ['Maria Santos', 'Pedro Cruz', 'Wanderer'];
      final isPlaceholder = oldNames.contains(organizer.name) ||
        organizer.name == 'Wanderer';
      final realName = _userProfile!.name;
      if (isPlaceholder && realName.isNotEmpty && organizer.id != null) {
        await _db.updateBuddyName(organizer.id!, realName);
        buddies[0] = Buddy(
          id: organizer.id, tripId: organizer.tripId,
          name: realName, bgHex: organizer.bgHex,
          fgHex: organizer.fgHex, status: organizer.status,
        );
      }
    }
  }

  // ── Fix organizer buddy name ────────────────────────────────────────────────
  Future<void> _fixOrganizerName() async {
    if (buddies.isEmpty || _userProfile == null) return;
    final organizer = buddies[0];
    const oldNames = ['Maria Santos', 'Pedro Cruz', 'Wanderer'];
    final isPlaceholder = oldNames.contains(organizer.name) || organizer.name.isEmpty;
    final realName = _userProfile!.name;
    if (isPlaceholder && realName.isNotEmpty && organizer.id != null) {
      await _db.updateBuddyName(organizer.id!, realName);
      buddies[0] = Buddy(
        id: organizer.id, tripId: organizer.tripId,
        name: realName, bgHex: organizer.bgHex,
        fgHex: organizer.fgHex, status: organizer.status,
      );
      notifyListeners();
    }
  }

  // ── Destination / mode ──────────────────────────────────────────────────────

  // ── Free tier limit — 1 trip only ──────────────────────────────────────────
  static const kFreeTripLimit = 1;
  bool _tripLimitReached = false;
  bool get tripLimitReached => _tripLimitReached;

  Future<bool> canCreateTrip() async {
    if (isPro) return true; // Pro users have unlimited trips
    final count = await _db.getTripCount(_userId);
    return count < kFreeTripLimit;
  }

  Future<void> selectDest(Dest d) async {
    if (trip != null && trip!.destId == d.id && trip!.mode == mode) return;

    // Check free tier trip limit
    if (!isPro) {
      final count = await _db.getTripCount(_userId);
      if (count >= kFreeTripLimit && trip == null) {
        // Already has a trip and not Pro — block and notify
        _tripLimitReached = true;
        notifyListeners();
        return;
      }
    }
    _tripLimitReached = false;

    // Pass userId so the new trip is linked to the current user
    await _db.createTrip(d.id, d.name, d.flag, mode, userId: _userId, userName: _userProfile?.name);
    final t = await _db.activeTrip(userId: _userId);
    if (t != null) await _load(t);
    notifyListeners();
  }

  Future<void> setMode(String m) async {
    mode = m;
    final dests = kDests.where((d) => d.mode == m).toList();
    if (dests.isNotEmpty) await selectDest(dests.first);
    else notifyListeners();
  }

  // ── Trip settings ───────────────────────────────────────────────────────────

  Future<void> setNights(int n) async {
    if (trip == null) return;
    await _db.setNights(trip!.id!, n);
    trip = trip!.copyWith(nights: n);
    notifyListeners();
  }
  Future<void> setDate(String d) async {
    if (trip == null) return;
    await _db.setDate(trip!.id!, d);
    trip = trip!.copyWith(date: d);
    notifyListeners();
  }
  Future<void> setCustomAccom(double? v) async {
    if (trip == null) return;
    await _db.setCustomAccom(trip!.id!, v);
    trip = trip!.copyWith(customAccom: v);
    notifyListeners();
  }
  Future<void> setCustomFood(double? v) async {
    if (trip == null) return;
    await _db.setCustomFood(trip!.id!, v);
    trip = trip!.copyWith(customFood: v);
    notifyListeners();
  }
  Future<void> setCustomTransport(double? v) async {
    if (trip == null) return;
    await _db.setCustomTransport(trip!.id!, v);
    trip = trip!.copyWith(customTransport: v);
    notifyListeners();
  }

  Future<void> setCustomFlights(double? v) async {
    if (trip == null) return;
    await _db.setCustomFlights(trip!.id!, v);
    trip = trip!.copyWith(customFlights: v);
    notifyListeners();
  }

  // ── Activities ──────────────────────────────────────────────────────────────

  bool isAdded(int id) => itin.any((i) => i.actId == id);

  Future<void> toggleAct(Act a) async {
    if (trip == null) return;
    if (isAdded(a.id)) {
      await _db.rmAct(trip!.id!, a.id);
      itin.removeWhere((i) => i.actId == a.id);
    } else {
      await _db.addAct(trip!.id!, a);
      itin = await _db.getItin(trip!.id!);
    }
    notifyListeners();
  }

  Future<void> reorder(int old, int nw) async {
    if (trip == null) return;
    final adj  = nw > old ? nw - 1 : nw;
    final item = itin.removeAt(old);
    itin.insert(adj, item);
    await _db.reorder(trip!.id!, itin);
    notifyListeners();
  }

  Future<void> moveItinItemToDay(ItinItem item, int day) async {
    if (item.id == null) return;
    await _db.setItinDay(item.id!, day);
    final i = itin.indexWhere((x) => x.id == item.id);
    if (i != -1) {
      itin[i] = ItinItem(
        id: item.id, tripId: item.tripId, actId: item.actId,
        name: item.name, icon: item.icon, meta: item.meta,
        cost: item.cost, transportCost: item.transportCost,
        costLabel: item.costLabel, cat: item.cat,
        day: day, time: item.time, sortOrder: item.sortOrder,
      );
    }
    notifyListeners();
  }

  // ── Checklist ───────────────────────────────────────────────────────────────

  Future<void> toggleCheck(int id, bool v) async {
    await _db.toggleCheck(id, v);
    final i = checks.indexWhere((x) => x.id == id);
    if (i != -1) checks[i] = checks[i].toggle(v);
    notifyListeners();
  }
  Future<void> addCheck(String l) async {
    if (trip == null) return;
    await _db.addCheck(trip!.id!, l);
    checks = await _db.getChecks(trip!.id!);
    notifyListeners();
  }
  Future<void> delCheck(int id) async {
    await _db.delCheck(id);
    checks.removeWhere((c) => c.id == id);
    notifyListeners();
  }

  // ── Documents ───────────────────────────────────────────────────────────────

  Future<void> uploadDoc(TravelDoc d) async {
    if (trip == null) return;
    final id = await _db.addDoc(trip!.id!, d);
    docs.insert(0, TravelDoc(
      id: id, tripId: trip!.id!,
      fileName: d.fileName, uri: d.uri, size: d.size,
    ));
    notifyListeners();
  }
  Future<void> delDoc(int id) async {
    await _db.delDoc(id);
    docs.removeWhere((d) => d.id == id);
    notifyListeners();
  }

  // ── Buddies ─────────────────────────────────────────────────────────────────

  Future<void> addBuddy(String name) async {
    if (trip == null) return;
    await _db.addBuddy(trip!.id!, name);
    buddies = await _db.getBuddies(trip!.id!);
    await _saveAI(
      '$name just joined your Wandr trip! I can help coordinate requirements, '
      'transit tips, and travel advice for your whole crew.',
      isBot: true,
    );
    notifyListeners();
  }
  Future<void> delBuddy(int id) async {
    await _db.delBuddy(id);
    buddies.removeWhere((b) => b.id == id);
    notifyListeners();
  }

  // ── AI chat ─────────────────────────────────────────────────────────────────

  Future<void> sendMsg(String text) async {
    if (trip == null) return;
    await _db.saveAIMsg(trip!.id!, text, isBot: false);
    aiMsgs.add(AiMsg(text: text, isBot: false));
    aiTyping = true;
    notifyListeners();
    await Future.delayed(const Duration(milliseconds: 900));
    await _saveAI(WandrAI.reply(text, dest?.name ?? '', mode), isBot: true);
  }
  Future<void> _saveAI(String text, {bool isBot = true}) async {
    if (trip == null) return;
    await _db.saveAIMsg(trip!.id!, text, isBot: isBot);
    aiMsgs.add(AiMsg(text: text, isBot: isBot));
    aiTyping = false;
    notifyListeners();
  }

  // ── Hotels ──────────────────────────────────────────────────────────────────

  Future<void> addHotel(HotelEntry h) async {
    if (trip == null) return;
    final id = await _db.addHotel(trip!.id!, h);
    hotels.insert(0, HotelEntry(
      id: id, tripId: trip!.id!, name: h.name,
      location: h.location, stars: h.stars, pricePerNight: h.pricePerNight,
    ));
    notifyListeners();
  }
  Future<void> updateHotel(int id, HotelEntry h) async {
    await _db.updateHotel(id, h);
    final i = hotels.indexWhere((x) => x.id == id);
    if (i != -1) hotels[i] = HotelEntry(
      id: id, tripId: h.tripId, name: h.name,
      location: h.location, stars: h.stars, pricePerNight: h.pricePerNight,
    );
    notifyListeners();
  }
  Future<void> delHotel(int id) async {
    await _db.delHotel(id);
    hotels.removeWhere((h) => h.id == id);
    notifyListeners();
  }

  // ── Countries visited ───────────────────────────────────────────────────────

  Future<void> addVisited(String name, String flag, String code,
      {String? notes, double? totalSpent}) async {
    final v = VisitedCountry(
      name: name, flag: flag, code: code,
      visitedAt: DateTime.now().toIso8601String(), notes: notes, totalSpent: totalSpent,
    );
    final id = await _db.addVisited(v);
    visited.insert(0, VisitedCountry(
      id: id, name: name, flag: flag, code: code,
      visitedAt: v.visitedAt, notes: notes, totalSpent: totalSpent,
    ));
    // Sync to Firestore for cross-device persistence
    _syncVisitedToCloud();
    notifyListeners();
  }
  Future<void> delVisited(int id) async {
    await _db.delVisited(id);
    visited.removeWhere((v) => v.id == id);
    _syncVisitedToCloud();
    notifyListeners();
  }
  Future<void> updateVisitedNotes(int id, String notes) async {
    await _db.updateVisitedNotes(id, notes);
    final i = visited.indexWhere((v) => v.id == id);
    if (i != -1) {
      final v = visited[i];
      visited[i] = VisitedCountry(
        id: v.id, name: v.name, flag: v.flag, code: v.code,
        visitedAt: v.visitedAt, notes: notes, totalSpent: v.totalSpent, nights: v.nights,
      );
    }
    notifyListeners();
  }

  // Full update with named params — matches _EditCountrySheet signature
  Future<void> updateVisited(int id, {String? name, String? flag, String? notes,
      double? totalSpent, int? nights, String? visitedAt}) async {
    await _db.updateVisited(id,
      name: name, flag: flag, notes: notes,
      totalSpent: totalSpent, nights: nights, visitedAt: visitedAt);
    final i = visited.indexWhere((v) => v.id == id);
    if (i != -1) {
      final v = visited[i];
      visited[i] = VisitedCountry(
        id: v.id,
        name:       name      ?? v.name,
        flag:       flag      ?? v.flag,
        code:       v.code,
        visitedAt:  visitedAt ?? v.visitedAt,
        notes:      notes     ?? v.notes,
        totalSpent: totalSpent?? v.totalSpent,
        nights:     nights    ?? v.nights,
      );
    }
    _syncVisitedToCloud();
    notifyListeners();
  }
  void _syncVisitedToCloud() {
    final uid = _userId;
    if (uid == null || uid.isEmpty) return;
    // Fire and forget — don't await to avoid blocking UI
    _fs.saveVisited(uid, visited.map((v) => v.toMap()).toList()).catchError((_) {});
  }

  bool hasVisited(String code) => visited.any((v) => v.code == code);

  // ── Trip History ────────────────────────────────────────────────────────────
  Future<void> saveTripToHistory() async {
    if (trip == null || dest == null) return;
    final b = budget;
    if (b == null) return;
    await _db.addTripHistory(TripHistory(
      destName: dest!.name,
      destFlag: dest!.flag,
      mode: mode,
      date: trip!.date,
      nights: trip!.nights,
      totalSpent: b.total,
      acts: b.acts,
      accom: b.accom,
      transport: b.transport,
      food: b.food,
      misc: b.misc,
    ));
    history = await _db.getTripHistory();
    if (trip?.id != null) {
      // packingItems and expenses already loaded in _load() on startup
    }
    notifyListeners();
  }

  Future<void> delHistory(int id) async {
    await _db.delTripHistory(id);
    history.removeWhere((h) => h.id == id);
    notifyListeners();
  }

  // ── Subscription ────────────────────────────────────────────────────────────

  Future<void> subscribe(String plan) async {
    // plan: 'lifetime_early' | 'lifetime'
    final planKey = plan;

    // 1. Save to local SQLite first — this always works even if offline
    // activate() stores both the canonical plan ('lifetime') and plan_key ('lifetime_early')
    await _db.activate(planKey);

    // 2. Save to Firestore with retry (3 attempts, 2s apart)
    String? uid = _userId;
    if (uid == null || uid.isEmpty) {
      uid = FirebaseAuth.instance.currentUser?.uid;
    }

    if (uid != null && uid.isNotEmpty) {
      bool saved = false;
      for (int attempt = 1; attempt <= 3; attempt++) {
        try {
          await _fs.saveSub(uid, planKey);
          saved = true;
          print('[wandr] subscribe — Firestore save SUCCESS ✅ (attempt $attempt)');
          break;
        } catch (e) {
          print('[wandr] subscribe — Firestore attempt $attempt failed: $e');
          if (attempt < 3) await Future.delayed(const Duration(seconds: 2));
        }
      }
      if (!saved) {
        // Store uid+plan locally so we can retry on next app open
        await _db.savePendingSubSync(uid, planKey);
        print('[wandr] subscribe — saved pending sync for retry on next launch');
      }
    } else {
      print('[wandr] subscribe — WARNING: No uid — sub saved locally only');
    }

    // 3. Reload sub so isPro reflects immediately
    sub = await _db.getSub();
    notifyListeners();
  }
  bool get isPro => sub?.isPro ?? false;

  // ── Auto-gen ────────────────────────────────────────────────────────────────

  Future<void> autoGen(String type, String pace, double maxBudget, int days) async {
    if (trip == null || dest == null || trip!.id == null) return;
    final tid = trip!.id!;
    // Update nights first
    await _db.setNights(tid, days);
    trip = trip!.copyWith(nights: days);
    // Clear entire itinerary for this trip in one shot (avoids nullable actId issues)
    await _db.clearItin(tid);
    itin.clear();
    // Build activity pool: primary type first, then culture/entertainment/food as filler
    final primary   = dest!.acts.where((a) => a.cat == type).toList();
    final secondary = dest!.acts.where((a) => a.cat != type &&
        (a.cat == 'culture' || a.cat == 'entertainment' || a.cat == 'food')).toList();
    final pool   = [...primary, ...secondary];
    final perDay = pace == 'packed' ? 3 : pace == 'balanced' ? 2 : 1;
    final target = days * perDay;
    int added    = 0;
    for (final a in pool) {
      if (added >= target) break;
      final costPHP = mode == 'intl' ? a.cost * dest!.phpPerUnit : a.cost;
      if (costPHP > maxBudget && a.cost > 0) continue;
      await _db.addAct(tid, a);
      added++;
    }
    itin = await _db.getItin(tid);
    notifyListeners();
  }

  // ── Budget ──────────────────────────────────────────────────────────────────

  Budget? get budget {
    if (dest == null || trip == null) return null;
    final rate = mode == 'intl' ? dest!.phpPerUnit : 1.0;

    // Activities cost — from itin only
    final actCost     = itin.fold(0.0, (s, i) => s + i.cost * rate);
    final transitCost = itin.fold(0.0, (s, i) => s + i.transportCost * rate);

    // All values start at 0 — only show what the user has explicitly entered
    // or what comes directly from added activities
    return Budget(
      acts:      actCost,
      accom:     trip!.customAccom ?? 0,       // 0 until user sets it
      transport: trip!.customTransport ?? transitCost, // from activities only
      food:      trip!.customFood ?? 0,         // 0 until user sets it
      misc:      0,                             // 0 until user sets it
      flights:   trip!.customFlights ?? 0,
    );
  }

  // ── Helpers ─────────────────────────────────────────────────────────────────

  int get checksDone  => checks.where((c) => c.checked).length;
  int get pendingReq  => checks.where((c) => c.required && !c.checked).length;
  void setLang(String l)     { lang = l;      notifyListeners(); }
  void setPdfTheme(String t) { pdfTheme = t;  notifyListeners(); }
  List<Dest> get modeDests   => kDests.where((d) => d.mode == mode).toList();
  // ── Packing List ──────────────────────────────────────────────────────────
  Future<void> savePacking(List<PackingItem> items) async {
    packingItems = items;
    if (trip?.id != null) await _db.savePacking(items, trip!.id!);
    notifyListeners();
  }
  Future<void> togglePackingItem(int id, bool checked) async {
    final idx = packingItems.indexWhere((i) => i.id == id);
    if (idx != -1) packingItems[idx] = packingItems[idx].copyWith(checked: checked);
    await _db.togglePacking(id, checked);
    notifyListeners();
  }

  // ── Group Expenses ────────────────────────────────────────────────────────
  Future<void> addExpense(GroupExpense e) async {
    final id = await _db.addExpense(GroupExpense(
      tripId: trip?.id, description: e.description, paidBy: e.paidBy,
      amount: e.amount, currency: e.currency, splitAmong: e.splitAmong));
    if (trip?.id != null) expenses = await _db.getExpenses(trip!.id!);
    notifyListeners();
  }
  Future<void> deleteExpense(int id) async {
    await _db.deleteExpense(id);
    expenses.removeWhere((e) => e.id == id);
    notifyListeners();
  }

  Future<void> addCustomItinItem(ItinItem item) async {
    if (trip == null) return;
    await _db.addItinItem(ItinItem(
      tripId: trip!.id, actId: item.actId,
      name: item.name, icon: item.icon, meta: item.meta,
      cost: item.cost, transportCost: 0,
      costLabel: item.costLabel, cat: item.cat, day: 1,
      sortOrder: itin.length,
    ));
    itin = await _db.getItin(trip!.id!);
    notifyListeners();
  }

  // Alias used by plan_screen for both custom and regular itin item removal
  Future<void> removeItinItem(ItinItem item) async => removeCustomItinItem(item);

  Future<void> removeCustomItinItem(ItinItem item) async {
    if (item.id == null) return;
    await _db.removeItinById(item.id!);
    itin.removeWhere((i) => i.id == item.id);
    notifyListeners();
  }

}
