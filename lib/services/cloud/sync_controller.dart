import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../models/habit.dart';
import '../habit_service.dart' show HabitService, kPrefsHabits, kPrefsPausedDates;
import '../progress_repository.dart';
import '../progress_service.dart' show ProgressMap;
import 'account_linker.dart';
import 'auth_backend.dart';
import 'cloud_docs_sync.dart';
import 'cloud_migration.dart';
import 'cloud_progress_repository.dart';
import 'cloud_sync_config.dart';
import 'month_listener.dart';
import '../diag_log.dart';
import '../widget_service.dart';

/// data-model-v2 ЕТАП 2 — orchestrates cloud sync, entirely off the startup
/// critical path. [start] is fired AFTER the first frame (from
/// RootNavigation._initBackgroundServices), so the UI always paints from the
/// local cache first and never blocks on Firestore.
///
/// Flow when [CloudSyncV2.enabled]:
///   1. ensure an (anonymous) identity;
///   2. turn on Firestore offline persistence;
///   3. run the idempotent cloud migration (local map → month docs), unless the
///      cloud already has it (second device → adopt cloud, drop local);
///   4. start the month listeners and expose a [CloudProgressRepository].
/// When disabled, or before sign-in / while offline, [activeRepository] stays the
/// passed-in local repo and writes buffer there until a later upload.
class SyncController {
  SyncController._();
  static final SyncController instance = SyncController._();

  ProgressRepository? _cloudRepo;
  MonthListener? _listener;
  CloudDocsSync? _docs;
  bool _started = false;
  String? _boundUid; // the uid the streams are currently bound to

  /// Whether [start] has completed successfully. False after a failed start
  /// (offline / anon sign-in failed) — the caller re-runs [start] on resume to
  /// retry, so a first-launch offline user still syncs once the network returns.
  bool get hasStarted => _started;

  // STABLE, app-lifetime streams. Screens subscribe to these ONCE in initState;
  // on an identity change the controller swaps the INTERNAL source (below) and
  // re-emits the new uid's state onto these same streams — the subscribed screen
  // never has the stream pulled out from under it. (The old per-uid `live*`
  // streams caused bugs 1 & 4.)
  final _progressCtrl = StreamController<ProgressMap>.broadcast();
  final _habitsCtrl = StreamController<List<Habit>>.broadcast();
  final _pausedCtrl = StreamController<Set<String>>.broadcast();
  final _achCtrl = StreamController<Set<String>>.broadcast();
  final _profileCtrl = StreamController<Map<String, dynamic>>.broadcast();

  Stream<ProgressMap> get progressStream => _progressCtrl.stream;
  Stream<List<Habit>> get habitsStream => _habitsCtrl.stream;
  Stream<Set<String>> get pausedStream => _pausedCtrl.stream;
  Stream<Set<String>> get achievementsStream => _achCtrl.stream;
  Stream<Map<String, dynamic>> get profileStream => _profileCtrl.stream;

  // Internal per-uid source subscriptions, cancelled + recreated on each bind.
  StreamSubscription<ProgressMap>? _srcProgress;
  StreamSubscription<List<Habit>>? _srcHabits;
  StreamSubscription<Set<String>>? _srcPaused;
  StreamSubscription<Set<String>>? _srcAch;
  StreamSubscription<Map<String, dynamic>>? _srcProfile;

  /// Bumped at the start of every identity change (link / merge-switch / sign-out
  /// / delete). Screens listen ONLY to clear their view + show loading; the data
  /// then arrives on the stable streams above.
  final ValueNotifier<int> identityTick = ValueNotifier<int>(0);

  /// Which repository the app should read/write right now.
  ProgressRepository activeRepository(ProgressRepository local) =>
      _cloudRepo ?? local;

  CloudDocsSync? get docs => _docs;

  /// Pushes the habit list to the cloud when active (no-op otherwise), so a
  /// create / edit / reorder / soft-delete propagates to the other device.
  Future<void> pushHabits(List<Habit> habits) async {
    try {
      await _docs?.pushHabits(habits);
    } catch (_) {/* offline → buffered; listener reconciles later */}
  }

  Future<void> setPausedCloud(String dayKey, bool paused) async {
    try {
      await _docs?.setPaused(dayKey, paused);
    } catch (_) {}
  }

  Future<void> unlockAchievementCloud(String id) async {
    try {
      await _docs?.unlockAchievement(id);
    } catch (_) {}
  }

  Future<void> writeProfileCloud(Map<String, dynamic> fields) async {
    try {
      await _docs?.writeProfile(fields, DateTime.now());
    } catch (_) {}
  }

