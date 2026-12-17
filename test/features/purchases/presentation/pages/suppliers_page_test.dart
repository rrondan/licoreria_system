import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/design_system/theme/app_theme.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/purchases/constants/purchases_strings.dart';
import 'package:licoreria_system/features/purchases/domain/entities/supplier.dart';
import 'package:licoreria_system/features/purchases/domain/usecases/save_supplier_usecase.dart';
import 'package:licoreria_system/features/purchases/presentation/bloc/suppliers_bloc.dart';
import 'package:licoreria_system/features/purchases/presentation/pages/suppliers_page.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/purchases_fixtures.dart';
import '../../../../support/purchases_mocks.dart';
import '../../../../support/user_fixtures.dart';
import '../../../../support/widget_host.dart';

/// "Proveedores", the sub-screen of Compras — BR-127, at the store PC's size
/// (ADR-0038).
void main() {
  late MockSuppliersRepository repository;
  late StreamController<List<Supplier>> listed;

  final andinas = buildSupplier(
    id: 'supplier-3',
    name: 'Bebidas Ándinas',
    phone: '987654321',
  );
  final demo = buildSupplier(ruc: '20000000001');

  setUp(() {
    repository = MockSuppliersRepository();
    listed = StreamController<List<Supplier>>();
    when(repository.watchSuppliers).thenAnswer((_) => listed.stream);
  });

  // Not awaited: a stream nobody listened to never says it is done.
  tearDown(() => unawaited(listed.close()));

  /// The page on a real bloc, over the suppliers the test feeds.
  Future<void> open(WidgetTester tester, [List<Supplier>? suppliers]) async {
    final bloc = SuppliersBloc(
      repository,
      SaveSupplierUseCase(repository, signedInAdmin()),
    )..add(const SuppliersEvent.started());
    addTearDown(bloc.close);
    tester.view
      ..physicalSize = storeScreen
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: BlocProvider.value(value: bloc, child: const SuppliersPageBody()),
      ),
    );
    if (suppliers != null) listed.add(suppliers);
    await tester.pump();
    await tester.pump();
  }

  void saves(Supplier saved) => when(
    () => repository.saveSupplier(
      id: any(named: 'id'),
      name: any(named: 'name'),
      ruc: any(named: 'ruc'),
      phone: any(named: 'phone'),
      notes: any(named: 'notes'),
    ),
  ).thenAnswer((_) async => Success(saved));

  Finder field(String label) => find.widgetWithText(TextFormField, label);

  Finder search() =>
      find.widgetWithText(TextField, PurchasesStrings.supplierSearchLabel);

  Future<void> typeSearch(WidgetTester tester, String text) async {
    await tester.enterText(search(), text);
    await tester.pump();
  }

  testWidgets('should lay out more suppliers than fit at 1366×768, and '
      'scroll them', (tester) async {
    // Arrange
    final many = [
      for (var i = 10; i < 40; i++)
        buildSupplier(id: 'supplier-$i', name: 'Proveedor $i'),
    ];

    // Act
    await open(tester, many);

    // Assert — no overflow, and the last one is reached by scrolling.
    expect(tester.takeException(), isNull);
    expect(find.text(PurchasesStrings.suppliers), findsOneWidget);
    expect(find.text('30 proveedores'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Proveedor 39'),
      200,
      scrollable: find.descendant(
        of: find.byType(ListView),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.ensureVisible(find.text('Proveedor 39'));
    await tester.pumpAndSettle();
    expect(isInSight(tester, find.text('Proveedor 39')), isTrue);
  });

  testWidgets('a row should show the name, the RUC or "—", the phone or "—", '
      'and "Editar"', (tester) async {
    // Act
    await open(tester, [andinas, demo]);

    // Assert
    expect(find.text('Bebidas Ándinas'), findsOneWidget);
    expect(find.text('987654321'), findsOneWidget);
    expect(find.text('Distribuidora Demo SAC'), findsOneWidget);
    expect(find.text('20000000001'), findsOneWidget);
    expect(find.text(PurchasesStrings.noValue), findsNWidgets(2));
    expect(
      find.widgetWithText(TextButton, PurchasesStrings.editSupplierAction),
      findsNWidgets(2),
    );
  });

  testWidgets('should list them in the order they are given', (tester) async {
    // Act
    await open(tester, [andinas, demo]);

    // Assert
    expect(
      tester.getTopLeft(find.text('Bebidas Ándinas')).dy,
      lessThan(tester.getTopLeft(find.text('Distribuidora Demo SAC')).dy),
    );
  });

  testWidgets('should count one supplier as "1 proveedor"', (tester) async {
    // Act
    await open(tester, [demo]);

    // Assert
    expect(find.text('1 proveedor'), findsOneWidget);
  });

  testWidgets('the keyboard should start in the search', (tester) async {
    // Act
    await open(tester, [demo]);

    // Assert
    final editable = tester.widget<EditableText>(
      find.descendant(of: search(), matching: find.byType(EditableText)),
    );
    expect(editable.focusNode.hasFocus, isTrue);
  });

  testWidgets('the search should filter as she types, ignoring case and '
      'accents, and the count should stay all of them', (tester) async {
    // Arrange
    await open(tester, [andinas, demo]);

    // Act
    await typeSearch(tester, 'andinas');

    // Assert
    expect(find.text('Bebidas Ándinas'), findsOneWidget);
    expect(find.text('Distribuidora Demo SAC'), findsNothing);
    expect(find.text('2 proveedores'), findsOneWidget);
  });

  testWidgets('a search that matches none should say so', (tester) async {
    // Arrange
    await open(tester, [andinas, demo]);

    // Act
    await typeSearch(tester, '  xyz ');

    // Assert
    expect(find.text('Ningún proveedor coincide con «xyz».'), findsOneWidget);
  });

  testWidgets('with no supplier, it should ask her to register the first', (
    tester,
  ) async {
    // Act
    await open(tester, const []);

    // Assert
    expect(find.text(PurchasesStrings.noSuppliers), findsOneWidget);
    expect(find.text('0 proveedores'), findsOneWidget);
    expect(find.text(PurchasesStrings.newSupplier), findsOneWidget);
  });

  testWidgets('while they are read, it should show it is loading', (
    tester,
  ) async {
    // Act
    await open(tester);

    // Assert
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text(PurchasesStrings.noSuppliers), findsNothing);
  });

  testWidgets('a list that cannot be read should say so, not show none', (
    tester,
  ) async {
    // Arrange
    await open(tester);

    // Act
    listed.addError(Exception('disk'));
    await tester.pump();
    await tester.pump();

    // Assert
    expect(find.text(PurchasesStrings.suppliersLoadFailed), findsOneWidget);
    expect(find.text(PurchasesStrings.noSuppliers), findsNothing);
  });

  testWidgets('"Nuevo proveedor" should save what she typed, close, tell her, '
      'and clear the search', (tester) async {
    // Arrange
    saves(buildSupplier(id: 'supplier-9', name: 'Licores del Norte'));
    await open(tester, [andinas, demo]);
    await typeSearch(tester, 'xyz');

    // Act
    await tester.tap(find.text(PurchasesStrings.newSupplier));
    await tester.pumpAndSettle();
    await tester.enterText(
      field(PurchasesStrings.supplierNameLabel),
      'Licores del Norte',
    );
    await tester.tap(find.text(PurchasesStrings.supplierSave));
    await tester.pumpAndSettle();

    // Assert
    verify(
      () => repository.saveSupplier(
        id: null,
        name: 'Licores del Norte',
        ruc: null,
        phone: null,
        notes: null,
      ),
    ).called(1);
    expect(find.byType(Dialog), findsNothing);
    expect(find.text('Proveedor Licores del Norte guardado.'), findsOneWidget);
    expect(tester.widget<TextField>(search()).controller!.text, isEmpty);
    expect(find.text('Bebidas Ándinas'), findsOneWidget);
  });

  testWidgets('"Editar" should open the supplier\'s own fields and save it '
      'by its id', (tester) async {
    // Arrange
    saves(andinas.copyWith(phone: '912345678'));
    await open(tester, [andinas, demo]);

    // Act
    await tester.tap(
      find
          .widgetWithText(TextButton, PurchasesStrings.editSupplierAction)
          .first,
    );
    await tester.pumpAndSettle();

    // Assert — hers, in the dialog titled for an edit.
    expect(find.text(PurchasesStrings.editSupplier), findsOneWidget);
    expect(
      tester
          .widget<TextFormField>(field(PurchasesStrings.supplierPhoneLabel))
          .controller!
          .text,
      '987654321',
    );

    // Act
    await tester.enterText(
      field(PurchasesStrings.supplierPhoneLabel),
      '912345678',
    );
    await tester.tap(find.text(PurchasesStrings.supplierSave));
    await tester.pumpAndSettle();

    // Assert
    verify(
      () => repository.saveSupplier(
        id: 'supplier-3',
        name: 'Bebidas Ándinas',
        ruc: null,
        phone: '912345678',
        notes: null,
      ),
    ).called(1);
    expect(find.text('Proveedor Bebidas Ándinas guardado.'), findsOneWidget);
  });

  testWidgets('a refusal should show in the dialog, which stays open with '
      'what she typed', (tester) async {
    // Arrange
    when(
      () => repository.saveSupplier(
        id: any(named: 'id'),
        name: any(named: 'name'),
        ruc: any(named: 'ruc'),
        phone: any(named: 'phone'),
        notes: any(named: 'notes'),
      ),
    ).thenAnswer(
      (_) async => const Error(
        AppError.business(
          message: 'Ya hay un proveedor llamado Bebidas Ándinas.',
          code: 'BR-127',
          context: 'saveSupplier',
        ),
      ),
    );
    await open(tester, [andinas, demo]);

    // Act
    await tester.tap(find.text(PurchasesStrings.newSupplier));
    await tester.pumpAndSettle();
    await tester.enterText(
      field(PurchasesStrings.supplierNameLabel),
      'bebidas andinas',
    );
    await tester.tap(find.text(PurchasesStrings.supplierSave));
    await tester.pumpAndSettle();

    // Assert
    expect(
      find.text('Ya hay un proveedor llamado Bebidas Ándinas.'),
      findsOneWidget,
    );
    expect(find.byType(Dialog), findsOneWidget);
    expect(find.text('bebidas andinas'), findsOneWidget);
    expect(find.textContaining('guardado'), findsNothing);
  });
}
