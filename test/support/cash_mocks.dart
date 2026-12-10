import 'package:bloc_test/bloc_test.dart';
import 'package:licoreria_system/features/cash/data/datasources/cash_local_data_source.dart';
import 'package:licoreria_system/features/cash/domain/repositories/cash_repository.dart';
import 'package:licoreria_system/features/cash/domain/usecases/close_cash_session_usecase.dart';
import 'package:licoreria_system/features/cash/domain/usecases/open_cash_session_usecase.dart';
import 'package:licoreria_system/features/cash/domain/usecases/record_cash_movement_usecase.dart';
import 'package:licoreria_system/features/cash/presentation/bloc/cash_session_bloc.dart';
import 'package:mocktail/mocktail.dart';

class MockCashRepository extends Mock implements CashRepository {}

class MockCashLocalDataSource extends Mock implements CashLocalDataSource {}

class MockOpenCashSessionUseCase extends Mock
    implements OpenCashSessionUseCase {}

class MockRecordCashMovementUseCase extends Mock
    implements RecordCashMovementUseCase {}

class MockCloseCashSessionUseCase extends Mock
    implements CloseCashSessionUseCase {}

class MockCashSessionBloc extends MockBloc<CashSessionEvent, CashSessionState>
    implements CashSessionBloc {}
