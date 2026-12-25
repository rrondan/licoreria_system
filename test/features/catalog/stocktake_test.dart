import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/database/outbox_writer.dart';
import 'package:licoreria_system/core/database/seeds/demo_seed.dart';
import 'package:licoreria_system/core/datasources/cash_session_local_data_source.dart';
import 'package:licoreria_system/core/datasources/inventory_local_data_source.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/data/datasources/catalog_local_data_source.dart';
import 'package:licoreria_system/features/catalog/data/repositories/catalog_repository_impl.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/record_stock_exit_usecase.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/record_stocktake_usecase.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/set_product_active_usecase.dart';
import 'package:licoreria_system/features/catalog/presentation/bloc/catalog_bloc.dart';
import 'package:licoreria_system/features/catalog/presentation/pages/catalog_page.dart';
import 'package:licoreria_system/features/catalog/presentation/widgets/widgets.dart';

import '../../support/fake_clock.dart';
import '../../support/license_mocks.dart';
import '../../support/test_database.dart';
import '../../support/user_fixtures.dart';
import '../../support/widget_host.dart';

/// BR-65 end to end, from the catalog screen to a real database. The catalog
/// BLoC is opened once and never asked to reload: what the screen shows after
/// a count is what the database's own stream delivered.
void main() {
  const soda = 'Gaseosa Guaraná 1.5L';
  const sodaBarcode = '7751271008018';
  const beer = 'Cerveza Pilsen 305ml';
  const beerBarcode = '7750182009015';

  testWidgets('BR-65, BR-64: a count should change the table, the pane and '
      '"Por reponer" with no reload', (tester) async {
    // Arrange
    await loadAppFont(tester);
    final db = openTestDatabase();
    // The seed hashes the PINs off the test's fake clock.
    await tester.runAsync(() => DemoSeed.apply(db));
    final clock = FakeClock();
    final outbox = OutboxWriter(db, clock);
    final repository = CatalogRepositoryImpl(
      CatalogLocalDataSource(
        db,
        clock,
        outbox,
        InventoryLocalDataSource(db, clock, outbox),
        CashSessionLocalDataSource(db, clock, outbox),
      ),
    );
    final admin = signedInAdmin();
    final bloc = CatalogBloc(
      repository,
      SetProductActiveUseCase(repository, admin),
      RecordStocktakeUseCase(repository, admin),
      RecordStockExitUseCase(repository, admin, FakeLicensing()),
    )..add(const CatalogEvent.opened());
    await pumpHosted(
      tester,
      BlocProvider.value(
        value: bloc,
        child: const CatalogPageBody(canEdit: true),
      ),
    );
    await tester.pumpAndSettle();

    Finder inTable(Finder finder) =>
        find.descendant(of: find.byType(CatalogTable), matching: finder);
    Finder inPane(Finder finder) =>
        find.descendant(of: find.byType(CatalogDetailPane), matching: finder);
    Finder paneStock(int units) =>
        inPane(find.text('$units unidades', findRichText: true));
    int restockCount() => bloc.state.countFor(const CatalogFilter.restock());

    Future<void> scan(String barcode) async {
      await tester.enterText(find.byType(TextField).first, barcode);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
    }

    Future<void> pick(CatalogFilter filter, String label) async {
      await tester.tap(find.text('$label · ${bloc.state.countFor(filter)}'));
      await tester.pumpAndSettle();
    }

    Future<void> count(int units) async {
      await tester.tap(find.text(CatalogStrings.countProduct));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextFormField),
        ),
        '$units',
      );
      await tester.tap(find.text(CatalogStrings.saveStocktake));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
    }

    await scan(sodaBarcode);
    await pick(const CatalogFilter.restock(), CatalogStrings.filterRestock);
    final listed = restockCount();
    expect(inPane(find.text(soda)), findsOneWidget);
    expect(paneStock(8), findsOneWidget);

    // Act
    await count(30);

    // Assert: it left "Por reponer", and the selection follows the pane.
    expect(find.text('Stock de $soda: 30 unidades.'), findsOneWidget);
    expect(restockCount(), listed - 1);
    expect(inTable(find.text(soda)), findsNothing);
    expect(inPane(find.text(soda)), findsNothing);
    expect(
      bloc.state.currentSelectedProductId,
      bloc.state.selectedEntry?.product.id,
    );

    // Act
    await scan(sodaBarcode);
    expect(paneStock(30), findsOneWidget);
    await count(10);

    // Assert: it is back.
    expect(find.text('Stock de $soda: 10 unidades.'), findsOneWidget);
    expect(restockCount(), listed);
    expect(paneStock(10), findsOneWidget);
    expect(inTable(find.text('10')), findsWidgets);
    await pick(const CatalogFilter.restock(), CatalogStrings.filterRestock);
    expect(inTable(find.text(soda)), findsOneWidget);

    // Act: a product the seed leaves with no movement.
    await scan(beerBarcode);
    await count(12);

    // Assert
    expect(find.text('Stock de $beer: 12 unidades.'), findsOneWidget);
    expect(paneStock(12), findsOneWidget);

    Future<List<(String, int, String?)>> movementsOf(String name) async {
      final product = await (db.select(
        db.productsTable,
      )..where((row) => row.name.equals(name))).getSingle();
      final rows = await (db.select(
        db.stockMovementsTable,
      )..where((row) => row.productId.equals(product.id))).get();
      return [for (final m in rows) (m.type, m.baseQuantity, m.reason)];
    }

    expect(await movementsOf(soda), [
      ('opening_stock', 8, null),
      ('adjustment', 22, 'stocktake'),
      ('adjustment', -20, 'stocktake'),
    ]);
    expect(await movementsOf(beer), [('opening_stock', 12, null)]);

    // drift closes its streams on a timer, which only a pump fires here, so
    // neither close is awaited before it.
    await tester.pumpWidget(const SizedBox.shrink());
    unawaited(bloc.close());
    unawaited(admin.dispose());
    await tester.pump(const Duration(seconds: 1));
    unawaited(db.close());
    await tester.pump(const Duration(seconds: 1));
  });
}
