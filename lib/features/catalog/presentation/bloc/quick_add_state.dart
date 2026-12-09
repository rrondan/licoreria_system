part of 'quick_add_bloc.dart';

/// What the quick-add form is — ADR-0002, rule 1.
@freezed
sealed class QuickAddState with _$QuickAddState {
  /// Before the categories stream's first emission.
  const factory QuickAddState.loading() = QuickAddLoading;

  const factory QuickAddState.ready({
    /// Bulk-load mode: a successful save resets the form instead of leaving it
    /// ready to navigate away.
    required bool chained,
    required List<Category> categories,
    required String? barcode,
    required String name,
    required String? categoryId,

    /// `true` when [categoryId] carried over from the previous product in
    /// this bulk-load session rather than being picked for this one —
    /// 2026-08-16 decision: "an invisible default is a default nobody
    /// reviews." Cleared the moment she picks a category herself.
    @Default(false) bool categoryIsInherited,

    /// What she typed, unparsed — `Money.parse` runs at submit, so an
    /// in-progress "4." is not rejected while she is still typing it.
    required String priceInput,
    required bool isChillable,

    /// Same meaning as [categoryIsInherited], for [isChillable].
    @Default(false) bool chillableIsInherited,
    required String surchargeInput,
    @Default(false) bool isSaving,

    /// Keeps the field values on a failed save — the same rule that keeps
    /// `CatalogState.failure` from blanking the list applies here: a screen
    /// that clears itself over a validation error is worse than one with a
    /// warning on it.
    String? errorMessage,

    String? lastAddedProductId,
    String? lastAddedName,

    /// What this session has added, newest first — bulk load's side list
    /// (ADR-0038). The first entry is the one undo would remove; an undone
    /// product leaves the list, so it only ever shows what is still there.
    @Default([]) List<ProductWithPackagings> sessionAdded,

    /// Bumped on every successful save. `QuickAddPage` compares it between
    /// consecutive states (`listenWhen`) to detect "a save just happened"
    /// without a transient state variant that would immediately need to
    /// un-happen — a `saveToken` that only ever increases is not a mode a
    /// `switch` could mishandle.
    @Default(0) int saveToken,

    /// Same mechanism as [saveToken], for the undo action.
    @Default(0) int undoToken,
  }) = QuickAddReady;

  const QuickAddState._();

  /// How many products this **session** has added — bulk load's own counter,
  /// not the catalog total (2026-08-16 decision). Derived from
  /// [QuickAddReady.sessionAdded] so the two cannot disagree (PR #3 review
  /// S6); an undone product leaves the list, so it leaves the count.
  int get sessionCount => switch (this) {
    QuickAddLoading() => 0,
    QuickAddReady(:final sessionAdded) => sessionAdded.length,
  };

  /// Whether the chained/undo affordance has something to act on. Not while
  /// a save is in flight: it is about to change what "last" means (S3).
  bool get canUndo => switch (this) {
    QuickAddLoading() => false,
    QuickAddReady(:final lastAddedProductId, :final isSaving) =>
      lastAddedProductId != null && !isSaving,
  };
}
