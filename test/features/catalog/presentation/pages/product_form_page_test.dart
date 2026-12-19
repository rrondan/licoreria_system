import 'dart:async';
import 'dart:ui' show AppExitResponse;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/theme/app_theme.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/domain/entities/product_with_packagings.dart';
import 'package:licoreria_system/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/save_product_usecase.dart';
import 'package:licoreria_system/features/catalog/presentation/bloc/product_form_bloc.dart';
import 'package:licoreria_system/features/catalog/presentation/pages/product_form_page.dart';
import 'package:licoreria_system/features/catalog/presentation/widgets/organisms.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/catalog_fixtures.dart';

class _MockCatalogRepository extends Mock implements CatalogRepository {}

class _MockSaveProductUseCase extends Mock implements SaveProductUseCase {}

/// What the router shows at `/` — the real catalog is not under test here.
const _catalogStandIn = 'catalog';

/// The product form's two ways of not losing data: the confirmation before
/// un-flagging a linked envase (D6.1) and the retry after a failed load.
/// Mounted without `getIt`, the same way as `catalog_page_test.dart`.
void main() {
  late _MockCatalogRepository repository;
  late _MockSaveProductUseCase saveProduct;

  final crate = buildEntry(
    product: buildProduct(
      id: 'prod-crate',
      name: 'Jaba plástica x12',
      isReturnable: true,
      isChillable: false,
    ),
    // Not chillable, so no surcharge (INV-05).
    packagings: [
      buildPackaging(
        id: 'p-crate',
        productId: 'prod-crate',
        chilledSurcharge: null,
      ),
    ],
  );
  final linking = [
    buildEntry(
      product: buildProduct(id: 'prod-a', name: 'Cerveza Pilsen 650ml'),
      packagings: [buildPackaging(id: 'pa', name: 'Jaba x12', factor: 12)],
    ),
    buildEntry(
      product: buildProduct(id: 'prod-b', name: 'Cerveza Cusqueña 620ml'),
      packagings: [buildPackaging(id: 'pb', name: 'Jaba x12', factor: 12)],
    ),
  ];

  setUpAll(() {
    registerFallbackValue(
      SaveProductParams(
        product: buildProduct(),
        isNew: false,
        packagings: const [],
        returnableLinksByPackagingId: const {},
      ),
    );
  });

  setUp(() {
    repository = _MockCatalogRepository();
    saveProduct = _MockSaveProductUseCase();
    when(() => repository.watchCatalog())
        .thenAnswer((_) => Stream.value([crate]));
    when(() => repository.watchCategories())
        .thenAnswer((_) => Stream.value([buildCategory()]));
    when(() => repository.findReturnableLinks(any()))
        .thenAnswer((_) async => const Success({}));
    when(() => repository.findPackagingsLinkingTo('prod-crate'))
        .thenAnswer((_) async => Success(linking));
  });

  Future<void> pumpForm(WidgetTester tester) async {
    // The store PC's screen (ADR-0038): the two-column form is laid out for
    // it, and an overflow at that size fails the test.
    tester.view
      ..physicalSize = const Size(1366, 768)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final bloc = ProductFormBloc(repository, saveProduct)
      ..add(const ProductFormEvent.opened('prod-crate'));
    addTearDown(bloc.close);
    // A saved form goes back to the catalog with `context.go('/')`.
    final router = GoRouter(
      initialLocation: '/edit',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Text(_catalogStandIn),
          routes: [
            GoRoute(
              path: 'edit',
              builder: (_, _) => BlocProvider.value(
                value: bloc,
                child: const ProductFormPageBody(),
              ),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.lightTheme, routerConfig: router),
    );
    await tester.pumpAndSettle();
  }

  Future<void> unflagAndSave(WidgetTester tester) async {
    await tester.tap(find.text(CatalogStrings.isReturnableLabel));
    await tester.pumpAndSettle();
    await tester.tap(find.text(CatalogStrings.saveProduct));
    await tester.pumpAndSettle();
  }

  group('un-flagging a linked envase — D6.1, decided 2026-12-09', () {
    testWidgets('should list the packagings that lose the deposit and ask', (
      tester,
    ) async {
      // Arrange
      await pumpForm(tester);

      // Act
      await unflagAndSave(tester);

      // Assert
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(
        find.text(
          AppStrings.replace(CatalogStrings.unlinkConfirmTitleMany, {
            'count': '2',
          }),
        ),
        findsOneWidget,
      );
      expect(find.text('Cerveza Pilsen 650ml · Jaba x12'), findsOneWidget);
      expect(find.text('Cerveza Cusqueña 620ml · Jaba x12'), findsOneWidget);
      expect(find.text(CatalogStrings.unlinkConfirmMessage), findsOneWidget);
      verifyNever(() => saveProduct(any()));
    });

    testWidgets('should switch it back on and save nothing on Cancelar', (
      tester,
    ) async {
      // Arrange
      await pumpForm(tester);
      await unflagAndSave(tester);

      // Act
      await tester.tap(find.text(AppStrings.cancel));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(AlertDialog), findsNothing);
      final toggle = tester.widget<SwitchListTile>(
        find.widgetWithText(SwitchListTile, CatalogStrings.isReturnableLabel),
      );
      expect(toggle.value, isTrue);
      verifyNever(() => saveProduct(any()));
    });

    testWidgets('should save un-flagged once she confirms', (tester) async {
      // Arrange
      when(() => saveProduct(any())).thenAnswer((_) async => Success(crate));
      await pumpForm(tester);
      await unflagAndSave(tester);

      // Act
      await tester.tap(find.text(CatalogStrings.unlinkConfirmAction));
      await tester.pumpAndSettle();

      // Assert
      final captured =
          verify(() => saveProduct(captureAny())).captured.single
              as SaveProductParams;
      expect(captured.product.isReturnable, isFalse);
      expect(find.text(_catalogStandIn), findsOneWidget);
    });

    testWidgets('should use the singular title for a single packaging', (
      tester,
    ) async {
      // Arrange
      when(() => repository.findPackagingsLinkingTo('prod-crate'))
          .thenAnswer((_) async => Success([linking.first]));
      await pumpForm(tester);

      // Act
      await unflagAndSave(tester);

      // Assert
      expect(find.text(CatalogStrings.unlinkConfirmTitleOne), findsOneWidget);
      expect(find.text('Cerveza Pilsen 650ml · Jaba x12'), findsOneWidget);
    });

    testWidgets('should treat tapping outside the dialog as declining it', (
      tester,
    ) async {
      // Arrange
      await pumpForm(tester);
      await unflagAndSave(tester);

      // Act — the barrier resolves the dialog to null.
      await tester.tapAt(const Offset(2, 2));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(AlertDialog), findsNothing);
      final toggle = tester.widget<SwitchListTile>(
        find.widgetWithText(SwitchListTile, CatalogStrings.isReturnableLabel),
      );
      expect(toggle.value, isTrue);
      verifyNever(() => saveProduct(any()));
    });

    testWidgets('should stay on the form when the confirmed save fails', (
      tester,
    ) async {
      // Arrange
      when(() => saveProduct(any())).thenAnswer(
        (_) async => const Error(
          AppError.persistence(
            message: 'La base de datos está ocupada.',
            code: '5',
            context: 'saveProduct',
          ),
        ),
      );
      await pumpForm(tester);
      await unflagAndSave(tester);

      // Act
      await tester.tap(find.text(CatalogStrings.unlinkConfirmAction));
      await tester.pumpAndSettle();

      // Assert — nothing navigated away and the dialog does not reopen.
      verify(() => saveProduct(any())).called(1);
      expect(find.text(_catalogStandIn), findsNothing);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text(CatalogStrings.isReturnableLabel), findsOneWidget);
    });
  });

  testWidgets('should offer Reintentar after a failed load, and open the form '
      'when it works', (tester) async {
    // Arrange — a backup holding the database, then released.
    var calls = 0;
    when(() => repository.findReturnableLinks('prod-crate'))
        .thenAnswer((_) async {
          calls++;
          return calls == 1
              ? const Error(
                  AppError.persistence(
                    message: 'La base de datos está ocupada.',
                    code: '5',
                    context: 'findReturnableLinks',
                  ),
                )
              : const Success({});
        });
    await pumpForm(tester);
    expect(find.text('La base de datos está ocupada.'), findsOneWidget);

    // Act
    await tester.tap(find.text(AppStrings.retry));
    await tester.pumpAndSettle();

    // Assert
    expect(find.text('La base de datos está ocupada.'), findsNothing);
    expect(find.text(CatalogStrings.isReturnableLabel), findsOneWidget);
  });

  testWidgets('should explain under the switch what counts as an envase', (
    tester,
  ) async {
    await pumpForm(tester);

    expect(find.text(CatalogStrings.isReturnableHelp), findsOneWidget);
  });

  group('packaging rows — the whole row edits, ADR-0038', () {
    final sixPack = buildPackaging(
      id: 'p-crate-6',
      productId: 'prod-crate',
      name: 'Pack x6',
      factor: 6,
      // The unit has the code (INV-04), and no surcharge (INV-05).
      barcode: null,
      chilledSurcharge: null,
      isDefault: false,
    );

    setUp(() {
      when(() => repository.watchCatalog()).thenAnswer(
        (_) => Stream.value([
          crate.copyWith(packagings: [...crate.packagings, sixPack]),
        ]),
      );
      when(
        () => repository.setPackagingActive(
          any(),
          isActive: any(named: 'isActive'),
        ),
      ).thenAnswer((_) async => const Success(null));
    });

    final activeToggle = find.widgetWithText(
      SwitchListTile,
      CatalogStrings.isActivePackagingLabel,
    );

    Future<void> openRow(WidgetTester tester, String name) async {
      await tester.tap(
        find.descendant(
          of: find.byType(PackagingsTable),
          matching: find.text(name),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(activeToggle);
      await tester.pumpAndSettle();
    }

    testWidgets('should open the dialog from anywhere on the row', (
      tester,
    ) async {
      await pumpForm(tester);

      await openRow(tester, 'Pack x6');

      final toggle = tester.widget<SwitchListTile>(activeToggle);
      expect(find.text(CatalogStrings.editPackagingTitle), findsOneWidget);
      expect(toggle.value, isTrue);
      expect(toggle.onChanged, isNotNull);
    });

    testWidgets('should lock the base packaging active and say why', (
      tester,
    ) async {
      await pumpForm(tester);

      await openRow(tester, 'Unidad');

      expect(tester.widget<SwitchListTile>(activeToggle).onChanged, isNull);
      expect(
        find.text(CatalogStrings.basePackagingAlwaysActive),
        findsOneWidget,
      );
    });

    testWidgets(
      'D45.3: should keep the switched flag in the draft, and save it with '
      'Guardar',
      (tester) async {
        // Arrange
        when(() => saveProduct(any())).thenAnswer((_) async => Success(crate));
        await pumpForm(tester);
        await openRow(tester, 'Pack x6');

        // Act — the packaging's own button stores nothing.
        await tester.tap(activeToggle);
        await tester.pumpAndSettle();
        await tester.tap(find.text(CatalogStrings.savePackaging));
        await tester.pumpAndSettle();

        // Assert
        verifyNever(
          () => repository.setPackagingActive(
            any(),
            isActive: any(named: 'isActive'),
          ),
        );
        verifyNever(() => saveProduct(any()));

        // Act — the product's does, the flag with the rest.
        await tester.tap(find.text(CatalogStrings.saveProduct));
        await tester.pumpAndSettle();

        // Assert
        final params =
            verify(() => saveProduct(captureAny())).captured.single
                as SaveProductParams;
        expect(
          params.packagings.firstWhere((p) => p.id == 'p-crate-6').isActive,
          isFalse,
        );
      },
    );

    group('leaving with something unsaved — D45.3', () {
      final question = find.text(CatalogStrings.leaveProductFormQuestion);

      Future<void> switchOffSixPack(WidgetTester tester) async {
        await openRow(tester, 'Pack x6');
        await tester.tap(activeToggle);
        await tester.pumpAndSettle();
        await tester.tap(find.text(CatalogStrings.savePackaging));
        await tester.pumpAndSettle();
      }

      void verifyNothingWritten() {
        verifyNever(
          () => repository.setPackagingActive(
            any(),
            isActive: any(named: 'isActive'),
          ),
        );
        verifyNever(() => saveProduct(any()));
      }

      testWidgets('after switching a packaging off, the back arrow asks, and '
          '"Volver" keeps the form as it was', (tester) async {
        // Arrange
        await pumpForm(tester);
        await switchOffSixPack(tester);

        // Act
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();

        // Assert
        expect(question, findsOneWidget);

        // Act
        await tester.tap(find.text(CatalogStrings.leaveProductFormBack));
        await tester.pumpAndSettle();

        // Assert — still editing, the packaging still switched off.
        expect(find.text(CatalogStrings.editProductTitle), findsOneWidget);
        await openRow(tester, 'Pack x6');
        expect(tester.widget<SwitchListTile>(activeToggle).value, isFalse);
        verifyNothingWritten();
      });

      testWidgets('"Salir sin guardar" goes back and writes nothing', (
        tester,
      ) async {
        // Arrange
        await pumpForm(tester);
        await switchOffSixPack(tester);

        // Act
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
        await tester.tap(find.text(CatalogStrings.leaveProductFormConfirm));
        await tester.pumpAndSettle();

        // Assert
        expect(find.text(_catalogStandIn), findsOneWidget);
        verifyNothingWritten();
      });

      testWidgets('with nothing changed, the back arrow leaves without '
          'asking', (tester) async {
        // Arrange
        await pumpForm(tester);

        // Act
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();

        // Assert
        expect(question, findsNothing);
        expect(find.text(_catalogStandIn), findsOneWidget);
      });

      testWidgets('closing the program asks too: "Volver" keeps it open, '
          '"Salir sin guardar" closes it', (tester) async {
        // Arrange
        await pumpForm(tester);
        await switchOffSixPack(tester);

        // Act
        final kept = tester.binding.handleRequestAppExit();
        await tester.pumpAndSettle();
        expect(question, findsOneWidget);
        await tester.tap(find.text(CatalogStrings.leaveProductFormBack));
        await tester.pumpAndSettle();
        final closed = tester.binding.handleRequestAppExit();
        await tester.pumpAndSettle();
        await tester.tap(find.text(CatalogStrings.leaveProductFormConfirm));
        await tester.pumpAndSettle();

        // Assert
        expect(await kept, AppExitResponse.cancel);
        expect(await closed, AppExitResponse.exit);
        verifyNothingWritten();
      });

      final ways = <String, Future<void> Function(WidgetTester)>{
        'the back arrow': (tester) => tester.tap(find.byType(BackButton)),
        'closing the program': (tester) async {
          final answer = tester.binding.handleRequestAppExit();
          await tester.pump();
          // Before the answer, which would never come while it asks.
          expect(question, findsNothing);
          expect(await answer, AppExitResponse.cancel);
        },
      };
      for (final MapEntry(key: way, value: leave) in ways.entries) {
        testWidgets('D49.1: while it saves, $way asks nothing and leaves '
            'nothing', (tester) async {
          // Arrange — a save that has not answered yet.
          final saving = Completer<Result<ProductWithPackagings, AppError>>();
          when(() => saveProduct(any())).thenAnswer((_) => saving.future);
          await pumpForm(tester);
          await switchOffSixPack(tester);
          await tester.tap(find.text(CatalogStrings.saveProduct));
          await tester.pump();

          // Act
          await leave(tester);
          await tester.pump();

          // Assert
          expect(question, findsNothing);
          expect(find.text(CatalogStrings.editProductTitle), findsOneWidget);

          // Act — it answers, and the form leaves by itself.
          saving.complete(Success(crate));
          await tester.pumpAndSettle();

          // Assert
          expect(question, findsNothing);
          expect(find.text(_catalogStandIn), findsOneWidget);
        });
      }

      group('D48.3: closing the program with the packaging dialog open', () {
        final price = find.widgetWithText(
          TextFormField,
          CatalogStrings.priceLabel,
        );
        final title = find.text(CatalogStrings.editPackagingTitle);

        testWidgets('asks when something was typed: "Volver" goes back to the '
            'dialog as it was, "Salir sin guardar" closes it', (tester) async {
          // Arrange
          await pumpForm(tester);
          await openRow(tester, 'Pack x6');
          await tester.enterText(price, '31.50');
          await tester.pumpAndSettle();

          // Act
          final kept = tester.binding.handleRequestAppExit();
          await tester.pumpAndSettle();
          expect(question, findsOneWidget);
          await tester.tap(find.text(CatalogStrings.leaveProductFormBack));
          await tester.pumpAndSettle();

          // Assert
          expect(await kept, AppExitResponse.cancel);
          expect(title, findsOneWidget);
          expect(find.text('31.50'), findsOneWidget);

          // Act
          final closed = tester.binding.handleRequestAppExit();
          await tester.pumpAndSettle();
          await tester.tap(find.text(CatalogStrings.leaveProductFormConfirm));
          await tester.pumpAndSettle();

          // Assert
          expect(await closed, AppExitResponse.exit);
          verifyNothingWritten();
        });

        testWidgets('asks when only the switch was moved', (tester) async {
          // Arrange
          await pumpForm(tester);
          await openRow(tester, 'Pack x6');
          await tester.tap(activeToggle);
          await tester.pumpAndSettle();

          // Act
          final kept = tester.binding.handleRequestAppExit();
          await tester.pumpAndSettle();

          // Assert
          expect(question, findsOneWidget);
          await tester.tap(find.text(CatalogStrings.leaveProductFormBack));
          await tester.pumpAndSettle();
          expect(await kept, AppExitResponse.cancel);
        });

        testWidgets('does not ask with nothing typed, nor once the dialog was '
            'closed with "Cancelar"', (tester) async {
          // Arrange
          await pumpForm(tester);
          await openRow(tester, 'Pack x6');

          // Act & Assert — open, as it came.
          final untouched = tester.binding.handleRequestAppExit();
          await tester.pumpAndSettle();
          expect(question, findsNothing);
          expect(await untouched, AppExitResponse.exit);

          // Act & Assert — typed, and given up.
          await tester.enterText(price, '31.50');
          await tester.tap(find.text(AppStrings.cancel));
          await tester.pumpAndSettle();
          final cancelled = tester.binding.handleRequestAppExit();
          await tester.pumpAndSettle();
          expect(question, findsNothing);
          expect(await cancelled, AppExitResponse.exit);
        });

        testWidgets('asks about a dialog opened while the one before it was '
            'still closing', (tester) async {
          // Arrange — "Cancelar", and the next row before its animation ends.
          await pumpForm(tester);
          await openRow(tester, 'Pack x6');
          await tester.tap(find.text(AppStrings.cancel));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 20));
          await tester.tap(
            find.descendant(
              of: find.byType(PackagingsTable),
              matching: find.text('Unidad'),
            ),
          );
          await tester.pump();
          expect(title, findsNWidgets(2));
          await tester.pumpAndSettle();
          expect(title, findsOneWidget);
          await tester.enterText(price, '31.50');
          await tester.pumpAndSettle();

          // Act
          final kept = tester.binding.handleRequestAppExit();
          await tester.pumpAndSettle();

          // Assert
          expect(question, findsOneWidget);
          await tester.tap(find.text(CatalogStrings.leaveProductFormBack));
          await tester.pumpAndSettle();
          expect(await kept, AppExitResponse.cancel);
        });
      });

      testWidgets('closing the program with nothing changed does not ask', (
        tester,
      ) async {
        // Arrange
        await pumpForm(tester);

        // Act
        final answer = tester.binding.handleRequestAppExit();
        await tester.pumpAndSettle();

        // Assert
        expect(question, findsNothing);
        expect(await answer, AppExitResponse.exit);
      });
    });
  });

  group('Guardar with mistakes — ADR-0039', () {
    testWidgets('should say under the reorder level what is wrong, and save '
        'nothing', (tester) async {
      // Arrange
      await pumpForm(tester);
      final level = find.widgetWithText(
        TextFormField,
        CatalogStrings.reorderLevelFieldLabel,
      );

      // Act
      await tester.enterText(level, '');
      await tester.tap(find.text(CatalogStrings.saveProduct));
      await tester.pumpAndSettle();

      // Assert
      expect(
        find.descendant(
          of: level,
          matching: find.text(CatalogStrings.validationReorderLevelInvalid),
        ),
        findsOneWidget,
      );
      verifyNever(() => saveProduct(any()));
    });

    testWidgets('should keep the packaging dialog open with each error under '
        'its field', (tester) async {
      // Arrange
      when(() => repository.watchCatalog()).thenAnswer(
        (_) => Stream.value([
          crate.copyWith(
            packagings: [
              ...crate.packagings,
              buildPackaging(
                id: 'p-crate-6',
                productId: 'prod-crate',
                name: 'Pack x6',
                factor: 6,
                isDefault: false,
              ),
            ],
          ),
        ]),
      );
      await pumpForm(tester);
      await tester.tap(
        find.descendant(
          of: find.byType(PackagingsTable),
          matching: find.text('Pack x6'),
        ),
      );
      await tester.pumpAndSettle();
      Finder inDialog(String label) => find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(TextFormField, label),
      );

      // Act
      await tester.enterText(inDialog(CatalogStrings.packagingNameLabel), ' ');
      await tester.enterText(inDialog(CatalogStrings.factorLabel), '0');
      await tester.tap(find.text(CatalogStrings.savePackaging));
      await tester.pumpAndSettle();

      // Assert
      expect(
        find.descendant(
          of: inDialog(CatalogStrings.packagingNameLabel),
          matching: find.text(CatalogStrings.validationNameRequired),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: inDialog(CatalogStrings.factorLabel),
          matching: find.text(CatalogStrings.validationFactorInvalid),
        ),
        findsOneWidget,
      );
      expect(find.text(CatalogStrings.editPackagingTitle), findsOneWidget);
    });
  });
}
