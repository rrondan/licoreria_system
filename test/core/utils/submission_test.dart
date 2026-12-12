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

  test('S1 of the PR #16 audit: should answer null when the bloc never went '
      'busy, instead of leaving the dialog waiting', () async {
    // Arrange — the bloc refused the event without emitting anything busy.
    final states = StreamController<String>.broadcast();
    addTearDown(states.close);

    // Act
    final settled = states.stream.settled(
      isBusy,
      orElse: () => 'closed',
      startWithin: const Duration(milliseconds: 50),
    );
    states.add('catalog');

    // Assert
    expect(await settled, isNull);
  });

  test('should keep waiting for the end of a busy stretch that began in '
      'time', () async {
    // Arrange
    final states = StreamController<String>.broadcast();
    addTearDown(states.close);
    final settled = states.stream.settled(
      isBusy,
      orElse: () => 'closed',
      startWithin: const Duration(milliseconds: 50),
    );

    // Act
    states.add('busy');
    await Future<void>.delayed(const Duration(milliseconds: 150));
    states.add('refused');

    // Assert
    expect(await settled, 'refused');
  });
}
