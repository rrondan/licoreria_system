import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/catalog/presentation/bloc/catalog_bloc.dart';
import 'package:licoreria_system/features/catalog/presentation/widgets/atoms.dart';
import 'package:licoreria_system/features/catalog/presentation/widgets/organisms.dart';

import '../../../../../support/catalog_fixtures.dart';
import '../../../../../support/widget_host.dart';

void main() {
  final state = CatalogState.ready(
    products: [
      buildEntry(product: buildProduct(id: 'a')),
      buildEntry(product: buildProduct(id: 'b', currentStock: 3)),
      buildEntry(
        product: buildProduct(id: 'c', categoryId: 'cat-2', isActive: false),
      ),
    ],
    categories: [
      buildCategory(),
      buildCategory(id: 'cat-2', name: 'Gaseosa', sortOrder: 1),
    ],
  );

  testWidgets('should count the catalog on every chip', (tester) async {
    await pumpHosted(
      tester,
      CatalogFilterBar(state: state, onSelected: (_) {}),
    );

    expect(find.text('Todas · 3'), findsOneWidget);
    expect(find.text('Cerveza · 2'), findsOneWidget);
    expect(find.text('Gaseosa · 1'), findsOneWidget);
    // BR-64: only the active product at or below its level.
    expect(find.text('Por reponer · 1'), findsOneWidget);
    expect(find.text('Inactivos · 1'), findsOneWidget);
  });

  testWidgets('should report the chip she picked', (tester) async {
    CatalogFilter? picked;
    await pumpHosted(
      tester,
      CatalogFilterBar(state: state, onSelected: (filter) => picked = filter),
    );

    await tester.tap(find.text('Gaseosa · 1'));

    expect(picked, const CatalogFilter.category('cat-2'));
  });

  final withPending = CatalogState.ready(
    products: [
      buildEntry(product: buildProduct(id: 'a', pendingReview: true)),
      buildEntry(product: buildProduct(id: 'b', pendingReview: true)),
      buildEntry(
        product: buildProduct(id: 'c', isActive: false, pendingReview: true),
      ),
      buildEntry(product: buildProduct(id: 'd')),
    ],
    categories: [buildCategory()],
  );

  testWidgets('BR-114: should count the active products pending review', (
    tester,
  ) async {
    await pumpHosted(
      tester,
      CatalogFilterBar(state: withPending, onSelected: (_) {}),
    );

    expect(find.text('Por revisar · 2'), findsOneWidget);
  });

  testWidgets('BR-114: should sit between Por reponer and Inactivos', (
    tester,
  ) async {
    await pumpHosted(
      tester,
      CatalogFilterBar(state: withPending, onSelected: (_) {}),
    );

    final restock = tester.getTopLeft(find.text('Por reponer · 0'));
    final pending = tester.getTopLeft(find.text('Por revisar · 2'));
    final inactive = tester.getTopLeft(find.text('Inactivos · 1'));
    expect(restock.dy, pending.dy);
    expect(pending.dy, inactive.dy);
    expect(restock.dx, lessThan(pending.dx));
    expect(pending.dx, lessThan(inactive.dx));
  });

  testWidgets('BR-114: should say zero with nothing pending', (tester) async {
    await pumpHosted(
      tester,
      CatalogFilterBar(state: state, onSelected: (_) {}),
    );

    expect(find.text('Por revisar · 0'), findsOneWidget);
  });

  testWidgets('BR-114: should report the pending review filter', (
    tester,
  ) async {
    CatalogFilter? picked;
    await pumpHosted(
      tester,
      CatalogFilterBar(
        state: withPending,
        onSelected: (filter) => picked = filter,
      ),
    );

    await tester.tap(find.text('Por revisar · 2'));

    expect(picked, const CatalogFilter.pendingReview());
  });

  testWidgets('BR-114: should draw the pill neutral, not as a warning', (
    tester,
  ) async {
    await pumpHosted(
      tester,
      CatalogFilterBar(state: withPending, onSelected: (_) {}),
    );

    final pill = tester.widget<FilterPill>(
      find.widgetWithText(FilterPill, 'Por revisar · 2'),
    );
    expect(pill.isWarning, isFalse);
  });
}
