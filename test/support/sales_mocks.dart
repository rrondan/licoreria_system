import 'package:licoreria_system/features/sales/data/datasources/sales_local_data_source.dart';
import 'package:licoreria_system/features/sales/domain/repositories/sales_repository.dart';
import 'package:licoreria_system/features/sales/domain/usecases/record_sale_usecase.dart';
import 'package:licoreria_system/features/sales/domain/usecases/void_sale_usecase.dart';
import 'package:mocktail/mocktail.dart';

class MockSalesRepository extends Mock implements SalesRepository {}

class MockSalesLocalDataSource extends Mock implements SalesLocalDataSource {}

class MockRecordSaleUseCase extends Mock implements RecordSaleUseCase {}

class MockVoidSaleUseCase extends Mock implements VoidSaleUseCase {}
