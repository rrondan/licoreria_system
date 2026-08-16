import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:meta/meta.dart';

/// What every repository inherits — ADR-0033 and ADR-0006 rule 4.
///
/// Two rules live here for the same reason: each one has to hold at **every** call
/// site, and a rule that must be remembered N times will be remembered fewer than N
/// times. That is not a hunch — the reference project applied its own prescribed
/// mapping convention 1 time out of 21, and left 12 of 17 entities with no equality
/// at all. It is the same argument ADR-0009 makes for `BaseLocalDataSource`.
abstract class BaseRepository {
  const BaseRepository();

  /// Deduplicates a reactive read — **ADR-0033**.
  ///
  /// Two things were measured in the spike of 2026-08-15 and both are false
  /// assumptions people bring to drift:
  ///
  /// 1. **`watch()` does not deduplicate.** It re-emits on every write to a watched
  ///    table, including a write that leaves the rows byte-for-byte identical. The
  ///    measurement: insert, then write the same value again, then write a different
  ///    one. Three emissions expected, four observed.
  /// 2. **Structural equality is necessary but not sufficient.** The value flowing
  ///    through the stream is a `List`, and `List ==` in Dart is **identity**. Two
  ///    distinct lists holding equal elements are not `==`, so a bare `.distinct()`
  ///    absorbs nothing at all. It takes an element-wise comparison, which is what
  ///    this does.
  ///
  /// **A repository that returns a raw `watch()` is incomplete.** Without this, every
  /// BLoC watching a table rebuilds on every write to that table, related to its
  /// query or not — and in the POS the write rate peaks exactly where responsiveness
  /// matters most: the cart, where each scanned item writes stock movements while the
  /// product grid and the cart total are both watching.
  ///
  /// The BLoC assumes the stream is already deduplicated and does not defend itself.
  ///
  /// The risk this takes on, stated in the ADR and worth repeating where the code
  /// is: **a wrong comparator produces a UI that does not update**, which is a worse
  /// failure than an extra rebuild because it is silent and looks like a data bug
  /// rather than a stream bug. Containing it is the whole reason this is one shared,
  /// tested function instead of one per feature.
  Stream<List<T>> distinctList<T>(Stream<List<T>> source) =>
      source.distinct(listsAreEqual);

  /// Element-wise list equality.
  ///
  /// Relies on the entities having complete structural equality, which ADR-0023
  /// rule 1 guarantees by requiring every one of them to be `@freezed`. Mandatory
  /// equality is what makes this fix *possible*; it is not what makes it *happen*.
  ///
  /// **Public for testability, not as API** — hence `@visibleForTesting`. ADR-0033
  /// requires the comparator to have its own test rather than be exercised
  /// implicitly through N features, because the failure it guards against is silent:
  /// a wrong comparator produces a UI that does not update. Its only production
  /// caller is [distinctList], immediately above. The annotation is what makes the
  /// analyzer object if that stops being true, and it is why the unconsumed-symbol
  /// check of `/review-architecture` does not flag it — see ADR-0034.
  @visibleForTesting
  static bool listsAreEqual<T>(List<T> a, List<T> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  /// Wraps a command in the `Result` channel — ADR-0006, rule 4.
  ///
  /// The repository **re-propagates and never reclassifies**: classification belongs
  /// to the datasource (ADR-0009), and a repository that knew `SqliteException`
  /// would have to be rewritten when Phase 6 adds Supabase, which is precisely what
  /// ADR-0006 exists to prevent.
  ///
  /// Reads do not come through here. Live reads are `Stream<T>` and
  /// `Stream<Result<T, E>>` does not exist (ADR-0022): a failure reading from local
  /// SQLite is a bug we want to see, not an expected domain error to model.
  Future<Result<T, AppError>> guard<T>(Future<T> Function() command) async {
    try {
      return Success(await command());
    } on AppError catch (error) {
      return Error(error);
    } catch (exception, stackTrace) {
      // The final net ADR-0006 rule 4 asks for, spelled `catch (e, st)` there for a
      // reason: this is the last point at which the trace still exists. Anything
      // arriving here bypassed the datasource's classification, which makes it the
      // failure with the least context and the most need for one.
      return Error(
        AppErrorFactories.unexpected(
          code: exception.runtimeType.toString(),
          context: '$stackTrace',
        ),
      );
    }
  }
}
