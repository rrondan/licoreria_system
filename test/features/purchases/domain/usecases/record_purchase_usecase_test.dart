import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/auth/administrator_pin.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/purchases/constants/purchases_strings.dart';
import 'package:licoreria_system/features/purchases/domain/entities/handed_returnable.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchase_document_type.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchase_line.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchase_line_draft.dart';
import 'package:licoreria_system/features/purchases/domain/entities/recorded_purchase.dart';
import 'package:licoreria_system/features/purchases/domain/usecases/record_purchase_usecase.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/purchases_fixtures.dart';
import '../../../../support/purchases_mocks.dart';
import '../../../../support/user_fixtures.dart';

void main() {
  late MockPurchasesRepository repository;
  Map<Symbol, Object?>? lastCall;

  const recorded = RecordedPurchase(
    purchaseId: 'purchase-1',
    total: 6000,
    products: [],
    supplierName: null,
    handedReturnables: [],
  );

  setUp(() {
    lastCall = null;
    repository = MockPurchasesRepository();
    when(
      () => repository.recordPurchase(
        lines: any(named: 'lines'),
        documentType: any(named: 'documentType'),
        documentNumber: any(named: 'documentNumber'),
        userId: any(named: 'userId'),
        authorizedByUserId: any(named: 'authorizedByUserId'),
        supplierId: any(named: 'supplierId'),
        handedReturnables: any(named: 'handedReturnables'),
      ),
    ).thenAnswer((invocation) async {
      lastCall = invocation.namedArguments;
      return const Success(recorded);
    });
  });

  setUpAll(() => registerFallbackValue(PurchaseDocumentType.none));

  RecordPurchaseUseCase build(CurrentUser user) =>
      RecordPurchaseUseCase(repository, user);

  RecordPurchaseParams params({
    List<PurchaseLineDraft>? lines,
    PurchaseDocumentType documentType = PurchaseDocumentType.none,
    String documentNumber = '',
    AdministratorAuthorization? authorization,
    String? supplierId,
    List<HandedReturnable> handedReturnables = const [],
  }) => RecordPurchaseParams(
    lines: lines ?? [buildLineDraft()],
    documentType: documentType,
    documentNumber: documentNumber,
    authorization: authorization,
    supplierId: supplierId,
    handedReturnables: handedReturnables,
  );

  /// What reached the repository, by argument name.
  Map<Symbol, Object?> sent() => lastCall!;

  Future<AppError> refusal(CurrentUser user, RecordPurchaseParams p) async {
    final result = await build(user)(p);
    verifyNever(
      () => repository.recordPurchase(
        lines: any(named: 'lines'),
        documentType: any(named: 'documentType'),
        documentNumber: any(named: 'documentNumber'),
        userId: any(named: 'userId'),
        authorizedByUserId: any(named: 'authorizedByUserId'),
        supplierId: any(named: 'supplierId'),
        handedReturnables: any(named: 'handedReturnables'),
      ),
    );
    return result.errorOrNull!;
  }

  group('who records — BR-115', () {
    test('the administrator records with no authorization, and none is '
        'stored', () async {
      // Act
      final result = await build(signedInAdmin())(params());

      // Assert
      expect(result.dataOrNull, recorded);
      final call = sent();
      expect(call[#userId], 'user-admin');
      expect(call[#authorizedByUserId], isNull);
    });

    test('the assistant without an authorization is refused, and nothing '
        'reaches the repository', () async {
      final error = await refusal(signedInAssistant(), params());
      expect(error.message, PurchasesStrings.needsAdministrator);
    });

    test('the assistant with an authorization records, and the '
        "administrator's id is stored as who authorized", () async {
      // Act
      await build(signedInAssistant())(
        params(
          authorization: AdministratorAuthorization.forTesting(
            administratorId: 'user-admin',
          ),
        ),
      );

      // Assert
      final call = sent();
      expect(call[#userId], 'user-assistant');
      expect(call[#authorizedByUserId], 'user-admin');
    });

    test('nobody signed in is refused', () async {
      final error = await refusal(
        CurrentUser(),
        params(authorization: AdministratorAuthorization.forTesting()),
      );
      expect(error.message, PurchasesStrings.needsAdministrator);
    });
  });

  group('the supplier — BR-127', () {
    test('the supplier chosen reaches the repository as it is', () async {
      // Act
      await build(signedInAdmin())(params(supplierId: 'supplier-1'));

      // Assert
      expect(sent()[#supplierId], 'supplier-1');
    });

    test('with none chosen, none reaches the repository', () async {
      // Act
      await build(signedInAdmin())(params());

      // Assert
      expect(sent().containsKey(#supplierId), isTrue);
      expect(sent()[#supplierId], isNull);
    });
  });

  group('the lines — BR-01, BR-119, BR-120', () {
    final admin = signedInAdmin();

    test('a purchase with no line is refused', () async {
      final error = await refusal(admin, params(lines: []));
      expect(error.message, PurchasesStrings.emptyPurchase);
    });

    test('a line with no packaging chosen is refused', () async {
      final error = await refusal(
        admin,
        params(lines: [buildLineDraft(packagingId: null)]),
      );
      expect(error.message, PurchasesStrings.packagingRequired);
    });

    test('0 packs, or none, is refused', () async {
      for (final packs in [0, null]) {
        final error = await refusal(
          admin,
          params(lines: [buildLineDraft(packs: packs)]),
        );
        expect(error.message, PurchasesStrings.packsRequired);
      }
    });

    test('BR-119: 1,000,000 packs is refused', () async {
      final error = await refusal(
        admin,
        params(lines: [buildLineDraft(packs: 1000000)]),
      );
      expect(error.message, PurchasesStrings.packsTooMany);
    });

    test('999,999 packs at S/ 1.00 are recorded', () async {
      final result = await build(admin)(
        params(lines: [buildLineDraft(packs: 999999, costPerPack: 100)]),
      );
      expect(result.dataOrNull, recorded);
    });

    test('no cost is refused', () async {
      final error = await refusal(
        admin,
        params(lines: [buildLineDraft(costPerPack: null)]),
      );
      expect(error.message, PurchasesStrings.costRequired);
    });

    test('BR-120: a cost over S/ 999,999.99 is refused', () async {
      final error = await refusal(
        admin,
        params(
          lines: [buildLineDraft(packs: 1, costPerPack: Money.maxCentimos + 1)],
        ),
      );
      expect(error.message, PurchasesStrings.amountInvalid);
    });

    test(
      'a cost of S/ 0.00 is recorded: a free pack is its true cost',
      () async {
        // Act
        final result = await build(admin)(
          params(lines: [buildLineDraft(costPerPack: 0)]),
        );

        // Assert
        expect(result.dataOrNull, recorded);
        expect(sent()[#lines], const [
          PurchaseLine(
            productId: 'prod-1',
            packagingId: 'pack-crate',
            factor: 12,
            packs: 2,
            costPerPack: 0,
          ),
        ]);
      },
    );

    test('a subtotal over S/ 999,999.99 is refused', () async {
      final error = await refusal(
        admin,
        params(
          lines: [buildLineDraft(packs: 2, costPerPack: Money.maxCentimos)],
        ),
      );
      expect(error.message, PurchasesStrings.subtotalTooLarge);
    });

    test(
      'a total over S/ 999,999.99 is refused, each subtotal under it',
      () async {
        final half = buildLineDraft(
          packs: 1,
          costPerPack: Money.maxCentimos ~/ 2 + 1,
        );
        final error = await refusal(admin, params(lines: [half, half]));
        expect(error.message, PurchasesStrings.totalTooLarge);
      },
    );
  });

  group('the empties handed to the supplier — BR-33', () {
    final admin = signedInAdmin();

    HandedReturnable handed(String id, int carried, int count) =>
        HandedReturnable(
          returnableProductId: id,
          carried: carried,
          count: count,
        );

    test('passes every row on as received, those at 0 included', () async {
      // Arrange
      final rows = [
        handed('prod-crate', 2, 0),
        handed('prod-bottle', 1200, 1200),
      ];

      // Act
      final result = await build(admin)(params(handedReturnables: rows));

      // Assert
      expect(result.dataOrNull, recorded);
      expect(sent()[#handedReturnables], rows);
    });

    test('a count over what the lines carried is refused', () async {
      final error = await refusal(
        admin,
        params(handedReturnables: [handed('prod-bottle', 1200, 1201)]),
      );
      expect(error, isA<ValidationError>());
      expect(error.message, 'No puedes entregar más de 1,200.');
    });

    test('a count below 0 is refused', () async {
      final error = await refusal(
        admin,
        params(handedReturnables: [handed('prod-bottle', 24, -1)]),
      );
      expect(error, isA<ValidationError>());
      expect(error.message, PurchasesStrings.handedChanged);
    });

    test('the same returnable twice is refused', () async {
      final error = await refusal(
        admin,
        params(
          handedReturnables: [
            handed('prod-bottle', 24, 0),
            handed('prod-bottle', 24, 0),
          ],
        ),
      );
      expect(error, isA<ValidationError>());
      expect(error.message, PurchasesStrings.handedChanged);
    });

    test("the lines' refusal comes first", () async {
      final error = await refusal(
        admin,
        params(
          lines: [buildLineDraft(packs: 0)],
          handedReturnables: [handed('prod-bottle', 24, 25)],
        ),
      );
      expect(error.message, PurchasesStrings.packsRequired);
    });
  });

  group('the document — BR-119', () {
    final admin = signedInAdmin();

    test('stores the type and the number trimmed', () async {
      // Act
      await build(admin)(
        params(
          documentType: PurchaseDocumentType.invoice,
          documentNumber: '  F001-123  ',
        ),
      );

      // Assert
      final call = sent();
      expect(call[#documentType], PurchaseDocumentType.invoice);
      expect(call[#documentNumber], 'F001-123');
    });

    test('stores no number when it is blank', () async {
      await build(admin)(
        params(
          documentType: PurchaseDocumentType.boleta,
          documentNumber: '   ',
        ),
      );
      expect(sent()[#documentNumber], isNull);
    });

    test('stores no number with no document', () async {
      await build(admin)(
        params(documentType: PurchaseDocumentType.none, documentNumber: '123'),
      );
      expect(sent()[#documentNumber], isNull);
    });

    test('does not cut a number longer than the field takes', () async {
      final long = 'X' * 40;
      await build(admin)(
        params(
          documentType: PurchaseDocumentType.deliveryNote,
          documentNumber: long,
        ),
      );
      expect(sent()[#documentNumber], long);
    });
  });
}
