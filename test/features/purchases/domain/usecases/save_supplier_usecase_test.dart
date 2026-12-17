import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/purchases/constants/purchases_strings.dart';
import 'package:licoreria_system/features/purchases/domain/entities/supplier.dart';
import 'package:licoreria_system/features/purchases/domain/usecases/save_supplier_usecase.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/purchases_fixtures.dart';
import '../../../../support/purchases_mocks.dart';
import '../../../../support/user_fixtures.dart';

/// Registering or editing a supplier — BR-127: the administrator only, with
/// the same checks the dialog runs.
void main() {
  late MockSuppliersRepository repository;

  setUp(() => repository = MockSuppliersRepository());

  Future<Result<Supplier, AppError>> save(
    CurrentUser user, {
    String? id,
    String name = '  Distribuidora Demo SAC ',
    String ruc = ' 20000000001 ',
    String phone = ' ',
    String notes = ' Trae los martes ',
  }) => SaveSupplierUseCase(repository, user)(
    SaveSupplierParams(
      id: id,
      name: name,
      ruc: ruc,
      phone: phone,
      notes: notes,
    ),
  );

  test('BR-127: saves it trimmed, the blank ones as nothing, and returns the '
      'supplier the repository saved', () async {
    // Arrange
    final saved = buildSupplier(ruc: '20000000001', notes: 'Trae los martes');
    when(
      () => repository.saveSupplier(
        id: 'supplier-1',
        name: 'Distribuidora Demo SAC',
        ruc: '20000000001',
        phone: null,
        notes: 'Trae los martes',
      ),
    ).thenAnswer((_) async => Success(saved));

    // Act
    final result = await save(signedInAdmin(), id: 'supplier-1');

    // Assert
    expect(result.dataOrNull, saved);
  });

  test('BR-127: an empty RUC is saved as none', () async {
    // Arrange
    when(
      () => repository.saveSupplier(
        id: null,
        name: 'Proveedor Sin RUC',
        ruc: null,
        phone: '900 000 000',
        notes: null,
      ),
    ).thenAnswer((_) async => Success(buildSupplier()));

    // Act
    final result = await save(
      signedInAdmin(),
      name: 'Proveedor Sin RUC',
      ruc: '  ',
      phone: ' 900 000 000 ',
      notes: '',
    );

    // Assert
    expect(result.dataOrNull, buildSupplier());
  });

  test('BR-110, BR-127: the assistant, and nobody signed in, are refused and '
      'nothing is saved', () async {
    for (final user in [signedInAssistant(), CurrentUser()]) {
      final result = await save(user);
      expect(result.errorOrNull?.message, AppStrings.needsAdministrator);
    }
    verifyZeroInteractions(repository);
  });

  test('BR-127, BR-122: checks the name and the RUC as the dialog does, and '
      'saves nothing', () async {
    // Act
    final noName = await save(signedInAdmin(), name: '  ');
    final short = await save(signedInAdmin(), ruc: '2000000000');
    final wrong = await save(signedInAdmin(), ruc: '20000000002');

    // Assert
    expect(noName.errorOrNull?.message, PurchasesStrings.supplierNameRequired);
    expect(short.errorOrNull?.message, AppStrings.rucLength);
    expect(wrong.errorOrNull?.message, AppStrings.rucInvalid);
    verifyZeroInteractions(repository);
  });

  test('a refusal of the repository comes back unchanged', () async {
    // Arrange
    const taken = AppError.business(
      message: 'Ya hay un proveedor llamado Distribuidora Demo SAC.',
      code: 'BR-127',
      context: 'saveSupplier',
    );
    when(
      () => repository.saveSupplier(
        id: any(named: 'id'),
        name: any(named: 'name'),
        ruc: any(named: 'ruc'),
        phone: any(named: 'phone'),
        notes: any(named: 'notes'),
      ),
    ).thenAnswer((_) async => const Error(taken));

    // Act
    final result = await save(signedInAdmin());

    // Assert
    expect(result.errorOrNull, taken);
  });
}
