import 'package:licoreria_system/core/auth/administrator_pin.dart';
import 'package:licoreria_system/features/purchases/domain/repositories/purchases_repository.dart';
import 'package:licoreria_system/features/purchases/domain/usecases/record_purchase_usecase.dart';
import 'package:mocktail/mocktail.dart';

class MockPurchasesRepository extends Mock implements PurchasesRepository {}

class MockAdministratorPin extends Mock implements AdministratorPin {}

class MockRecordPurchaseUseCase extends Mock implements RecordPurchaseUseCase {}
