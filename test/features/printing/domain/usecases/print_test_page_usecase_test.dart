import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/usecase/usecase.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/printing/domain/usecases/print_test_page_usecase.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/printing_mocks.dart';
import '../../../../support/user_fixtures.dart';

/// F10 step 3, for the administrator only.
void main() {
  late MockPrinterRepository printer;

  setUp(() => printer = MockPrinterRepository());

  test('should print the test page for the administrator', () async {
    // Arrange
    when(printer.printTestPage).thenAnswer((_) async => const Success(null));

    // Act
    final result = await PrintTestPageUseCase(printer, signedInAdmin())(
      const NoParams(),
    );

    // Assert
    expect(result, isA<Success<void, AppError>>());
    verify(printer.printTestPage).called(1);
  });

  test('BR-110: should refuse the assistant before reaching the '
      'printer', () async {
    // Act
    final result = await PrintTestPageUseCase(printer, signedInAssistant())(
      const NoParams(),
    );

    // Assert
    expect(
      result,
      isA<Error<void, AppError>>().having(
        (e) => e.error.code,
        'code',
        'BR-113',
      ),
    );
    verifyNever(printer.printTestPage);
  });
}
