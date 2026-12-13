import 'package:licoreria_system/features/users/domain/repositories/users_repository.dart';
import 'package:licoreria_system/features/users/domain/usecases/change_pin_usecase.dart';
import 'package:licoreria_system/features/users/domain/usecases/create_assistant_usecase.dart';
import 'package:licoreria_system/features/users/domain/usecases/create_first_admin_usecase.dart';
import 'package:licoreria_system/features/users/domain/usecases/prepare_first_admin_usecase.dart';
import 'package:licoreria_system/features/users/domain/usecases/recover_admin_pin_usecase.dart';
import 'package:licoreria_system/features/users/domain/usecases/set_user_active_usecase.dart';
import 'package:licoreria_system/features/users/domain/usecases/sign_in_usecase.dart';
import 'package:mocktail/mocktail.dart';

class MockUsersRepository extends Mock implements UsersRepository {}

class MockSignInUseCase extends Mock implements SignInUseCase {}

class MockCreateFirstAdminUseCase extends Mock
    implements CreateFirstAdminUseCase {}

class MockPrepareFirstAdminUseCase extends Mock
    implements PrepareFirstAdminUseCase {}

class MockRecoverAdminPinUseCase extends Mock
    implements RecoverAdminPinUseCase {}

class MockCreateAssistantUseCase extends Mock
    implements CreateAssistantUseCase {}

class MockChangePinUseCase extends Mock implements ChangePinUseCase {}

class MockSetUserActiveUseCase extends Mock implements SetUserActiveUseCase {}
