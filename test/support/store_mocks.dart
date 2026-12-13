import 'package:licoreria_system/features/store/data/datasources/store_local_data_source.dart';
import 'package:licoreria_system/features/store/domain/repositories/store_repository.dart';
import 'package:mocktail/mocktail.dart';

class MockStoreRepository extends Mock implements StoreRepository {}

class MockStoreLocalDataSource extends Mock implements StoreLocalDataSource {}
