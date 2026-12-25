import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/database/outbox_writer.dart';
import 'package:licoreria_system/core/database/seeds/demo_seed.dart';
import 'package:licoreria_system/core/datasources/cash_session_local_data_source.dart';
import 'package:licoreria_system/core/datasources/inventory_local_data_source.dart';
import 'package:licoreria_system/core/inventory/stock_exit_type.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/data/datasources/catalog_local_data_source.dart';
import 'package:licoreria_system/features/catalog/data/repositories/catalog_repository_impl.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/record_stock_exit_usecase.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/record_stocktake_usecase.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/set_product_active_usecase.dart';
import 'package:licoreria_system/features/catalog/presentation/bloc/catalog_bloc.dart';
import 'package:licoreria_system/features/catalog/presentation/pages/catalog_page.dart';
import 'package:licoreria_system/features/catalog/presentation/widgets/widgets.dart';

import '../../support/cash_fixtures.dart';
import '../../support/fake_clock.dart';
import '../../support/license_mocks.dart';
import '../../support/sales_fixtures.dart';
import '../../support/test_database.dart';
import '../../support/user_fixtures.dart';
import '../../support/widget_host.dart';

/// BR-62 and BR-63 end to end, from the catalog screen to a real database. The
/// catalog BLoC is opened once and never asked to reload.
void main() {
  const beer = 'Cerveza Cusqueña 620ml retornable';
  const beerBarcode = '7750182003013';

  testWidgets('BR-62, BR-63, BR-64: an exit should change the table, the pane '
      'and "Por reponer" with no reload, and what was paid should need a '
      'session', (tester) async {
    // Arrange
    await loadAppFont(tester);
    final db = openTestDatabase();
    // The seed hashes the PINs off the test's fake clock.
    await tester.runAsync(() async {
      await DemoSeed.apply(db);
      await insertTestUser(db);
    });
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
    Finder paneStock(int units) => find.descendant(
      of: find.byType(CatalogDetailPane),
      matching: find.text('$units unidades', findRichText: true),
    );
    int restockCount() => bloc.state.countFor(const CatalogFilter.restock());

    Future<void> fill(String label, String text) async {
      await tester.enterText(find.widgetWithText(TextFormField, label), text);
      await tester.pump();
    }

    Future<void> save() async {
      await tester.tap(find.text(CatalogStrings.saveStockExit));
      await tester.pumpAndSettle();
    }

    Future<void> record(
      String type,
      int units,
      String reason, {
      String? amount,
    }) async {
      await tester.tap(find.text(CatalogStrings.recordStockExit));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButtonFormField<StockExitType>));
      await tester.pumpAndSettle();
      await tester.tap(find.text(type).last);
      await tester.pumpAndSettle();
      await fill(CatalogStrings.stockExitUnitsLabel, '$units');
      await fill(CatalogStrings.stockExitReasonLabel, reason);
      if (amount != null) {
        await fill(CatalogStrings.stockExitAmountLabel, amount);
      }
      await save();
    }

    await tester.enterText(find.byType(TextField).first, beerBarcode);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(paneStock(48), findsOneWidget);
    final listed = restockCount();

    // Act: under its reorder level of 12.
    await record('Merma', 38, 'Se cayó la ruma');

    // Assert
    expect(find.byType(AlertDialog), findsNothing);
    expect(
      find.text('Salida registrada. Stock de $beer: 10 unidades.'),
      findsOneWidget,
    );
    expect(paneStock(10), findsOneWidget);
    expect(inTable(find.text('10')), findsWidgets);
    expect(restockCount(), listed + 1);
    expect(
      find.text('${CatalogStrings.filterRestock} · ${listed + 1}'),
      findsOneWidget,
    );

    // Act: paid, with no session to put it in.
    await record('Salida externa', 3, 'Para el vecino', amount: '12.50');

    // Assert
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text(CatalogStrings.stockExitNoOpenSession), findsOneWidget);
    expect(paneStock(10), findsOneWidget);

    // Act: the same, with nothing paid.
    await fill(CatalogStrings.stockExitAmountLabel, '');
    await save();

    // Assert
    expect(find.byType(AlertDialog), findsNothing);
    expect(paneStock(7), findsOneWidget);
    expect(await db.select(db.cashMovementsTable).get(), isEmpty);

    // Act: paid, with today's session.
    await openSalesSession(db);
    await record('Salida externa', 2, 'Para la vecina', amount: '12.50');

    // Assert
    expect(
      find.text(
        'Salida registrada. Stock de $beer: 5 unidades. Entraron S/ 12.50 a '
        'la caja.',
      ),
      findsOneWidget,
    );
    expect(paneStock(5), findsOneWidget);
    final cash = await db.select(db.cashMovementsTable).getSingle();
    expect((cash.amount, cash.reason), (1250, 'Para la vecina'));

    final product = await (db.select(
      db.productsTable,
    )..where((row) => row.name.equals(beer))).getSingle();
    final movements = await (db.select(
      db.stockMovementsTable,
    )..where((row) => row.productId.equals(product.id))).get();
    expect(
      [for (final m in movements) (m.type, m.baseQuantity, m.reason)],
      [
        ('opening_stock', 48, null),
        ('shrinkage', -38, 'Se cayó la ruma'),
        ('external_withdrawal', -3, 'Para el vecino'),
        ('external_withdrawal', -2, 'Para la vecina'),
      ],
    );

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
