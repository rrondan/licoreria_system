import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/utils/submission.dart';

void main() {
  bool isBusy(String state) => state.startsWith('busy');

  test('should answer with the state after the busy stretch, not one that '
      'came before it', () async {
    // Arrange
    final states = StreamController<String>.broadcast();
    addTearDown(states.close);
    final settled = states.stream.settled(isBusy, orElse: () => 'closed');

    // Act
    [
      'catalog',
      'busy',
      'busy, catalog',
      'refused',
      'later',
    ].forEach(states.add);

    // Assert
    expect(await settled, 'refused');
  });

  test('should not leave the dialog waiting on a bloc that closed', () async {
    // Arrange
    final states = StreamController<String>.broadcast();
    final settled = states.stream.settled(isBusy, orElse: () => 'closed');

    // Act
    states.add('busy');
    await states.close();

    // Assert
    expect(await settled, 'closed');
  });
}
