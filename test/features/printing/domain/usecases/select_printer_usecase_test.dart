import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/printing/domain/usecases/select_printer_usecase.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/printing_mocks.dart';
import '../../../../support/user_fixtures.dart';

/// F10 step 2, for the administrator only.
void main() {
  late MockPrinterRepository printer;

  setUp(() => printer = MockPrinterRepository());

  test('should keep the printer the administrator picked', () async {
    // Arrange
    when(() => printer.selectPrinter('EPSON'))
        .thenAnswer((_) async => const Success(null));

    // Act
    final result = await SelectPrinterUseCase(printer, signedInAdmin())(
      'EPSON',
    );

    // Assert
    expect(result, isA<Success<void, AppError>>());
    verify(() => printer.selectPrinter('EPSON')).called(1);
  });

  test('BR-110: should refuse the assistant before reaching the '
      'repository', () async {
    // Act
    final result = await SelectPrinterUseCase(printer, signedInAssistant())(
      'EPSON',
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
    verifyNever(() => printer.selectPrinter(any()));
  });
}
