import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/purchases/constants/purchases_strings.dart';
import 'package:licoreria_system/features/purchases/domain/entities/supplier.dart';
import 'package:licoreria_system/features/purchases/domain/usecases/save_supplier_usecase.dart';
import 'package:licoreria_system/features/purchases/presentation/bloc/suppliers_bloc.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/purchases_fixtures.dart';
import '../../../../support/purchases_mocks.dart';

/// The "Proveedores" sub-screen of Compras — BR-127: every supplier, a search
/// over the name, and registering or editing one.
void main() {
  late MockSuppliersRepository repository;
  late MockSaveSupplierUseCase saveSupplier;
  late StreamController<List<Supplier>> listed;

  final andinas = buildSupplier(id: 'supplier-3', name: 'Bebidas Ándinas');
  final demo = buildSupplier(ruc: '20000000001');
  final noRuc = buildSupplier(id: 'supplier-2', name: 'Proveedor Sin RUC');
  final suppliers = [andinas, demo, noRuc];

  setUpAll(() {
    registerFallbackValue(
      const SaveSupplierParams(
        id: null,
        name: '',
        ruc: '',
        phone: '',
        notes: '',
      ),
    );
  });

  setUp(() {
    repository = MockSuppliersRepository();
    saveSupplier = MockSaveSupplierUseCase();
    listed = StreamController<List<Supplier>>();
    when(repository.watchSuppliers).thenAnswer((_) => listed.stream);
    when(() => saveSupplier(any())).thenAnswer((_) async => Success(andinas));
  });

  // Not awaited: a stream nobody listened to never says it is done.
  tearDown(() => unawaited(listed.close()));

  SuppliersBloc build() => SuppliersBloc(repository, saveSupplier);

  SuppliersReady ready(SuppliersBloc bloc) => bloc.state as SuppliersReady;

  /// Lets the stream and the use case answer.
  Future<void> settle() => Future<void>.delayed(Duration.zero);

  Future<void> open(SuppliersBloc bloc) async {
    bloc.add(const SuppliersEvent.started());
    await settle();
    listed.add(suppliers);
    await settle();
  }

  void submit(SuppliersBloc bloc, {String? id}) => bloc.add(
    SuppliersEvent.supplierSubmitted(
      id: id,
      name: 'Bebidas Ándinas',
      ruc: '20000000001',
      phone: '987654321',
      notes: 'Trae los martes',
    ),
  );

  test('should start loading', () {
    // Act
    final bloc = build();
    addTearDown(bloc.close);

    // Assert
    expect(bloc.state, const SuppliersState.loading());
  });

  blocTest<SuppliersBloc, SuppliersState>(
    'should list every supplier as the repository gives them',
    build: build,
    act: open,
    expect: () => [SuppliersState.ready(suppliers: suppliers)],
  );

  blocTest<SuppliersBloc, SuppliersState>(
    'should follow the suppliers when they change, keeping the search',
    build: build,
    act: (bloc) async {
      await open(bloc);
      bloc.add(const SuppliersEvent.queryChanged('demo'));
      listed.add([demo, noRuc]);
      await settle();
    },
    verify: (bloc) {
      expect(ready(bloc).suppliers, [demo, noRuc]);
      expect(ready(bloc).query, 'demo');
    },
  );

  blocTest<SuppliersBloc, SuppliersState>(
    'should say the suppliers could not be read, rather than show none',
    build: build,
    act: (bloc) async {
      bloc.add(const SuppliersEvent.started());
      await settle();
      listed.addError(Exception('disk'));
      await settle();
    },
    expect: () => [
      const SuppliersState.failed(PurchasesStrings.suppliersLoadFailed),
    ],
  );

  group('the search', () {
    blocTest<SuppliersBloc, SuppliersState>(
      'should filter by name ignoring case and accents',
      build: build,
      act: (bloc) async {
        await open(bloc);
        bloc.add(const SuppliersEvent.queryChanged('ANDINAS'));
      },
      verify: (bloc) => expect(ready(bloc).visible, [andinas]),
    );

    blocTest<SuppliersBloc, SuppliersState>(
      'should look at the name only, not at the RUC',
      build: build,
      act: (bloc) async {
        await open(bloc);
        bloc.add(const SuppliersEvent.queryChanged('20000000001'));
      },
      verify: (bloc) => expect(ready(bloc).visible, isEmpty),
    );

    blocTest<SuppliersBloc, SuppliersState>(
      'should list them all with nothing typed',
      build: build,
      act: (bloc) async {
        await open(bloc);
        bloc
          ..add(const SuppliersEvent.queryChanged('demo'))
          ..add(const SuppliersEvent.queryChanged(''));
      },
      verify: (bloc) => expect(ready(bloc).visible, suppliers),
    );
  });

  group('saving a supplier', () {
    blocTest<SuppliersBloc, SuppliersState>(
      'should send what she typed, with the id of the one edited',
      build: build,
      act: (bloc) async {
        await open(bloc);
        submit(bloc, id: 'supplier-3');
        await settle();
      },
      verify: (_) => verify(
        () => saveSupplier(
          const SaveSupplierParams(
            id: 'supplier-3',
            name: 'Bebidas Ándinas',
            ruc: '20000000001',
            phone: '987654321',
            notes: 'Trae los martes',
          ),
        ),
      ).called(1),
    );

    blocTest<SuppliersBloc, SuppliersState>(
      'should say it is saving, and clear the search once saved so the one '
      'saved is listed',
      build: build,
      act: (bloc) async {
        await open(bloc);
        bloc.add(const SuppliersEvent.queryChanged('xyz'));
        await settle();
        submit(bloc);
        await settle();
      },
      skip: 2,
      expect: () => [
        SuppliersState.ready(
          suppliers: suppliers,
          query: 'xyz',
          isSaving: true,
        ),
        SuppliersState.ready(suppliers: suppliers),
      ],
    );

    blocTest<SuppliersBloc, SuppliersState>(
      'a refusal should be kept for the dialog to show, with the search',
      build: build,
      setUp: () => when(() => saveSupplier(any())).thenAnswer(
        (_) async => const Error(
          AppError.business(
            message: 'Ya hay un proveedor llamado Bebidas Ándinas.',
            code: 'BR-127',
            context: 'saveSupplier',
          ),
        ),
      ),
      act: (bloc) async {
        await open(bloc);
        bloc.add(const SuppliersEvent.queryChanged('xyz'));
        await settle();
        submit(bloc);
        await settle();
      },
      verify: (bloc) {
        final state = ready(bloc);
        expect(state.isSaving, isFalse);
        expect(
          state.errorMessage,
          'Ya hay un proveedor llamado Bebidas Ándinas.',
        );
        expect(state.query, 'xyz');
      },
    );

    blocTest<SuppliersBloc, SuppliersState>(
      'the next save should start without the last refusal',
      build: build,
      setUp: () => when(() => saveSupplier(any())).thenAnswer(
        (_) async => const Error(
          AppError.business(
            message: 'Refused.',
            code: 'BR-127',
            context: 'saveSupplier',
          ),
        ),
      ),
      act: (bloc) async {
        await open(bloc);
        submit(bloc);
        await settle();
        when(() => saveSupplier(any()))
            .thenAnswer((_) async => Success(andinas));
        submit(bloc);
        await settle();
      },
      verify: (bloc) => expect(ready(bloc).errorMessage, isNull),
    );

    blocTest<SuppliersBloc, SuppliersState>(
      'should save one at a time: a second save while the first runs is '
      'ignored',
      build: build,
      setUp: () {
        final answer = Completer<Result<Supplier, AppError>>();
        when(() => saveSupplier(any())).thenAnswer((_) => answer.future);
        addTearDown(() => answer.complete(Success(andinas)));
      },
      act: (bloc) async {
        await open(bloc);
        submit(bloc);
        await settle();
        submit(bloc);
        await settle();
      },
      verify: (_) => verify(() => saveSupplier(any())).called(1),
    );

    blocTest<SuppliersBloc, SuppliersState>(
      'should not save before the suppliers are read',
      build: build,
      act: (bloc) async {
        bloc.add(const SuppliersEvent.started());
        await settle();
        submit(bloc);
        await settle();
      },
      verify: (_) => verifyNever(() => saveSupplier(any())),
    );
  });
}
