import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/repositories/base_repository.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/catalog/domain/entities/category.dart';

/// The comparator gets its own test rather than being exercised implicitly through
/// N features — ADR-0033's own words on why it lives in one place.
///
/// It is worth being thorough here beyond what the code's size suggests, because the
/// failure mode is asymmetric. A comparator that is too *strict* costs an extra
/// rebuild; a comparator that is too *loose* produces **a UI that does not update**,
/// which is silent, looks like a data bug rather than a stream bug, and gets
/// investigated in the wrong layer.
class _TestRepository extends BaseRepository {
  const _TestRepository();
}

void main() {
  const repository = _TestRepository();

  group('listsAreEqual', () {
    test('should treat two distinct lists of equal entities as equal', () {
      // Arrange
      final first = [_category('a'), _category('b')];
      final second = [_category('a'), _category('b')];

      // Act & Assert
      // This is the whole point. `first == second` is **false** in Dart — List
      // equality is identity — so `.distinct()` on its own absorbs nothing at all.
      expect(first == second, isFalse);
      expect(BaseRepository.listsAreEqual(first, second), isTrue);
    });

    test('should distinguish lists that differ in one field of one element', () {
      // Arrange
      final first = [_category('a'), _category('b')];
      final second = [_category('a'), _category('b', sortOrder: 9)];

      // Act & Assert
      // Relies on the entities being @freezed with complete structural equality
      // (ADR-0023 rule 1). An entity with partial equality would make this pass and
      // the screen stop updating.
      expect(BaseRepository.listsAreEqual(first, second), isFalse);
    });

    test('should distinguish lists of different lengths', () {
      // Arrange & Act & Assert
      expect(
        BaseRepository.listsAreEqual(
          [_category('a')],
          [_category('a'), _category('b')],
        ),
        isFalse,
      );
    });

    test('should distinguish lists that differ only in order', () {
      // Arrange
      final first = [_category('a'), _category('b')];
      final second = [_category('b'), _category('a')];

      // Act & Assert
      // Order carries meaning here: `categories.sort_order` is what the shopkeeper
      // arranges so the things she sells most come first.
      expect(BaseRepository.listsAreEqual(first, second), isFalse);
    });

    test('should treat two empty lists as equal', () {
      // Arrange & Act & Assert
      // The state an empty catalog emits repeatedly while nothing is happening.
      expect(BaseRepository.listsAreEqual(<Category>[], <Category>[]), isTrue);
    });

    test('should short-circuit on identity', () {
      // Arrange
      final list = [_category('a')];

      // Act & Assert
      expect(BaseRepository.listsAreEqual(list, list), isTrue);
    });
  });

  group('distinctList', () {
    test('should absorb a re-emission whose contents did not change', () async {
      // Arrange
      // The exact scenario the spike measured against drift: an insert, then a
      // write leaving the rows identical, then a write that changes something.
      // `watch()` emits four times; three is correct.
      final source = Stream<List<Category>>.fromIterable([
        [_category('a')],
        [_category('a')],
        [_category('a'), _category('b')],
      ]);

      // Act
      final emissions = await repository.distinctList(source).toList();

      // Assert
      expect(emissions, hasLength(2));
      expect(emissions.last, hasLength(2));
    });

    test(
      'should emit again when a single field of a single element changed',
      () async {
        // Arrange
        final source = Stream<List<Category>>.fromIterable([
          [_category('a')],
          [_category('a', sortOrder: 5)],
        ]);

        // Act
        final emissions = await repository.distinctList(source).toList();

        // Assert
        // The failure this guards against is the dangerous one: an update the
        // shopkeeper made that never reaches the screen.
        expect(emissions, hasLength(2));
        expect(emissions.last.single.sortOrder, 5);
      },
    );

    test('should pass the first emission through untouched', () async {
      // Arrange
      final source = Stream<List<Category>>.fromIterable([<Category>[]]);

      // Act
      final emissions = await repository.distinctList(source).toList();

      // Assert
      // An empty first emission must not be swallowed: it is the difference
      // between "no products yet" and "still loading".
      expect(emissions, hasLength(1));
      expect(emissions.single, isEmpty);
    });
  });

  group('guard', () {
    test('should wrap a value in Success when the command succeeds', () async {
      // Arrange & Act
      final result = await repository.guard(() async => 7);

      // Assert
      expect(result, const Success<int, AppError>(7));
    });

    test('should re-propagate an AppError without reclassifying it', () async {
      // Arrange
      const original = AppError.persistence(
        message: 'x',
        code: '2067',
        context: 'insertProduct',
      );

      // Act
      final result = await repository.guard<int>(() async => throw original);

      // Assert
      // ADR-0006 rule 4 measured at 100% compliance in the reference project:
      // zero repositories reclassified. The rule survives because there is a
      // canonical place to obey it, and this is that place.
      expect(result, const Error<int, AppError>(original));
      expect(result.errorOrNull?.code, '2067');
      expect(result.errorOrNull?.context, 'insertProduct');
    });

    test(
      'should wrap anything else as unknown rather than let it escape',
      () async {
        // Arrange & Act
        final result = await repository.guard<int>(
          () async => throw StateError('a bug'),
        );

        // Assert
        // Should be unreachable — the datasource classifies everything it throws —
        // but a repository command without an error channel is what ADR-0003 calls
        // a decorative Result, and this is the net that keeps it honest.
        expect(result.errorOrNull, isA<UnknownError>());
        expect(result.errorOrNull?.message, AppStrings.unknownFailure);
      },
    );

    test('should not swallow the error into a default value', () async {
      // Arrange & Act
      final result = await repository.guard<List<Category>>(
        () async => throw const AppError.persistence(
          message: 'disco lleno',
          code: '13',
          context: null,
        ),
      );

      // Assert
      // Prohibition 5, and the reference project's single most destructive
      // pattern: `catch → []` in four places, which made corrupted data
      // indistinguishable from no data.
      expect(result.dataOrNull, isNull);
      expect(result, isA<Error<List<Category>, AppError>>());
    });
  });
}

Category _category(String id, {int sortOrder = 0}) => Category(
  id: id,
  name: 'Categoría $id',
  sortOrder: sortOrder,
  createdAt: 1,
  updatedAt: 1,
  deletedAt: null,
);
