import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:licoreria_system/core/navigation/app_router.dart';

/// `appRouter` — ADR-0013.
///
/// Asserts the route *tree*, not the pages: with `context.go`, the page stack
/// is built from the matched routes, so a sub-screen declared as a sibling of
/// `/` ends up alone on the stack with no back button. That shipped once and
/// stranded the shopkeeper in quick add and category management (first Windows
/// walkthrough, 2026-12-08). Matching against the real configuration catches it
/// without mounting pages that resolve their BLoCs from the DI container.
void main() {
  List<String> matchedPaths(String location) => appRouter.configuration
      .findMatch(Uri.parse(location))
      .matches
      .map((match) => (match.route as GoRoute).path)
      .toList();

  group('catalog sub-screens stack on top of the catalog', () {
    const subScreens = {
      '/products/new': 'products/new',
      '/products/new?barcode=7750000000001': 'products/new',
      '/products/0190a1b2-0000-7000-8000-000000000001/edit':
          'products/:id/edit',
      '/categories': 'categories',
      '/bulk-load': 'bulk-load',
    };

    for (final MapEntry(key: location, value: routePath)
        in subScreens.entries) {
      test('should put the catalog under $location so it can pop back', () {
        // Act
        final paths = matchedPaths(location);

        // Assert
        expect(paths, ['/', routePath]);
      });
    }
  });

  test('should match the catalog alone at the root', () {
    // Act
    final paths = matchedPaths('/');

    // Assert
    expect(paths, ['/']);
  });
}
