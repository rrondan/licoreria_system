import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/store/store_presence.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/store/constants/store_strings.dart';
import 'package:licoreria_system/features/store/domain/entities/store_settings.dart';
import 'package:licoreria_system/features/store/domain/usecases/save_store_usecase.dart';
import 'package:licoreria_system/features/store/presentation/bloc/store_bloc.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/store_fixtures.dart';
import '../../../../support/store_mocks.dart';
import '../../../../support/user_fixtures.dart';

void main() {
  late MockStoreRepository repository;
  late StreamController<StoreSettings> settings;

  setUp(() {
    repository = MockStoreRepository();
    settings = StreamController();
    when(repository.watchSettings).thenAnswer((_) => settings.stream);
  });

  Future<StoreBloc> start() async {
    final bloc = StoreBloc(
      repository,
      SaveStoreUseCase(
        repository,
        signedInAdmin(),
        StorePresence(isSetUp: true),
      ),
    )..add(const StoreEvent.started());
    addTearDown(bloc.close);
    await pumpEventQueue();
    return bloc;
  }

  void answerSave(Future<Result<void, AppError>> Function() answer) =>
      when(() => repository.saveStore(buildStore(), isFirstRun: false))
          .thenAnswer((_) => answer());

  test('should show the store, and follow it', () async {
    // Act
    final bloc = await start();
    expect(bloc.state, const StoreState.loading());
    settings.add(buildStoreSettings());
    await pumpEventQueue();
    settings.add(buildStoreSettings(canChangeCutoff: false));
    await pumpEventQueue();

    // Assert
    expect(
      bloc.state,
      StoreState.ready(settings: buildStoreSettings(canChangeCutoff: false)),
    );
  });

  test('should say it saved, and drop a second press meanwhile', () async {
    // Arrange
    final answer = Completer<Result<void, AppError>>();
    answerSave(() => answer.future);
    final bloc = await start();
    settings.add(buildStoreSettings());
    await pumpEventQueue();

    // Act
    bloc
      ..add(StoreEvent.submitted(buildStore()))
      ..add(StoreEvent.submitted(buildStore()));
    await pumpEventQueue();
    expect((bloc.state as StoreReady).isSaving, isTrue);
    answer.complete(const Success(null));
    await pumpEventQueue();

    // Assert
    expect(
      bloc.state,
      StoreState.ready(settings: buildStoreSettings(), isSaved: true),
    );
    verify(() => repository.saveStore(buildStore(), isFirstRun: false))
        .called(1);
  });

  test('should say why it was refused, and not that it saved', () async {
    // Arrange
    answerSave(
      () async => const Error(
        AppError.business(
          message: StoreStrings.cutoffLocked,
          code: 'BR-11',
          context: 'saveStore',
        ),
      ),
    );
    final bloc = await start();
    settings.add(buildStoreSettings());
    await pumpEventQueue();

    // Act
    bloc.add(StoreEvent.submitted(buildStore()));
    await pumpEventQueue();

    // Assert
    expect(
      bloc.state,
      StoreState.ready(
        settings: buildStoreSettings(),
        errorMessage: StoreStrings.cutoffLocked,
      ),
    );
  });

  test('a read that fails says so, before and after there is '
      'something', () async {
    // Arrange
    final bloc = await start();

    // Act / Assert
    settings.addError(Exception('disk'));
    await pumpEventQueue();
    expect(bloc.state, const StoreState.failed(StoreStrings.loadFailed));
    settings.add(buildStoreSettings());
    await pumpEventQueue();
    settings.addError(Exception('disk'));
    await pumpEventQueue();
    expect((bloc.state as StoreReady).errorMessage, StoreStrings.loadFailed);
  });
}
