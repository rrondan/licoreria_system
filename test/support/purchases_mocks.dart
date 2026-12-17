import 'package:licoreria_system/core/auth/administrator_pin.dart';
import 'package:licoreria_system/features/purchases/domain/repositories/purchases_repository.dart';
import 'package:licoreria_system/features/purchases/domain/repositories/suppliers_repository.dart';
import 'package:licoreria_system/features/purchases/domain/usecases/record_purchase_usecase.dart';
import 'package:licoreria_system/features/purchases/domain/usecases/save_supplier_usecase.dart';
import 'package:mocktail/mocktail.dart';

class MockPurchasesRepository extends Mock implements PurchasesRepository {}

class MockSuppliersRepository extends Mock implements SuppliersRepository {}

class MockAdministratorPin extends Mock implements AdministratorPin {}

class MockRecordPurchaseUseCase extends Mock implements RecordPurchaseUseCase {}

class MockSaveSupplierUseCase extends Mock implements SaveSupplierUseCase {}