  static Future<_LocalForMigration> _loadLocalForMigration() async {
    final prefs = await SharedPreferences.getInstance();
    final habits = await HabitService.loadHabits();
    Set<String> decodeSet(String? s) {
      if (s == null) return <String>{};
      try {
        final v = jsonDecode(s);
        if (v is List) return v.map((e) => e.toString()).toSet();
        if (v is Map) return v.keys.map((e) => e.toString()).toSet();
      } catch (_) {}
      return <String>{};
    }

    Map<String, dynamic> decodeMap(String? s) {
      if (s == null) return {};
      try {
        final v = jsonDecode(s);
        if (v is Map) return Map<String, dynamic>.from(v);
      } catch (_) {}
      return {};
    }

    return _LocalForMigration(
      habits: habits,
      paused: decodeSet(prefs.getString(kPrefsPausedDates)),
      achievements: decodeSet(prefs.getString('achievements')),
      xp: prefs.getInt('xp') ?? 0,
      profile: decodeMap(prefs.getString('profile')),
    );
  }

  /// Pure selection rule (testable): cloud only when the flag is on AND signed
  /// in; otherwise local (which also buffers first-run offline writes).
  static ProgressRepository select({
    required bool enabled,
    required bool signedIn,
    required ProgressRepository local,
    ProgressRepository? cloud,
  }) {
    if (enabled && signedIn && cloud != null) return cloud;
    return local;
  }

  /// Idempotent. Safe to call when disabled (returns immediately) — production
  /// is untouched because [CloudSyncV2.enabled] is false.
  Future<void> start({
    required ProgressMap localMap,
    required DateTime now,
    FirebaseFirestore? db,
    FirebaseAuth? auth,
  }) async {
    if (!CloudSyncV2.enabled || _started) return;
    _started = true;
    try {
      final firestore = db ?? FirebaseFirestore.instance;
      firestore.settings =
          const Settings(persistenceEnabled: true); // offline-first

      final backend = FirebaseAuthBackend(auth ?? FirebaseAuth.instance);
      final uid = await backend.ensureSignedIn();
      if (uid == null) {
        DiagLog.auth('start: no uid (anon sign-in failed/offline) → buffer local');
        return; // offline before first sign-in → buffer locally
      }
      DiagLog.auth('start: uid=$uid anon=${backend.isAnonymous}');

      // Finish an interrupted account link (crash between its steps) before
      // anything reads the cloud, so no merge is lost or doubled.
      await AccountLinker(db: firestore, auth: backend).resumePending();

      final migration = CloudMigration(db: firestore, uid: uid);
      final migrated = await migration.isMigrated();
      DiagLog.auth('start: isMigrated=$migrated');
      if (migrated) {
        // Second device (or re-install): cloud is the source of truth. Drop the
        // local pre-cloud schema keys so the UI reads the cloud copy.
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove('progress_map_v2');
        await prefs.remove('progress_schema_version');
      } else {
        // First migration uploads EVERYTHING a new device needs: progress,
        // habit definitions, paused days, achievements, xp baseline.
        final local = await _loadLocalForMigration();
        await migration.run(localMap, now,
            habits: local.habits,
            pausedDates: local.paused,
            achievements: local.achievements,
            xpBaseline: local.xp,
            profile: local.profile);
        DiagLog.auth(
            'start: migration.run uploaded habits=${local.habits.length} '
            'days=${localMap.length}');
      }

      // Point the stable streams at this uid. A screen that subscribed BEFORE
      // start() (initState runs first) now receives the data — bug4.
      _bindSource(firestore, uid, now);
    } catch (e, st) {
      // ЕТАП 2: surface the real cause (never silently swallow) — CLOUD_SYNC_READY
      // prints regardless, so an eaten error here looked like "sync ran, but the
      // cloud stayed empty". _started is reset so a later start/retry picks it up.
      DiagLog.auth('start: FAILED $e | ${st.toString().split('\n').take(3).join(' / ')}');
      _started = false;
    }
  }

