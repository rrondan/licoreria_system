import 'package:licoreria_system/features/sales/data/datasources/sales_local_data_source.dart';
import 'package:licoreria_system/features/sales/domain/repositories/sales_repository.dart';
import 'package:licoreria_system/features/sales/domain/usecases/record_sale_usecase.dart';
import 'package:licoreria_system/features/sales/domain/usecases/save_boleta_usecase.dart';
import 'package:licoreria_system/features/sales/domain/usecases/void_sale_usecase.dart';
import 'package:mocktail/mocktail.dart';

class MockSalesRepository extends Mock implements SalesRepository {
  /// A book that never arrives, unless a test is about it (BR-41).
  MockSalesRepository() {
    when(watchBoletaBook).thenAnswer((_) => const Stream.empty());
  }
}

class MockSalesLocalDataSource extends Mock implements SalesLocalDataSource {}

class MockRecordSaleUseCase extends Mock implements RecordSaleUseCase {}

class MockVoidSaleUseCase extends Mock implements VoidSaleUseCase {}

class MockSaveBoletaUseCase extends Mock implements SaveBoletaUseCase {}
