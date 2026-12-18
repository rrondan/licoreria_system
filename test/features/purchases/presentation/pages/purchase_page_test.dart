import 'dart:async';
import 'dart:ui' show AppExitResponse;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/auth/administrator_pin.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/forms/text_limits.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/widgets/choice_button.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/purchases/constants/purchases_strings.dart';
import 'package:licoreria_system/features/purchases/domain/entities/price_under_cost.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchasable_product.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchase_document_type.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchase_line.dart';
import 'package:licoreria_system/features/purchases/domain/entities/recorded_purchase.dart';
import 'package:licoreria_system/features/purchases/domain/usecases/record_purchase_usecase.dart';
import 'package:licoreria_system/features/purchases/domain/usecases/save_supplier_usecase.dart';
import 'package:licoreria_system/features/purchases/presentation/bloc/purchase_bloc.dart';
import 'package:licoreria_system/features/purchases/presentation/pages/purchase_page.dart';
import 'package:licoreria_system/features/purchases/presentation/widgets/organisms.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/purchases_fixtures.dart';
import '../../../../support/purchases_mocks.dart';
import '../../../../support/user_fixtures.dart';
import '../../../../support/widget_host.dart';

/// The Compras tab — F5. A real bloc and use case over a mocked repository,
/// so each press goes all the way to what is recorded.
void main() {
  late MockPurchasesRepository repository;
  late MockAdministratorPin administratorPin;
  late MockSuppliersRepository suppliersRepository;
  Map<Symbol, Object?>? recordedWith;

  // 14 bottles on hand at S/ 2.50; the bottle sells at S/ 3.00.
  final pilsen = buildPurchasableProduct(
    id: 'pilsen',
    name: 'Cerveza Pilsen 650ml',
    currentStock: 14,
    averageCost: 250,
    packagings: [
      buildPurchasablePackaging(
        id: 'pilsen-unit',
        name: 'Botella',
        barcode: '7750182000123',
        price: 300,
      ),
      buildPurchasablePackaging(
        id: 'pilsen-crate',
        name: 'Jaba x12',
        factor: 12,
        barcode: null,
        price: 4500,
      ),
    ],
  );
  final rum = buildPurchasableProduct(
    id: 'rum',
    name: 'Ron Cartavio 750ml',
    packagings: [
      buildPurchasablePackaging(
        id: 'rum-unit',
        name: 'Botella',
        barcode: '7751234000011',
      ),
    ],
  );
  final gone = buildPurchasableProduct(
    id: 'gone',
    name: 'Anís Najar',
    isActive: false,
    packagings: [
      buildPurchasablePackaging(id: 'gone-unit', barcode: '7759999000011'),
    ],
  );
  final saleOnly = buildPurchasableProduct(
    id: 'bottle',
    name: 'Envase de vidrio',
    packagings: [
      buildPurchasablePackaging(
        id: 'bottle-unit',
        barcode: '7750000000001',
        isPurchaseType: false,
      ),
    ],
  );
  final catalog = <PurchasableProduct>[pilsen, rum, gone, saleOnly];

  const recorded = RecordedPurchase(
    purchaseId: 'purchase-1',
    total: 7440,
    products: [
      PurchasedProduct(
        productId: 'pilsen',
        name: 'Cerveza Pilsen 650ml',
        stockBefore: 14,
        stockAfter: 38,
        costBefore: 250,
        costAfter: 288,
        underCost: [
          PriceUnderCost(packagingName: 'Botella', price: 280, cost: 288),
        ],
      ),
    ],
    supplierName: null,
    handedReturnables: [],
  );

  setUpAll(() => registerFallbackValue(PurchaseDocumentType.none));

  setUp(() {
    repository = MockPurchasesRepository();
    administratorPin = MockAdministratorPin();
    suppliersRepository = MockSuppliersRepository();
    when(suppliersRepository.watchSuppliers)
        .thenAnswer((_) => Stream.value(const []));
    recordedWith = null;
    when(repository.watchPurchasableProducts)
        .thenAnswer((_) => Stream.value(catalog));
    when(administratorPin.activeAdministrator)
        .thenAnswer((_) async => Success(buildUser()));
    when(
      () => administratorPin.authorize(
        administratorId: any(named: 'administratorId'),
        pin: any(named: 'pin'),
      ),
    ).thenAnswer(
      (_) async => const Error(
        AppError.business(
          message: AppStrings.wrongPin,
          code: 'BR-111',
          context: 'checkPin',
        ),
      ),
    );
    when(
      () => administratorPin.authorize(
        administratorId: 'user-admin',
        pin: '1234',
      ),
    ).thenAnswer((_) async => Success(AdministratorAuthorization.forTesting()));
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
      recordedWith = invocation.namedArguments;
      return const Success(recorded);
    });
  });

  Future<void> pumpPage(WidgetTester tester, {CurrentUser? user}) async {
    final who = user ?? signedInAdmin();
    final bloc = PurchaseBloc(
      repository,
      who,
      administratorPin,
      RecordPurchaseUseCase(repository, who),
      suppliersRepository,
      SaveSupplierUseCase(suppliersRepository, who),
    )..add(const PurchaseEvent.started());
    addTearDown(bloc.close);
    await pumpHosted(
      tester,
      BlocProvider.value(value: bloc, child: const PurchasePageBody()),
    );
    await tester.pumpAndSettle();
  }

  Finder searchField() =>
      find.widgetWithText(TextField, PurchasesStrings.searchHint);

  /// A code scanned or typed into the search field, then Enter.
  Future<void> scan(WidgetTester tester, String code) async {
    await tester.enterText(searchField(), code);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
  }

  Finder lineField(String label) => find.widgetWithText(TextFormField, label);

  Future<void> typeLine(
    WidgetTester tester, {
    required String packs,
    required String cost,
    int index = 0,
  }) async {
    await tester.enterText(
      lineField(PurchasesStrings.columnPacks).at(index),
      packs,
    );
    await tester.enterText(
      lineField(PurchasesStrings.columnCostPerPack).at(index),
      cost,
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  Finder recordButton() =>
      find.widgetWithText(FilledButton, PurchasesStrings.record);

  group('BR-115: the assistant and the authorization panel', () {
    testWidgets('BR-110: without an authorization, the tab shows only the '
        'panel: no search, no cost', (tester) async {
      await pumpPage(tester, user: signedInAssistant());

      expect(find.text(PurchasesStrings.authorizationPanel), findsOneWidget);
      expect(
        find.text(AppStrings.replace(PurchasesStrings.pinOf, {'name': 'Rosa'})),
        findsOneWidget,
      );
      expect(searchField(), findsNothing);
      expect(find.text(PurchasesStrings.total), findsNothing);
    });

    testWidgets('BR-117: "Autorizar" stays disabled until the PIN has 4 '
        'digits, and takes digits only', (tester) async {
      await pumpPage(tester, user: signedInAssistant());
      final button = find.widgetWithText(
        FilledButton,
        PurchasesStrings.authorize,
      );

      await tester.enterText(find.byType(TextField), '12a3');
      await tester.pump();
      expect(tester.widget<FilledButton>(button).onPressed, isNull);

      await tester.enterText(find.byType(TextField), '123456');
      await tester.pump();
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        '1234',
      );
      expect(tester.widget<FilledButton>(button).onPressed, isNotNull);
    });

    testWidgets('BR-111: a wrong PIN says so, and empties the field', (
      tester,
    ) async {
      await pumpPage(tester, user: signedInAssistant());

      await tester.enterText(find.byType(TextField), '9999');
      await tester.pump();
      await tapText(tester, PurchasesStrings.authorize);

      expect(find.text(AppStrings.wrongPin), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        isEmpty,
      );
      expect(searchField(), findsNothing);
    });

    testWidgets('BR-117: a wrong PIN empties the field and keeps the '
        'keyboard in it', (tester) async {
      // Answered later, so a frame is drawn while the PIN is checked and the
      // field is disabled.
      final answer = Completer<Result<AdministratorAuthorization, AppError>>();
      when(
        () => administratorPin.authorize(
          administratorId: any(named: 'administratorId'),
          pin: '9999',
        ),
      ).thenAnswer((_) => answer.future);
      await pumpPage(tester, user: signedInAssistant());
      final field = find.byType(TextField);
      final button = find.widgetWithText(
        FilledButton,
        PurchasesStrings.authorize,
      );

      await tester.enterText(field, '9999');
      await tester.pump();
      await tester.tap(button);
      await tester.pump();
      expect(tester.widget<TextField>(field).enabled, isFalse);
      answer.complete(
        const Error(
          AppError.business(
            message: AppStrings.wrongPin,
            code: 'BR-111',
            context: 'checkPin',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.wrongPin), findsOneWidget);
      expect(tester.widget<TextField>(field).controller!.text, isEmpty);
      expect(tester.widget<TextField>(field).focusNode!.hasFocus, isTrue);

      tester.testTextInput.enterText('1234');
      await tester.pump();
      expect(tester.widget<TextField>(field).controller!.text, '1234');
      expect(tester.widget<FilledButton>(button).onPressed, isNotNull);
    });

    testWidgets('a right PIN opens the purchase, authorized by her', (
      tester,
    ) async {
      await pumpPage(tester, user: signedInAssistant());

      await tester.enterText(find.byType(TextField), '1234');
      await tester.pump();
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(searchField(), findsOneWidget);
      expect(
        find.text(
          AppStrings.replace(PurchasesStrings.authorizedBy, {'name': 'Rosa'}),
        ),
        findsOneWidget,
      );
    });

    testWidgets('a catalog that cannot be read shows its text in place of '
        'the panel', (tester) async {
      final products = StreamController<List<PurchasableProduct>>();
      addTearDown(products.close);
      when(repository.watchPurchasableProducts)
          .thenAnswer((_) => products.stream);
      await pumpPage(tester, user: signedInAssistant());
      expect(find.text(PurchasesStrings.authorize), findsOneWidget);

      products.addError(Exception('disk'));
      await tester.pumpAndSettle();

      expect(find.text(PurchasesStrings.loadFailed), findsOneWidget);
      expect(find.text(PurchasesStrings.authorize), findsNothing);
    });
  });

  group('BR-03: what a scan or a name adds', () {
    testWidgets('a code bought in adds its line, its packaging chosen', (
      tester,
    ) async {
      await pumpPage(tester);

      await scan(tester, '7750182000123');

      expect(find.text('Cerveza Pilsen 650ml'), findsOneWidget);
      expect(find.text('Botella (1 u.)'), findsOneWidget);
      expect(tester.widget<TextField>(searchField()).controller!.text, isEmpty);
    });

    testWidgets('an unknown code adds nothing; the field keeps it and says '
        'so', (tester) async {
      await pumpPage(tester);

      await scan(tester, '7750000999999');

      expect(
        find.text(
          AppStrings.replace(PurchasesStrings.barcodeUnknown, {
            'barcode': '7750000999999',
          }),
        ),
        findsOneWidget,
      );
      expect(
        tester.widget<TextField>(searchField()).controller!.text,
        '7750000999999',
      );
      expect(find.text(PurchasesStrings.emptyPurchase), findsOneWidget);
    });

    testWidgets('an inactive product adds nothing, with its message', (
      tester,
    ) async {
      await pumpPage(tester);

      await scan(tester, '7759999000011');

      expect(
        find.text(
          AppStrings.replace(PurchasesStrings.productInactive, {
            'product': 'Anís Najar',
          }),
        ),
        findsOneWidget,
      );
    });

    testWidgets('a product with no packaging to buy adds nothing, with its '
        'message', (tester) async {
      await pumpPage(tester);

      await scan(tester, '7750000000001');

      expect(
        find.text(
          AppStrings.replace(PurchasesStrings.noPurchasePackaging, {
            'product': 'Envase de vidrio',
          }),
        ),
        findsOneWidget,
      );
    });

    testWidgets('BR-08: a name lists the active products as she types, and '
        'Enter adds the highlighted one', (tester) async {
      await pumpPage(tester);

      await tester.enterText(searchField(), 'cartavio');
      await tester.pumpAndSettle();
      expect(find.text('Ron Cartavio 750ml'), findsOneWidget);

      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text('Ron Cartavio 750ml'), findsOneWidget);
      expect(find.text('Botella (1 u.)'), findsOneWidget);
    });

    testWidgets('digits typed before a scan are part of the code, not a '
        'quantity', (tester) async {
      await pumpPage(tester);

      await scan(tester, '67751234000011');

      expect(
        find.text(
          AppStrings.replace(PurchasesStrings.barcodeUnknown, {
            'barcode': '67751234000011',
          }),
        ),
        findsOneWidget,
      );
      expect(find.text(PurchasesStrings.emptyPurchase), findsOneWidget);
    });

    testWidgets('with no packaging chosen, the picker lists those bought in, '
        'with their factor', (tester) async {
      await pumpPage(tester);
      await tester.enterText(searchField(), 'pilsen');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      await tester.tap(find.byType(DropdownButton<String>));
      await tester.pumpAndSettle();
      expect(find.text('Botella (1 u.)'), findsOneWidget);
      expect(find.text('Jaba x12 (12 u.)'), findsOneWidget);

      await tapText(tester, 'Jaba x12 (12 u.)');
      expect(find.text('Jaba x12 (12 u.)'), findsOneWidget);
    });
  });

  group('BR-61, BR-66: what a line shows as she types', () {
    testWidgets('each line labels its product\'s name with "Producto"', (
      tester,
    ) async {
      await pumpPage(tester);
      expect(find.text(PurchasesStrings.columnProduct), findsNothing);

      await scan(tester, '7750182000123');
      await scan(tester, '7751234000011');

      expect(find.text(PurchasesStrings.columnProduct), findsNWidgets(2));
      for (final name in ['Cerveza Pilsen 650ml', 'Ron Cartavio 750ml']) {
        final row = find.ancestor(
          of: find.text(name),
          matching: find.byType(PurchaseLineRow),
        );
        expect(row, findsOneWidget);
        expect(
          find.descendant(
            of: row,
            matching: find.text(PurchasesStrings.columnProduct),
          ),
          findsOneWidget,
        );
      }
    });

    testWidgets('the units, the cost per unit, the subtotal, and the cost '
        'now and after', (tester) async {
      await pumpPage(tester);
      await scan(tester, '7750182000123');

      // No valid line yet: the current cost alone.
      expect(find.text('Costo por unidad: S/ 2.50'), findsOneWidget);

      await typeLine(tester, packs: '24', cost: '3.10');

      expect(find.text('24'), findsWidgets);
      expect(find.text('S/ 3.10'), findsOneWidget);
      expect(find.text('S/ 74.40'), findsWidgets);
      // (14 × 2.50 + 24 × 3.10) / 38 = 2.879
      expect(find.text('Costo por unidad: S/ 2.50 → S/ 2.88'), findsOneWidget);
      expect(find.text('S/ 74.40'), findsWidgets);
      expect(find.text(PurchasesStrings.compareWithDocument), findsOneWidget);
    });

    testWidgets('BR-66: a price under the cost after is warned of, and does '
        'not block', (tester) async {
      await pumpPage(tester);
      await scan(tester, '7750182000123');

      await typeLine(tester, packs: '24', cost: '4');

      // (14 × 2.50 + 24 × 4.00) / 38 = 3.447
      expect(
        find.text(
          'Botella: precio S/ 3.00, costo S/ 3.45. Se vende bajo el costo.',
        ),
        findsOneWidget,
      );
      expect(tester.widget<FilledButton>(recordButton()).onPressed, isNotNull);
    });
  });

  testWidgets("F5: Enter in a line's Empaques goes to its Costo por empaque, "
      'and Enter in the cost goes back to the search field', (tester) async {
    FocusNode focusOf(Finder field) => tester
        .widget<EditableText>(
          find.descendant(of: field, matching: find.byType(EditableText)),
        )
        .focusNode;
    TextEditingController controllerOf(Finder field) =>
        tester.widget<TextField>(field).controller!;

    await pumpPage(tester);
    // One packaging bought in: the line opens with the keyboard in Empaques.
    await scan(tester, '7751234000011');
    final packs = lineField(PurchasesStrings.columnPacks);
    final cost = find.descendant(
      of: lineField(PurchasesStrings.columnCostPerPack),
      matching: find.byType(TextField),
    );
    expect(focusOf(packs).hasFocus, isTrue);

    await tester.enterText(packs, '6');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(focusOf(cost).hasFocus, isTrue);
    tester.testTextInput.enterText('12.00');
    await tester.pumpAndSettle();
    expect(controllerOf(cost).text, '12.00');

    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(focusOf(searchField()).hasFocus, isTrue);
  });

  testWidgets('ADR-0038: the packaging picker shows the focus border when it '
      'has the keyboard', (tester) async {
    final picker = find.ancestor(
      of: find.byType(DropdownButton<String>),
      matching: find.byType(InputDecorator),
    );
    bool pickerFocused() => tester.widget<InputDecorator>(picker).isFocused;
    bool pickerHasKeyboard() => tester
        .widget<DropdownButton<String>>(find.byType(DropdownButton<String>))
        .focusNode!
        .hasFocus;

    await pumpPage(tester);
    // Two packagings are bought in, so none is chosen and the keyboard goes
    // to the picker.
    await tester.enterText(searchField(), 'pilsen');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(pickerHasKeyboard(), isTrue);
    expect(pickerFocused(), isTrue);
    expect(
      tester.renderObject(picker),
      paints..path(color: AppColors.focus, strokeWidth: 2),
    );

    // Added again with none chosen: no second line, back to its picker.
    await tester.tap(searchField());
    await tester.pumpAndSettle();
    expect(pickerFocused(), isFalse);
    await tester.enterText(searchField(), 'pilsen');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(find.byType(DropdownButton<String>), findsOneWidget);
    expect(pickerFocused(), isTrue);

    await tester.tap(searchField());
    await tester.pumpAndSettle();
    expect(pickerFocused(), isFalse);
  });

  group("F5: choosing a packaging on a line's picker takes the keyboard to "
      'its Empaques', () {
    Finder packs() => lineField(PurchasesStrings.columnPacks);
    EditableText packsInput(WidgetTester tester) => tester.widget<EditableText>(
      find.descendant(of: packs(), matching: find.byType(EditableText)),
    );
    FocusNode packsFocus(WidgetTester tester) => packsInput(tester).focusNode;
    String packsText(WidgetTester tester) => packsInput(tester).controller.text;

    /// A product with two packagings bought in, added by name: none is
    /// chosen, and the keyboard is on its picker.
    Future<void> addPilsenByName(WidgetTester tester) async {
      await tester.enterText(searchField(), 'pilsen');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<DropdownButton<String>>(find.byType(DropdownButton<String>))
            .focusNode!
            .hasFocus,
        isTrue,
      );
    }

    testWidgets('chosen with the mouse', (tester) async {
      await pumpPage(tester);
      await addPilsenByName(tester);

      await tester.tap(find.byType(DropdownButton<String>));
      await tester.pumpAndSettle();
      await tapText(tester, 'Jaba x12 (12 u.)');

      expect(packsFocus(tester).hasFocus, isTrue);
      tester.testTextInput.enterText('2');
      await tester.pumpAndSettle();
      expect(packsText(tester), '2');
    });

    testWidgets('chosen with the keyboard: Enter opens the list, the arrows '
        'move, Enter chooses', (tester) async {
      await pumpPage(tester);
      await addPilsenByName(tester);

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();

      expect(find.text('Jaba x12 (12 u.)'), findsOneWidget);
      expect(packsFocus(tester).hasFocus, isTrue);
      tester.testTextInput.enterText('2');
      await tester.pumpAndSettle();
      expect(packsText(tester), '2');
    });

    testWidgets('on a line whose packaging a scan chose, keeping the packs '
        'already typed', (tester) async {
      await pumpPage(tester);
      await scan(tester, '7750182000123');
      await tester.enterText(packs(), '3');
      await tester.pumpAndSettle();
      await tester.tap(searchField());
      await tester.pumpAndSettle();

      await tester.tap(find.byType(DropdownButton<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Jaba x12 (12 u.)').last);
      await tester.pumpAndSettle();

      expect(find.text('Jaba x12 (12 u.)'), findsOneWidget);
      expect(packsFocus(tester).hasFocus, isTrue);
      expect(packsText(tester), '3');
    });
  });

  group('ADR-0039: recording', () {
    testWidgets('"Registrar compra" is disabled with no line', (tester) async {
      await pumpPage(tester);

      expect(tester.widget<FilledButton>(recordButton()).onPressed, isNull);
    });

    testWidgets('a wrong line records nothing and shows its errors, which '
        'then follow what she types', (tester) async {
      await pumpPage(tester);
      await scan(tester, '7750182000123');

      expect(find.text(PurchasesStrings.packsRequired), findsNothing);
      await tapText(tester, PurchasesStrings.record);

      expect(find.text(PurchasesStrings.packsRequired), findsOneWidget);
      expect(find.text(PurchasesStrings.costRequired), findsOneWidget);
      expect(recordedWith, isNull);

      await typeLine(tester, packs: '2', cost: '12.5.0');
      expect(find.text(PurchasesStrings.packsRequired), findsNothing);
      expect(find.text(PurchasesStrings.amountInvalid), findsOneWidget);
    });

    testWidgets('ADR-0038: every error on a line is read whole at '
        '1366×768', (tester) async {
      void expectWhole(String message) {
        expect(find.text(message), findsOneWidget, reason: message);
        final paragraph = tester.renderObject<RenderParagraph>(
          find.descendant(
            of: find.text(message),
            matching: find.byType(RichText),
          ),
        );
        expect(paragraph.didExceedMaxLines, isFalse, reason: message);
      }

      await loadAppFont(tester);
      await pumpPage(tester);
      // Two packagings are bought in, so none is chosen.
      await tester.enterText(searchField(), 'pilsen');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      await tapText(tester, PurchasesStrings.record);
      expectWhole(PurchasesStrings.packagingRequired);
      expectWhole(PurchasesStrings.packsRequired);
      expectWhole(PurchasesStrings.costRequired);

      await typeLine(tester, packs: '999999', cost: '12.5.0');
      expectWhole(PurchasesStrings.amountInvalid);

      await tester.enterText(
        lineField(PurchasesStrings.columnCostPerPack),
        '101',
      );
      await tester.pumpAndSettle();
      expectWhole(PurchasesStrings.subtotalTooLarge);
    });

    testWidgets('records the lines and the document, and shows what '
        'changed', (tester) async {
      await pumpPage(tester);
      await scan(tester, '7750182000123');
      await typeLine(tester, packs: '24', cost: '3.10');
      await tester.tap(
        find.widgetWithText(ChoiceButton, PurchasesStrings.documentInvoice),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, PurchasesStrings.documentNumber),
        ' F001-123 ',
      );

      await tapText(tester, PurchasesStrings.record);

      expect(recordedWith![#documentType], PurchaseDocumentType.invoice);
      expect(recordedWith![#documentNumber], 'F001-123');
      expect(recordedWith![#authorizedByUserId], isNull);
      final line = (recordedWith![#lines]! as List<PurchaseLine>).single;
      expect(line.packagingId, 'pilsen-unit');
      expect(line.packs, 24);
      expect(line.costPerPack, 310);

      expect(find.text('Compra registrada · S/ 74.40'), findsOneWidget);
      expect(
        find.text(
          'Cerveza Pilsen 650ml: 14 → 38 unidades · costo por unidad '
          'S/ 2.50 → S/ 2.88',
        ),
        findsOneWidget,
      );
      expect(find.text(PurchasesStrings.recordedUnderCost), findsOneWidget);
      expect(
        find.text(
          'Botella: precio S/ 2.80, costo S/ 2.88. Se vende bajo el costo.',
        ),
        findsOneWidget,
      );

      await tapText(tester, PurchasesStrings.newPurchase);
      expect(find.text(PurchasesStrings.emptyPurchase), findsOneWidget);
    });

    testWidgets('an authorized assistant records with the administrator '
        'as who authorized, and goes back to the panel after', (tester) async {
      await pumpPage(tester, user: signedInAssistant());
      await tester.enterText(find.byType(TextField), '1234');
      await tester.pump();
      await tapText(tester, PurchasesStrings.authorize);
      await scan(tester, '7751234000011');
      await typeLine(tester, packs: '6', cost: '24');

      await tapText(tester, PurchasesStrings.record);

      expect(recordedWith![#userId], 'user-assistant');
      expect(recordedWith![#authorizedByUserId], 'user-admin');
      expect(find.text('Compra registrada · S/ 74.40'), findsOneWidget);

      await tapText(tester, PurchasesStrings.newPurchase);
      expect(find.text(PurchasesStrings.authorizationPanel), findsOneWidget);
    });

    testWidgets('BR-06: a refused purchase stays on screen with the reason', (
      tester,
    ) async {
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
      ).thenAnswer(
        (_) async => const Error(
          AppError.business(
            message: 'Ron Cartavio 750ml: el empaque Botella cambió.',
            code: 'BR-06',
            context: 'recordPurchase',
          ),
        ),
      );
      await pumpPage(tester);
      await scan(tester, '7751234000011');
      await typeLine(tester, packs: '6', cost: '24');

      await tapText(tester, PurchasesStrings.record);

      expect(
        find.text('Ron Cartavio 750ml: el empaque Botella cambió.'),
        findsOneWidget,
      );
      expect(find.text('Ron Cartavio 750ml'), findsOneWidget);
    });
  });

  group('the document — BR-119', () {
    testWidgets('the number is enabled only with a type, and holds 20 '
        'characters', (tester) async {
      await pumpPage(tester);
      final number = find.widgetWithText(
        TextField,
        PurchasesStrings.documentNumber,
      );
      expect(tester.widget<TextField>(number).enabled, isFalse);

      await tester.tap(
        find.widgetWithText(ChoiceButton, PurchasesStrings.documentBoleta),
      );
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(number).enabled, isTrue);
      expect(
        tester.widget<TextField>(number).maxLength,
        TextLimits.documentNumber,
      );
    });
  });

  group('removing and discarding', () {
    testWidgets('a line can be removed', (tester) async {
      await pumpPage(tester);
      await scan(tester, '7751234000011');

      await tapText(tester, PurchasesStrings.removeLine);

      expect(find.text('Ron Cartavio 750ml'), findsNothing);
    });

    testWidgets('discarding a purchase with lines asks first', (tester) async {
      await pumpPage(tester);
      await scan(tester, '7751234000011');

      await tapText(tester, PurchasesStrings.discard);
      expect(
        find.text(
          AppStrings.replace(PurchasesStrings.discardQuestion, {'n': '1'}),
        ),
        findsOneWidget,
      );
      await tapText(tester, PurchasesStrings.discardBack);
      expect(find.text('Ron Cartavio 750ml'), findsOneWidget);

      await tapText(tester, PurchasesStrings.discard);
      await tapText(tester, PurchasesStrings.discardConfirm);
      expect(find.text('Ron Cartavio 750ml'), findsNothing);
      expect(find.text(PurchasesStrings.emptyPurchase), findsOneWidget);
    });

    group('closing the program', () {
      /// What Windows asks the app when she closes its window.
      Future<AppExitResponse> closeWindow(WidgetTester tester) async {
        final answer = tester.binding.handleRequestAppExit();
        await tester.pumpAndSettle();
        return answer;
      }

      final question = find.text(
        AppStrings.replace(PurchasesStrings.discardQuestion, {'n': '1'}),
      );

      testWidgets('with a line asks first, and "Volver" keeps the program open '
          'and the purchase as it was', (tester) async {
        await pumpPage(tester);
        await scan(tester, '7751234000011');
        await typeLine(tester, packs: '6', cost: '24');

        final answer = tester.binding.handleRequestAppExit();
        await tester.pumpAndSettle();
        expect(question, findsOneWidget);
        await tapText(tester, PurchasesStrings.discardBack);

        expect(await answer, AppExitResponse.cancel);
        expect(find.text('Ron Cartavio 750ml'), findsOneWidget);
        expect(find.text('S/ 144.00'), findsWidgets);
      });

      testWidgets('"Descartar" closes it', (tester) async {
        await pumpPage(tester);
        await scan(tester, '7751234000011');

        final answer = tester.binding.handleRequestAppExit();
        await tester.pumpAndSettle();
        await tapText(tester, PurchasesStrings.discardConfirm);

        expect(await answer, AppExitResponse.exit);
      });

      testWidgets('asks from another tab too', (tester) async {
        await pumpPage(tester);
        await scan(tester, '7751234000011');
        await setTabShown(tester, shown: false);

        final answer = tester.binding.handleRequestAppExit();
        await tester.pumpAndSettle();
        expect(question, findsOneWidget);
        await tapText(tester, PurchasesStrings.discardBack);

        expect(await answer, AppExitResponse.cancel);
      });

      testWidgets('closing again while it asks does not ask twice, nor '
          'closes', (tester) async {
        await pumpPage(tester);
        await scan(tester, '7751234000011');

        final first = tester.binding.handleRequestAppExit();
        await tester.pumpAndSettle();

        expect(await closeWindow(tester), AppExitResponse.cancel);
        expect(question, findsOneWidget);

        await tapText(tester, PurchasesStrings.discardBack);
        expect(await first, AppExitResponse.cancel);
      });

      testWidgets('with no line, on the summary or on the authorization panel '
          'closes without asking', (tester) async {
        await pumpPage(tester);
        expect(await closeWindow(tester), AppExitResponse.exit);

        await scan(tester, '7751234000011');
        await typeLine(tester, packs: '6', cost: '24');
        await tester.tap(recordButton());
        await tester.pumpAndSettle();
        expect(find.text(PurchasesStrings.newPurchase), findsOneWidget);
        expect(await closeWindow(tester), AppExitResponse.exit);

        await pumpPage(tester, user: signedInAssistant());
        expect(await closeWindow(tester), AppExitResponse.exit);
        expect(find.byType(AlertDialog), findsNothing);
      });

      testWidgets('while it records does not close, and does not say that a '
          'purchase being written is lost', (tester) async {
        final recording = Completer<Result<RecordedPurchase, AppError>>();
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
        ).thenAnswer((_) => recording.future);
        await pumpPage(tester);
        await scan(tester, '7751234000011');
        await typeLine(tester, packs: '6', cost: '24');
        await tester.tap(recordButton());
        await tester.pumpAndSettle();

        final answer = await closeWindow(tester);
        final asked = find.byType(AlertDialog).evaluate().isNotEmpty;
        recording.complete(const Success(recorded));
        await tester.pumpAndSettle();

        expect(answer, AppExitResponse.cancel);
        expect(asked, isFalse);
        expect(await closeWindow(tester), AppExitResponse.exit);
      });
    });

    testWidgets('leaving the tab keeps the purchase as it was', (tester) async {
      await pumpPage(tester);
      await scan(tester, '7751234000011');
      await typeLine(tester, packs: '6', cost: '24');

      await setTabShown(tester, shown: false);
      await setTabShown(tester, shown: true);

      expect(find.text('Ron Cartavio 750ml'), findsOneWidget);
      expect(find.text('S/ 144.00'), findsWidgets);
    });
  });

  testWidgets('ten lines fit the store screen', (tester) async {
    final many = [
      for (var i = 0; i < 10; i++)
        buildPurchasableProduct(
          id: 'p$i',
          name: 'Producto con un nombre bastante largo número $i',
          packagings: [
            buildPurchasablePackaging(id: 'u$i', barcode: '77500000000$i'),
          ],
        ),
    ];
    when(repository.watchPurchasableProducts)
        .thenAnswer((_) => Stream.value(many));
    await pumpPage(tester);

    for (var i = 0; i < 10; i++) {
      await scan(tester, '77500000000$i');
    }

    expect(tester.takeException(), isNull);
  });

  group('BR-127: the supplier', () {
    final demo = buildSupplier(ruc: '20000000001');
    final noRuc = buildSupplier(id: 'supplier-2', name: 'Proveedor Sin RUC');
    const demoChoice = 'Distribuidora Demo SAC · RUC 20000000001';

    setUp(() {
      when(suppliersRepository.watchSuppliers)
          .thenAnswer((_) => Stream.value([demo, noRuc]));
    });

    Finder picker() => find.byType(DropdownButton<String?>);
    Finder pickerRow() => find.byType(SupplierPicker);
    Finder newSupplierButton() =>
        find.widgetWithText(OutlinedButton, PurchasesStrings.newSupplier);
    Finder suppliersButton() =>
        find.widgetWithText(OutlinedButton, PurchasesStrings.suppliers);

    FocusNode focusOf(WidgetTester tester, Finder field) => tester
        .widget<EditableText>(
          find.descendant(of: field, matching: find.byType(EditableText)),
        )
        .focusNode;

    String? chosenId(WidgetTester tester) =>
        tester.widget<DropdownButton<String?>>(picker()).value;

    Future<void> choose(WidgetTester tester, String label) async {
      await tester.tap(picker());
      await tester.pumpAndSettle();
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
    }

    testWidgets('ADR-0038: at 1366×768 the supplier row sits between the '
        'document and the search, no taller than the document row, and a '
        'line still shows whole', (tester) async {
      await loadAppFont(tester);
      await pumpPage(tester);

      final document = tester.getRect(find.byType(DocumentFields));
      final supplier = tester.getRect(pickerRow());
      final search = tester.getRect(searchField());
      expect(supplier.top, greaterThanOrEqualTo(document.bottom));
      expect(supplier.bottom, lessThanOrEqualTo(search.top));
      expect(supplier.height, lessThanOrEqualTo(document.height));

      await scan(tester, '7750182000123');
      expect(isInSight(tester, find.byType(PurchaseLineRow).first), isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the picker offers "Sin proveedor" first, then the '
        'suppliers in order, with the RUC of those that have one', (
      tester,
    ) async {
      await pumpPage(tester);
      expect(find.text(PurchasesStrings.supplier), findsOneWidget);
      expect(chosenId(tester), isNull);
      expect(find.text(PurchasesStrings.noSupplier), findsOneWidget);

      await tester.tap(picker());
      await tester.pumpAndSettle();

      final items = tester
          .widgetList<DropdownMenuItem<String?>>(
            find.byType(DropdownMenuItem<String?>),
          )
          .map((item) => (item.child as Text).data)
          .toSet()
          .toList();
      expect(items, [
        PurchasesStrings.noSupplier,
        demoChoice,
        'Proveedor Sin RUC',
      ]);
    });

    testWidgets('BR-92: the search keeps the keyboard on opening; the picker '
        'is reached with the keyboard, and choosing there leaves it on the '
        'picker', (tester) async {
      await pumpPage(tester);
      expect(focusOf(tester, searchField()).hasFocus, isTrue);
      final pickerFocus = tester
          .widget<DropdownButton<String?>>(picker())
          .focusNode!;

      // Shift+Tab from the search: past "Nuevo proveedor", to the picker.
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shift);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shift);
      await tester.pumpAndSettle();
      expect(pickerFocus.hasFocus, isTrue);

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();

      expect(chosenId(tester), 'supplier-1');
      expect(pickerFocus.hasFocus, isTrue);
      expect(focusOf(tester, searchField()).hasFocus, isFalse);
    });

    testWidgets('choosing a supplier, or "Sin proveedor", keeps the lines and '
        'the total', (tester) async {
      await pumpPage(tester);
      await scan(tester, '7751234000011');
      await typeLine(tester, packs: '6', cost: '24');

      await choose(tester, demoChoice);
      expect(chosenId(tester), 'supplier-1');
      expect(find.text('Ron Cartavio 750ml'), findsOneWidget);
      expect(find.text('S/ 144.00'), findsWidgets);

      await choose(tester, PurchasesStrings.noSupplier);
      expect(chosenId(tester), isNull);
      expect(find.text('Ron Cartavio 750ml'), findsOneWidget);
      expect(find.text('S/ 144.00'), findsWidgets);
    });

    testWidgets('BR-127: "Registrar compra" records the supplier chosen', (
      tester,
    ) async {
      await pumpPage(tester);
      await scan(tester, '7751234000011');
      await typeLine(tester, packs: '6', cost: '24');
      await choose(tester, 'Proveedor Sin RUC');

      await tapText(tester, PurchasesStrings.record);

      expect(recordedWith![#supplierId], 'supplier-2');
    });

    testWidgets('BR-113: the administrator sees "Nuevo proveedor" and '
        '"Proveedores"', (tester) async {
      await pumpPage(tester);

      expect(newSupplierButton(), findsOneWidget);
      expect(suppliersButton(), findsOneWidget);
    });

    testWidgets('BR-113: the authorized assistant chooses a supplier, and '
        'sees neither button', (tester) async {
      await pumpPage(tester, user: signedInAssistant());
      expect(suppliersButton(), findsNothing);

      await tester.enterText(find.byType(TextField), '1234');
      await tester.pump();
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(picker(), findsOneWidget);
      expect(newSupplierButton(), findsNothing);
      expect(suppliersButton(), findsNothing);
      await choose(tester, demoChoice);
      expect(chosenId(tester), 'supplier-1');
    });

    testWidgets('"Proveedores" is not on the loading, the failed or the '
        'summary screens', (tester) async {
      final products = StreamController<List<PurchasableProduct>>();
      addTearDown(products.close);
      when(repository.watchPurchasableProducts)
          .thenAnswer((_) => products.stream);
      final who = signedInAdmin();
      final bloc = PurchaseBloc(
        repository,
        who,
        administratorPin,
        RecordPurchaseUseCase(repository, who),
        suppliersRepository,
        SaveSupplierUseCase(suppliersRepository, who),
      )..add(const PurchaseEvent.started());
      addTearDown(bloc.close);
      // The spinner never settles: pumped by hand.
      await pumpHosted(
        tester,
        BlocProvider.value(value: bloc, child: const PurchasePageBody()),
      );
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text(PurchasesStrings.suppliers), findsNothing);

      products.add(catalog);
      await tester.pumpAndSettle();
      await scan(tester, '7751234000011');
      await typeLine(tester, packs: '6', cost: '24');
      await tapText(tester, PurchasesStrings.record);
      expect(find.text(PurchasesStrings.newPurchase), findsOneWidget);
      expect(find.text(PurchasesStrings.suppliers), findsNothing);

      products.addError(Exception('disk'));
      await tester.pumpAndSettle();
      expect(find.text(PurchasesStrings.loadFailed), findsOneWidget);
      expect(find.text(PurchasesStrings.suppliers), findsNothing);
    });

    testWidgets('BR-127: "Nuevo proveedor" saves one, chooses it before the '
        'list holds it, and says so', (tester) async {
      final saved = buildSupplier(id: 'supplier-3', name: 'Bebidas Andinas');
      when(
        () => suppliersRepository.saveSupplier(
          id: null,
          name: 'Bebidas Andinas',
          ruc: null,
          phone: null,
          notes: null,
        ),
      ).thenAnswer((_) async => Success(saved));
      await pumpPage(tester);

      await tapText(tester, PurchasesStrings.newSupplier);
      await tester.enterText(
        find.widgetWithText(TextFormField, PurchasesStrings.supplierNameLabel),
        'Bebidas Andinas',
      );
      await tapText(tester, PurchasesStrings.supplierSave);

      expect(find.byType(AlertDialog), findsNothing);
      expect(chosenId(tester), 'supplier-3');
      expect(find.text('Bebidas Andinas'), findsOneWidget);
      expect(
        find.text(
          AppStrings.replace(PurchasesStrings.supplierSaved, {
            'name': 'Bebidas Andinas',
          }),
        ),
        findsOneWidget,
      );
    });

    testWidgets('BR-127: a duplicate is told inside the dialog', (
      tester,
    ) async {
      when(
        () => suppliersRepository.saveSupplier(
          id: any(named: 'id'),
          name: any(named: 'name'),
          ruc: any(named: 'ruc'),
          phone: any(named: 'phone'),
          notes: any(named: 'notes'),
        ),
      ).thenAnswer(
        (_) async => const Error(
          AppError.business(
            message: 'Ya hay un proveedor llamado Distribuidora Demo SAC.',
            code: 'BR-127',
            context: 'saveSupplier',
          ),
        ),
      );
      await pumpPage(tester);

      await tapText(tester, PurchasesStrings.newSupplier);
      await tester.enterText(
        find.widgetWithText(TextFormField, PurchasesStrings.supplierNameLabel),
        'distribuidora demo sac',
      );
      await tapText(tester, PurchasesStrings.supplierSave);

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(
        find.text('Ya hay un proveedor llamado Distribuidora Demo SAC.'),
        findsOneWidget,
      );
      expect(chosenId(tester), isNull);
    });

    testWidgets('the picker, "Nuevo proveedor" and "Proveedores" are disabled '
        'while the purchase is being recorded', (tester) async {
      final pending = Completer<Result<RecordedPurchase, AppError>>();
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
      ).thenAnswer((_) => pending.future);
      await pumpPage(tester);
      await scan(tester, '7751234000011');
      await typeLine(tester, packs: '6', cost: '24');

      await tester.tap(recordButton());
      await tester.pump();

      expect(
        tester.widget<DropdownButton<String?>>(picker()).onChanged,
        isNull,
      );
      expect(
        tester.widget<OutlinedButton>(newSupplierButton()).onPressed,
        isNull,
      );
      expect(
        tester.widget<OutlinedButton>(suppliersButton()).onPressed,
        isNull,
      );

      pending.complete(const Success(recorded));
      await tester.pumpAndSettle();
    });

    testWidgets('suppliers that cannot be read leave only "Sin proveedor", '
        'say so beside it, and the purchase records with none', (tester) async {
      when(suppliersRepository.watchSuppliers)
          .thenAnswer((_) => Stream.error(Exception('disk')));
      await pumpPage(tester);

      expect(find.text(PurchasesStrings.suppliersLoadFailed), findsOneWidget);
      await tester.tap(picker());
      await tester.pumpAndSettle();
      expect(find.byType(DropdownMenuItem<String?>), findsWidgets);
      expect(find.text(demoChoice), findsNothing);
      await tester.tap(find.text(PurchasesStrings.noSupplier).last);
      await tester.pumpAndSettle();

      await scan(tester, '7751234000011');
      await typeLine(tester, packs: '6', cost: '24');
      await tapText(tester, PurchasesStrings.record);

      expect(recordedWith, isNotNull);
      expect(recordedWith![#supplierId], isNull);
    });

    testWidgets('a purchase with a supplier and no lines discards without '
        'asking', (tester) async {
      await pumpPage(tester);
      await choose(tester, demoChoice);

      await tapText(tester, PurchasesStrings.discard);

      expect(find.byType(AlertDialog), findsNothing);
      expect(chosenId(tester), isNull);
    });

    testWidgets('BR-127: the summary names the supplier the transaction '
        'read', (tester) async {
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
      ).thenAnswer(
        (_) async =>
            Success(recorded.copyWith(supplierName: 'Distribuidora Demo SAC')),
      );
      await pumpPage(tester);
      await scan(tester, '7751234000011');
      await typeLine(tester, packs: '6', cost: '24');
      await choose(tester, demoChoice);

      await tapText(tester, PurchasesStrings.record);

      expect(find.text('Proveedor: Distribuidora Demo SAC'), findsOneWidget);
    });

    testWidgets('the summary of a purchase with no supplier names none', (
      tester,
    ) async {
      await pumpPage(tester);
      await scan(tester, '7751234000011');
      await typeLine(tester, packs: '6', cost: '24');

      await tapText(tester, PurchasesStrings.record);

      expect(find.text(PurchasesStrings.newPurchase), findsOneWidget);
      expect(find.textContaining('Proveedor:'), findsNothing);
    });
  });
}