  /// Cancels the previous per-uid source and points the STABLE streams at [uid]
  /// (or emits empty when null). Called by start / rebind / sign-out, so the
  /// screens — subscribed once — always see the current identity's data. Each
  /// cloud snapshot is also persisted to the local cache, so the non-cloud-aware
  /// readers (notifications, widget, HabitService) stay consistent.
  void _bindSource(FirebaseFirestore firestore, String? uid, DateTime now) {
    _srcProgress?.cancel();
    _srcHabits?.cancel();
    _srcPaused?.cancel();
    _srcAch?.cancel();
    _srcProfile?.cancel();
    _listener?.dispose();
    _listener = null;
    _boundUid = uid;
    if (uid == null) {
      _cloudRepo = null;
      _docs = null;
      _progressCtrl.add(const {});
      _habitsCtrl.add(const []);
      _pausedCtrl.add(const {});
      _achCtrl.add(const {});
      _profileCtrl.add(const {});
      return;
    }
    final listener = MonthListener(db: firestore, uid: uid)..watch(now);
    final docs = CloudDocsSync(db: firestore, uid: uid);
    _listener = listener;
    _docs = docs;
    _cloudRepo = CloudProgressRepository(db: firestore, uid: uid);
    _srcProgress = listener.stream.listen((m) {
      _progressCtrl.add(m);
      LocalProgressRepository.instance.replaceAll(m);
    }, onError: (Object e) => _onSrcError('progress', e));
    _srcHabits = docs.watchHabits().listen((h) {
      _habitsCtrl.add(h);
      _saveHabitsLocal(h); // local cache (direct prefs — no CloudSyncService hop)
    }, onError: (Object e) => _onSrcError('habits', e));
    _srcPaused = docs.watchPaused().listen((p) {
      _pausedCtrl.add(p);
      _saveSet(kPrefsPausedDates, p);
    }, onError: (Object e) => _onSrcError('paused', e));
    _srcAch = docs.watchAchievements().listen((a) {
      _achCtrl.add(a);
      _saveSet('achievements', a);
    }, onError: (Object e) => _onSrcError('ach', e));
    _srcProfile = docs.watchProfile().listen((pr) {
      _profileCtrl.add(pr);
      if (pr.isNotEmpty) _saveMap('profile', pr);
    }, onError: (Object e) => _onSrcError('profile', e));
  }

  /// A cloud listener error. During an account SWITCH (anon → another account)
  /// the old uid's snapshot streams briefly stay live after the auth token flips
  /// to the new uid → Firestore emits `permission-denied` for the old uid's docs.
  /// That is EXPECTED and transient (rebindAfterAuth re-binds to the new uid), so
  /// it must never surface as an uncaught stream error (which would crash an
  /// integration test and spam production logs). Logged, not rethrown.
  void _onSrcError(String which, Object e) {
    DiagLog.auth('bindSource[$which] stream error (ignored): $e');
  }

  static Future<void> _saveHabitsLocal(List<Habit> habits) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        kPrefsHabits, jsonEncode(habits.map((h) => h.toJson()).toList()));
  }

  static Future<void> _saveSet(String key, Set<String> v) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, jsonEncode(v.toList()));
  }

  static Future<void> _saveMap(String key, Map<String, dynamic> v) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, jsonEncode(v));
  }

  /// Re-point the sync after an in-session identity change (link / merge-switch /
  /// sign-out / delete). Clears the local cache so one identity's data cannot
  /// leak into another, then rebinds the repo + listener to the current uid (the
  /// cloud is the source — a linked/merged uid already holds its data; a fresh
  /// anonymous one is empty). No-op when disabled.
  Future<void> rebindAfterAuth({
    DateTime? now,
    FirebaseFirestore? db,
    FirebaseAuth? auth,
  }) async {
    if (!CloudSyncV2.enabled) return;
    final firestore = db ?? FirebaseFirestore.instance;
    final uid = FirebaseAuthBackend(auth ?? FirebaseAuth.instance).currentUid;

    // SAME uid (e.g. registration/link of the anon IN PLACE) → identity and data
    // are unchanged. Do NOT clear or rebind: the local copies may hold offline
    // writes not yet uploaded, and wiping them would lose that data. Only an
    // actual switch to a DIFFERENT uid (after its merge) or a sign-out clears.
    if (uid != null && uid == _boundUid) return;

    // 1) Tell the screens to DROP the old identity's view and show loading.
    identityTick.value++;
    // 2) bug3: wipe EVERY local copy of the previous profile's data, so a fresh
    //    anon (sign-out) or the next profile (login) never inherits it. The merge
    //    has already run (bug2), so the target holds everything; the new source
    //    re-populates the cache from the cloud below.
    await clearLocalProfileData();
    // 3) Point the stable streams at the new uid (or empty). No new per-uid
    //    stream is handed to the screens — they stay subscribed to the same ones.
    _bindSource(firestore, uid, now ?? DateTime.now());
  }

  /// bug3 — clears all local copies of the signed-out profile's data (habits,
  /// paused, xp, achievements, profile, progress cache + flags, widget data).
  Future<void> clearLocalProfileData() async {
    final prefs = await SharedPreferences.getInstance();
    for (final k in [
      kPrefsHabits,
      kPrefsPausedDates,
      'xp',
      'achievements',
      'profile',
      'progress_map_v2',
      'progress_schema_version',
      'progress_migrated_at',
      'bonus_date',
      'last_active_date',
    ]) {
      await prefs.remove(k);
    }
    LocalProgressRepository.instance.resetCache();
    await WidgetService.clear(); // widget back to 0 / 0
  }
}

class _LocalForMigration {
  _LocalForMigration(
      {required this.habits,
      required this.paused,
      required this.achievements,
      required this.xp,
      required this.profile});
  final List<Habit> habits;
  final Set<String> paused;
  final Set<String> achievements;
  final int xp;
  final Map<String, dynamic> profile;
}
