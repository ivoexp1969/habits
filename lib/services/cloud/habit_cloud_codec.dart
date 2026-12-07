import '../../models/habit.dart';

/// data-model-v2 ЕТАП 2 — a habit definition document
/// (users/{uid}/habits/{id}). The definition is the existing Habit JSON plus:
///   order     — explicit list position (local list index is not synced)
///   updatedAt — ISO timestamp for Last-Writer-Wins conflict resolution
///   deletedAt — already on Habit (soft delete); a deleted habit syncs as a
///               tombstone so other devices hide it too.
class HabitCloudCodec {
  /// The (immutable) pre-migration streak / goal baseline fields. They are
  /// written ONLY by the migration and the one-time repair; routine habit pushes
  /// OMIT them (see [toDoc]'s `includeBaselines`) so a device whose local copy
  /// still has `baselineDate == null` can never clobber a repaired cloud baseline
  /// via Last-Writer-Wins. (1.4.16 bug: a blind full-overwrite push re-wrote the
  /// repaired baseline back to null.)
  static const List<String> baselineFields = <String>[
    'streakBaseline',
    'baselineDate',
    'goalBaseline',
    'goalBaselineKey',
  ];

  static Map<String, dynamic> toDoc(Habit h,
      {required int order,
      required DateTime updatedAt,
      bool includeBaselines = true}) {
    final doc = <String, dynamic>{
      ...h.toJson(),
      'order': order,
      'updatedAt': updatedAt.toIso8601String(),
    };
    if (!includeBaselines) {
      for (final k in baselineFields) {
        doc.remove(k);
      }
    }
    return doc;
  }

  static Habit fromDoc(Map<String, dynamic> doc) => Habit.fromJson(doc);

  static int orderOf(Map<String, dynamic> doc) =>
      (doc['order'] as num?)?.toInt() ?? 0;

  static DateTime? updatedAtOf(Map<String, dynamic> doc) =>
      doc['updatedAt'] is String ? DateTime.tryParse(doc['updatedAt'] as String) : null;

  /// Last-Writer-Wins: true when [remote] should overwrite [local]. A document
  /// with no timestamp loses to one that has it; equal timestamps keep local
  /// (no needless write).
  static bool remoteWins(
      Map<String, dynamic> local, Map<String, dynamic> remote) {
    final lu = updatedAtOf(local);
    final ru = updatedAtOf(remote);
    if (ru == null) return false;
    if (lu == null) return true;
    return ru.isAfter(lu);
  }
}
