import 'package:bloc_test/bloc_test.dart';
import 'package:licoreria_system/features/customers/data/datasources/customers_local_data_source.dart';
import 'package:licoreria_system/features/customers/domain/repositories/customers_repository.dart';
import 'package:licoreria_system/features/customers/presentation/bloc/customers_bloc.dart';
import 'package:mocktail/mocktail.dart';

class MockCustomersRepository extends Mock implements CustomersRepository {}

class MockCustomersLocalDataSource extends Mock
    implements CustomersLocalDataSource {}

class MockCustomersBloc extends MockBloc<CustomersEvent, CustomersState>
    implements CustomersBloc {}
