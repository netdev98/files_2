import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/models.dart';
import '../data/destinations.dart';

class WDB {
  static final WDB _i = WDB._();
  static Database? _db;
  WDB._();
  factory WDB() => _i;
  Future<Database> get db async => _db ??= await _open();

  Future<Database> _open() async {
    final p = join(await getDatabasesPath(), 'wandr_v2.db');
    return openDatabase(p, version: 5,
      onCreate: (db, _) async {
        // ── users table (NEW) ───────────────────────────────────────────────
        await db.execute('''
          CREATE TABLE users(
            uid        TEXT PRIMARY KEY,
            name       TEXT NOT NULL,
            email      TEXT,
            phone      TEXT,
            photo      TEXT,
            provider   TEXT,
            created_at TEXT DEFAULT (datetime('now')),
            last_seen  TEXT DEFAULT (datetime('now'))
          )
        ''');

        // ── trips — now includes user_id (NEW column) ───────────────────────
        await db.execute('''
          CREATE TABLE trips(
            id               INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id          TEXT,
            dest_id          INTEGER NOT NULL,
            dest_name        TEXT NOT NULL,
            dest_flag        TEXT NOT NULL,
            mode             TEXT NOT NULL DEFAULT 'local',
            date             TEXT,
            nights           INTEGER DEFAULT 5,
            custom_accom     REAL,
            custom_food      REAL,
            custom_transport REAL,
            created_at       TEXT DEFAULT (datetime('now'))
          )
        ''');

        await db.execute('CREATE TABLE itin(id INTEGER PRIMARY KEY AUTOINCREMENT,trip_id INTEGER NOT NULL,act_id INTEGER NOT NULL,name TEXT NOT NULL,icon TEXT NOT NULL,meta TEXT,cost REAL DEFAULT 0,transport_cost REAL DEFAULT 0,cost_label TEXT DEFAULT \'Free\',cat TEXT DEFAULT \'\',day INTEGER DEFAULT 1,time TEXT,sort_order INTEGER DEFAULT 0,UNIQUE(trip_id,act_id))');
        await db.execute('CREATE TABLE checks(id INTEGER PRIMARY KEY AUTOINCREMENT,trip_id INTEGER,label TEXT NOT NULL,required INTEGER DEFAULT 0,checked INTEGER DEFAULT 0)');
        await db.execute('CREATE TABLE docs(id INTEGER PRIMARY KEY AUTOINCREMENT,trip_id INTEGER,file_name TEXT NOT NULL,file_uri TEXT,file_size TEXT,uploaded_at TEXT DEFAULT (datetime(\'now\')))');
        await db.execute('CREATE TABLE buddies(id INTEGER PRIMARY KEY AUTOINCREMENT,trip_id INTEGER,name TEXT NOT NULL,email TEXT,status TEXT DEFAULT \'online\',bg_hex TEXT DEFAULT \'#EBF0FF\',fg_hex TEXT DEFAULT \'#1B4DFF\')');
        await db.execute('CREATE TABLE ai_msgs(id INTEGER PRIMARY KEY AUTOINCREMENT,trip_id INTEGER,text TEXT NOT NULL,is_bot INTEGER DEFAULT 1,sent_at TEXT DEFAULT (datetime(\'now\')))');
        await db.execute('CREATE TABLE hotels(id INTEGER PRIMARY KEY AUTOINCREMENT,trip_id INTEGER,name TEXT NOT NULL,location TEXT,stars TEXT DEFAULT \'3 stars\',price_per_night REAL DEFAULT 0)');
        await db.execute('CREATE TABLE visited(id INTEGER PRIMARY KEY AUTOINCREMENT,name TEXT NOT NULL,flag TEXT NOT NULL,code TEXT NOT NULL,visited_at TEXT,notes TEXT,total_spent REAL,nights INTEGER,added_at TEXT DEFAULT (datetime(\'now\')))');
        await db.execute('CREATE TABLE sub(id INTEGER PRIMARY KEY AUTOINCREMENT,plan TEXT,plan_key TEXT,expires_at TEXT)');
        await db.execute('CREATE TABLE pending_sync(id INTEGER PRIMARY KEY AUTOINCREMENT,uid TEXT,plan TEXT,created_at TEXT DEFAULT (datetime(\'now\')))');

        await db.execute('CREATE TABLE packing(id INTEGER PRIMARY KEY AUTOINCREMENT,trip_id INTEGER,label TEXT NOT NULL,category TEXT DEFAULT \'General\',checked INTEGER DEFAULT 0)');
        await db.execute('CREATE TABLE expenses(id INTEGER PRIMARY KEY AUTOINCREMENT,trip_id INTEGER,description TEXT NOT NULL,paid_by TEXT NOT NULL,amount REAL DEFAULT 0,currency TEXT DEFAULT \'PHP\',split_among TEXT,created_at TEXT DEFAULT (datetime(\'now\')))');
      await db.execute('CREATE TABLE trip_history(id INTEGER PRIMARY KEY AUTOINCREMENT,dest_name TEXT NOT NULL,dest_flag TEXT NOT NULL,mode TEXT NOT NULL DEFAULT \'local\',date TEXT,nights INTEGER DEFAULT 5,total_spent REAL DEFAULT 0,acts REAL DEFAULT 0,accom REAL DEFAULT 0,transport REAL DEFAULT 0,food REAL DEFAULT 0,misc REAL DEFAULT 0,created_at TEXT DEFAULT (datetime(\'now\')))');
      await db.execute('CREATE TABLE IF NOT EXISTS flights(id INTEGER PRIMARY KEY AUTOINCREMENT,user_id TEXT,from_airport TEXT NOT NULL,to_airport TEXT NOT NULL,airline TEXT NOT NULL,flight_num TEXT DEFAULT \'\',booking_ref TEXT DEFAULT \'\',seat TEXT DEFAULT \'\',notes TEXT DEFAULT \'\',trip_type TEXT DEFAULT \'Roundtrip\',dep_date TEXT NOT NULL,dep_time TEXT,ret_date TEXT,ret_time TEXT,created_at TEXT DEFAULT (datetime(\'now\')))');        await db.insert('sub', {'plan': null});
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          // Migrate existing installs — add users table and user_id column
          await db.execute('''
            CREATE TABLE IF NOT EXISTS users(
              uid        TEXT PRIMARY KEY,
              name       TEXT NOT NULL,
              email      TEXT,
              phone      TEXT,
              photo      TEXT,
              provider   TEXT,
              created_at TEXT DEFAULT (datetime('now')),
              last_seen  TEXT DEFAULT (datetime('now'))
            )
          ''');
          // Add user_id to existing trips table without breaking existing data
          await db.execute(
            'ALTER TABLE trips ADD COLUMN user_id TEXT'
          );
          await db.execute(
            'CREATE TABLE IF NOT EXISTS trip_history(id INTEGER PRIMARY KEY AUTOINCREMENT,dest_name TEXT NOT NULL,dest_flag TEXT NOT NULL,mode TEXT NOT NULL DEFAULT \'local\',date TEXT,nights INTEGER DEFAULT 5,total_spent REAL DEFAULT 0,acts REAL DEFAULT 0,accom REAL DEFAULT 0,transport REAL DEFAULT 0,food REAL DEFAULT 0,misc REAL DEFAULT 0,created_at TEXT DEFAULT (datetime(\'now\')))'
          );
          try { await db.execute('ALTER TABLE visited ADD COLUMN total_spent REAL'); } catch(_) {}
          try { await db.execute('ALTER TABLE sub ADD COLUMN plan_key TEXT'); } catch(_) {}
          try { await db.execute('CREATE TABLE IF NOT EXISTS pending_sync(id INTEGER PRIMARY KEY AUTOINCREMENT,uid TEXT,plan TEXT,created_at TEXT DEFAULT (datetime(\'now\')))'); } catch(_) {}
          try { await db.execute('ALTER TABLE visited ADD COLUMN nights INTEGER'); } catch(_) {}
        }
        if (oldVersion < 3) {
          await db.execute('CREATE TABLE IF NOT EXISTS packing(id INTEGER PRIMARY KEY AUTOINCREMENT,trip_id INTEGER,label TEXT NOT NULL,category TEXT DEFAULT \'General\',checked INTEGER DEFAULT 0)');
          await db.execute('CREATE TABLE IF NOT EXISTS expenses(id INTEGER PRIMARY KEY AUTOINCREMENT,trip_id INTEGER,description TEXT NOT NULL,paid_by TEXT NOT NULL,amount REAL DEFAULT 0,currency TEXT DEFAULT \'PHP\',split_among TEXT,created_at TEXT DEFAULT (datetime(\'now\')))');
        }
        if (oldVersion < 4) {
          await db.execute('CREATE TABLE IF NOT EXISTS flights(id INTEGER PRIMARY KEY AUTOINCREMENT,user_id TEXT,from_airport TEXT NOT NULL,to_airport TEXT NOT NULL,airline TEXT NOT NULL,flight_num TEXT DEFAULT \'\',booking_ref TEXT DEFAULT \'\',seat TEXT DEFAULT \'\',notes TEXT DEFAULT \'\',trip_type TEXT DEFAULT \'Roundtrip\',dep_date TEXT NOT NULL,dep_time TEXT,ret_date TEXT,ret_time TEXT,created_at TEXT DEFAULT (datetime(\'now\')))');
        }
        if (oldVersion < 5) {
          try { await db.execute('ALTER TABLE itin ADD COLUMN cat TEXT DEFAULT \'\''); } catch(_) {}
        }
      },
    );
  }

  // ── User CRUD (NEW) ─────────────────────────────────────────────────────────

  /// Call this right after every successful login (Google, OTP, demo)
  Future<void> upsertUser(UserProfile u) async {
    await (await db).insert('users', {
      'uid':        u.uid,
      'name':       u.name,
      'email':      u.email,
      'phone':      u.phone,
      'photo':      u.photo,
      'provider':   u.provider,
      'last_seen':  DateTime.now().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// Load saved profile by Firebase UID
  Future<UserProfile?> getUser(String uid) async {
    final rows = await (await db).query(
      'users', where: 'uid = ?', whereArgs: [uid], limit: 1,
    );
    return rows.isEmpty ? null : UserProfile.fromMap(rows.first);
  }

  /// Update last_seen timestamp on every app open
  Future<void> touchUser(String uid) async {
    await (await db).update('users',
      {'last_seen': DateTime.now().toIso8601String()},
      where: 'uid = ?', whereArgs: [uid],
    );
  }

  // ── Trips — now accepts optional userId ────────────────────────────────────

  Future<int> createTrip(int dId, String name, String flag, String mode,
      {String? userId, String? userName}) async {
    final d = await db;
    final id = await d.insert('trips', {
      'dest_id':   dId,
      'dest_name': name,
      'dest_flag': flag,
      'mode':      mode,
      'user_id':   userId,     // ← links trip to logged-in user
    });
    for (final c in kChecklist) {
      await d.insert('checks', {
        'trip_id':  id,
        'label':    c['label'],
        'required': c['required'] == true ? 1 : 0,
      });
    }
    // Seed the logged-in user as trip organizer (index 0 = organizer)
    if (userName != null && userName.isNotEmpty) {
      await d.insert('buddies', {
        'trip_id': id, 'name': userName,
        'bg_hex': '#EBF0FF', 'fg_hex': '#1B4DFF', 'status': 'online',
      });
    }
    await d.insert('ai_msgs', {
      'trip_id': id, 'text': WandrAI.greeting, 'is_bot': 1,
    });
    return id;
  }

  /// Get the most recent trip — optionally filtered by user
  Future<Trip?> activeTrip({String? userId}) async {
    final d = await db;
    if (userId != null) {
      // First try to find a trip belonging to this user
      final rows = await d.query('trips',
          where: 'user_id = ?', whereArgs: [userId],
          orderBy: 'created_at DESC', limit: 1);
      if (rows.isNotEmpty) return Trip.fromMap(rows.first);
      // Fallback: claim any legacy trip with no user_id and assign it to this user
      final legacy = await d.query('trips',
          where: 'user_id IS NULL',
          orderBy: 'created_at DESC', limit: 1);
      if (legacy.isNotEmpty) {
        final id = legacy.first['id'] as int;
        await d.update('trips', {'user_id': userId}, where: 'id=?', whereArgs: [id]);
        return Trip.fromMap({...legacy.first, 'user_id': userId});
      }
      return null;
    }
    final rows = await d.query('trips', orderBy: 'created_at DESC', limit: 1);
    return rows.isEmpty ? null : Trip.fromMap(rows.first);
  }

  Future<void> setDate(int id, String d) async =>
      (await db).update('trips', {'date': d}, where: 'id=?', whereArgs: [id]);
  Future<void> setNights(int id, int n) async =>
      (await db).update('trips', {'nights': n}, where: 'id=?', whereArgs: [id]);
  Future<void> setCustomAccom(int id, double? v) async =>
      (await db).update('trips', {'custom_accom': v}, where: 'id=?', whereArgs: [id]);
  Future<void> setCustomFood(int id, double? v) async =>
      (await db).update('trips', {'custom_food': v}, where: 'id=?', whereArgs: [id]);
  Future<void> setCustomTransport(int id, double? v) async =>
      (await db).update('trips', {'custom_transport': v}, where: 'id=?', whereArgs: [id]);

  // ── All remaining methods unchanged ────────────────────────────────────────

  Future<void> addAct(int tid, Act a) async {
    await (await db).insert('itin', {
      'trip_id': tid, 'act_id': a.id, 'name': a.name, 'icon': a.icon,
      'meta': a.meta, 'cost': a.cost, 'transport_cost': a.transportCost,
      'cost_label': a.costLabel, 'cat': a.cat, 'day': a.day, 'time': a.time,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> clearItin(int tid) async =>
      (await db).delete('itin', where: 'trip_id=?', whereArgs: [tid]);

  Future<void> setItinDay(int itinId, int day) async =>
      (await db).update('itin', {'day': day}, where: 'id=?', whereArgs: [itinId]);

  Future<void> rmAct(int tid, int? aid) async {
    if (aid == null) return;
    await (await db).delete('itin', where: 'trip_id=? AND act_id=?', whereArgs: [tid, aid]);
  }
  Future<List<ItinItem>> getItin(int tid) async {
    final r = await (await db).query('itin',
        where: 'trip_id=?', whereArgs: [tid], orderBy: 'day ASC,sort_order ASC');
    return r.map(ItinItem.fromMap).toList();
  }
  Future<int> addItinItem(ItinItem item) async {
    return (await db).insert('itin', item.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> reorder(int tid, List<ItinItem> items) async {
    final d = await db;
    for (int i = 0; i < items.length; i++) {
      await d.update('itin', {'sort_order': i},
          where: 'id=?', whereArgs: [items[i].id]);
    }
  }

  Future<List<CheckItem>> getChecks(int tid) async {
    final r = await (await db).query('checks',
        where: 'trip_id=?', whereArgs: [tid], orderBy: 'required DESC,id ASC');
    return r.map(CheckItem.fromMap).toList();
  }
  Future<void> toggleCheck(int id, bool v) async =>
      (await db).update('checks', {'checked': v ? 1 : 0}, where: 'id=?', whereArgs: [id]);
  Future<void> addCheck(int tid, String l) async =>
      (await db).insert('checks', {'trip_id': tid, 'label': l, 'required': 0});
  Future<void> delCheck(int id) async =>
      (await db).delete('checks', where: 'id=?', whereArgs: [id]);

  Future<int> addDoc(int tid, TravelDoc d) async =>
      (await db).insert('docs', {
        'trip_id': tid, 'file_name': d.fileName,
        'file_uri': d.uri, 'file_size': d.size,
      });
  Future<List<TravelDoc>> getDocs(int tid) async {
    final r = await (await db).query('docs',
        where: 'trip_id=?', whereArgs: [tid], orderBy: 'uploaded_at DESC');
    return r.map(TravelDoc.fromMap).toList();
  }
  Future<void> delDoc(int id) async =>
      (await db).delete('docs', where: 'id=?', whereArgs: [id]);

  Future<List<Buddy>> getBuddies(int tid) async {
    final r = await (await db).query('buddies', where: 'trip_id=?', whereArgs: [tid]);
    return r.map(Buddy.fromMap).toList();
  }
  Future<int> addBuddy(int tid, String name) async {
    final d = await db;
    final count = Sqflite.firstIntValue(
        await d.rawQuery('SELECT COUNT(*) FROM buddies WHERE trip_id=?', [tid])) ?? 0;
    const bgColors = ['#EBF0FF','#FFF1E6','#E0F5F3','#F0EBFF','#FFF3CC'];
    const fgColors = ['#1B4DFF','#7A3010','#006B5F','#3A256A','#7A4800'];
    final idx = count % bgColors.length;
    return d.insert('buddies', {'trip_id': tid, 'name': name,
      'bg_hex': bgColors[idx], 'fg_hex': fgColors[idx]});
  }
  Future<void> delBuddy(int id) async =>
      (await db).delete('buddies', where: 'id=?', whereArgs: [id]);

  Future<void> updateBuddyName(int id, String name) async =>
      (await db).update('buddies', {'name': name}, where: 'id=?', whereArgs: [id]);

  Future<List<AiMsg>> getAIMsgs(int tid) async {
    final r = await (await db).query('ai_msgs',
        where: 'trip_id=?', whereArgs: [tid], orderBy: 'sent_at ASC');
    return r.map((x) => AiMsg(text: x['text'] as String, isBot: (x['is_bot'] as int) == 1)).toList();
  }
  Future<void> saveAIMsg(int tid, String text, {bool isBot = true}) async =>
      (await db).insert('ai_msgs', {'trip_id': tid, 'text': text, 'is_bot': isBot ? 1 : 0});

  Future<List<HotelEntry>> getHotels(int tid) async {
    final r = await (await db).query('hotels', where: 'trip_id=?', whereArgs: [tid]);
    return r.map(HotelEntry.fromMap).toList();
  }
  Future<int> addHotel(int tid, HotelEntry h) async =>
      (await db).insert('hotels', {
        'trip_id': tid, 'name': h.name,
        'location': h.location, 'stars': h.stars, 'price_per_night': h.pricePerNight,
      });
  Future<void> updateHotel(int id, HotelEntry h) async =>
      (await db).update('hotels', {
        'name': h.name, 'location': h.location,
        'stars': h.stars, 'price_per_night': h.pricePerNight,
      }, where: 'id=?', whereArgs: [id]);
  Future<void> delHotel(int id) async =>
      (await db).delete('hotels', where: 'id=?', whereArgs: [id]);

  Future<List<VisitedCountry>> getVisited() async {
    final r = await (await db).query('visited', orderBy: 'added_at DESC');
    return r.map(VisitedCountry.fromMap).toList();
  }
  Future<int> addVisited(VisitedCountry v) async =>
      (await db).insert('visited', v.toMap());
  Future<void> delVisited(int id) async =>
      (await db).delete('visited', where: 'id=?', whereArgs: [id]);
  Future<void> updateVisited(int id, {String? name, String? flag, String? notes, double? totalSpent, int? nights, String? visitedAt}) async {
    final data = <String, dynamic>{};
    if (name      != null) data['name']       = name;
    if (flag      != null) data['flag']       = flag;
    if (notes     != null) data['notes']      = notes;
    if (totalSpent!= null) data['total_spent']= totalSpent;
    if (nights    != null) data['nights']     = nights;
    if (visitedAt != null) data['visited_at'] = visitedAt;
    if (data.isEmpty) return;
    await (await db).update('visited', data, where: 'id=?', whereArgs: [id]);
  }
  Future<void> updateVisitedNotes(int id, String notes) async =>
      (await db).update('visited', {'notes': notes}, where: 'id=?', whereArgs: [id]);

  // ── Trip History ───────────────────────────────────────────────────────────
  Future<int> addTripHistory(TripHistory h) async =>
      (await db).insert('trip_history', h.toMap());

  Future<List<TripHistory>> getTripHistory() async {
    final r = await (await db).query('trip_history', orderBy: 'created_at DESC');
    return r.map(TripHistory.fromMap).toList();
  }

  Future<void> delTripHistory(int id) async =>
      (await db).delete('trip_history', where: 'id=?', whereArgs: [id]);

  Future<SubPlan?> getSub() async {
    final r = await (await db).query('sub', limit: 1);
    return r.isEmpty ? null : SubPlan.fromMap(r.first);
  }

  Future<int> getTripCount(String? userId) async {
    final r = await (await db).rawQuery(
      'SELECT COUNT(*) as count FROM trips WHERE user_id=?', [userId]);
    return (r.first['count'] as int?) ?? 0;
  }

  Future<void> clearSub() async {
    await (await db).update('sub', {'plan': null, 'expires_at': null}, where: 'id=1');
  }
  Future<void> activate(String plan) async {
    final now = DateTime.now();
    final isLifetime = plan == 'lifetime' || plan == 'lifetime_early' || plan == 'per_trip';
    final exp = isLifetime ? null : now.add(const Duration(days: 365));
    // Store 'lifetime' as the canonical activation key for isPro checks
    // Store the actual plan as plan_key for display (early bird vs full)
    final canonicalPlan = (plan == 'lifetime_early') ? 'lifetime' : plan;
    await (await db).update('sub', {
      'plan':       canonicalPlan,
      'plan_key':   plan,           // preserves 'lifetime_early' for display
      'expires_at': exp?.toIso8601String(),
    }, where: 'id=1');
  }
  // ── Packing List ──────────────────────────────────────────────────────────
  Future<List<PackingItem>> getPacking(int tripId) async {
    final rows = await (await db).query('packing', where: 'trip_id=?', whereArgs: [tripId]);
    return rows.map(PackingItem.fromMap).toList();
  }
  Future<void> savePacking(List<PackingItem> items, int tripId) async {
    final d = await db;
    await d.delete('packing', where: 'trip_id=?', whereArgs: [tripId]);
    for (final i in items) {
      await d.insert('packing', {...i.toMap(), 'trip_id': tripId});
    }
  }
  Future<void> togglePacking(int id, bool checked) async {
    await (await db).update('packing', {'checked': checked ? 1 : 0}, where: 'id=?', whereArgs: [id]);
  }

  // ── Group Expenses ────────────────────────────────────────────────────────
  Future<List<GroupExpense>> getExpenses(int tripId) async {
    final rows = await (await db).query('expenses', where: 'trip_id=?', whereArgs: [tripId], orderBy: 'created_at DESC');
    return rows.map(GroupExpense.fromMap).toList();
  }
  Future<int> addExpense(GroupExpense e) async {
    return await (await db).insert('expenses', e.toMap());
  }
  // ── Plan key (preserves early_bird vs lifetime distinction) ───────────────
  Future<void> activatePlanKey(String planKey) async =>
      (await db).update('sub', {'plan_key': planKey});

  Future<String?> getPlanKey() async {
    final rows = await (await db).query('sub', limit: 1);
    if (rows.isEmpty) return null;
    return rows.first['plan_key'] as String?;
  }

  // ── Pending Firestore sync (retry on next launch if purchase save failed) ──
  Future<void> savePendingSubSync(String uid, String plan) async {
    final d = await db;
    await d.delete('pending_sync'); // only keep latest
    await d.insert('pending_sync', {'uid': uid, 'plan': plan});
  }

  Future<String?> getPendingSubSync() async {
    final rows = await (await db).query('pending_sync', limit: 1);
    if (rows.isEmpty) return null;
    return rows.first['plan'] as String?;
  }

  Future<void> clearPendingSubSync() async =>
      (await db).delete('pending_sync');

  Future<void> deleteExpense(int id) async {
    await (await db).delete('expenses', where: 'id=?', whereArgs: [id]);
  }

  Future<void> setCustomFlights(int tripId, double? v) async {
    await (await db).update('trips', {'custom_flights': v}, where: 'id=?', whereArgs: [tripId]);
  }

  Future<void> removeItinById(int id) async {
    await (await db).delete('itin', where: 'id=?', whereArgs: [id]);
  }

  // ── Flights CRUD ─────────────────────────────────────────────────────────
  Future<int> addFlight(Map<String,dynamic> f) async {
    return await (await db).insert('flights', f);
  }

  Future<List<Map<String,dynamic>>> getFlights(String? userId) async {
    final d = await db;
    if (userId != null && userId.isNotEmpty) {
      return await d.query('flights',
        where: 'user_id=?', whereArgs: [userId],
        orderBy: 'dep_date ASC');
    }
    return await d.query('flights', orderBy: 'dep_date ASC');
  }

  Future<void> deleteFlight(int id) async {
    await (await db).delete('flights', where: 'id=?', whereArgs: [id]);
  }

}
