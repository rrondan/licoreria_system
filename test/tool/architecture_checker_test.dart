import 'package:flutter_test/flutter_test.dart';

import '../../tool/src/architecture_checker.dart';

const _domain = 'lib/features/sales/domain/entities/sale.dart';
const _useCase = 'lib/features/sales/domain/usecases/record_sale_usecase.dart';
const _datasource =
    'lib/features/sales/data/datasources/sales_local_data_source.dart';
const _page = 'lib/features/sales/presentation/pages/sale_page.dart';
const _atom = 'lib/core/design_system/widgets/key_cap.dart';
const _theme = 'lib/core/design_system/theme/app_spacing.dart';

List<String> _rules(String path, String source) => [
  for (final violation in checkArchitecture(path, source)) violation.rule,
];

/// A widget in a file that also imports a library with the prefix `m`.
String _widget(String expression) =>
    "import 'package:flutter/material.dart' as m; "
    'class W extends StatelessWidget { '
    'Widget build(BuildContext context) => $expression; }';

void main() {
  group('imports (ADR-0001)', () {
    for (final uri in [
      'package:flutter/foundation.dart',
      'package:flutter_bloc/flutter_bloc.dart',
      'dart:ui',
      'package:drift/drift.dart',
      'package:licoreria_system/core/design_system/theme/app_colors.dart',
      'package:licoreria_system/features/sales/data/mappers/sale_mapper.dart',
      'package:licoreria_system/features/sales/presentation/bloc/sale_bloc.dart',
    ]) {
      test('should report when domain imports $uri', () {
        expect(_rules(_domain, "import '$uri';"), ['ADR-0001']);
      });
    }

    for (final uri in [
      'package:injectable/injectable.dart',
      'package:licoreria_system/core/utils/result.dart',
      'package:licoreria_system/features/sales/constants/sales_strings.dart',
      'package:licoreria_system/features/sales/domain/entities/cart.dart',
    ]) {
      test('should accept when domain imports $uri', () {
        expect(_rules(_domain, "import '$uri';"), isEmpty);
      });
    }

    for (final directive in ['import', 'export']) {
      test('should report when a feature ${directive}s another', () {
        const uri =
            'package:licoreria_system/features/catalog/domain/entities/product.dart';
        for (final path in [_domain, _datasource, _page]) {
          expect(_rules(path, "$directive '$uri';"), [
            'ADR-0001',
          ], reason: path);
        }
      });
    }

    test('should accept when core/ imports a feature', () {
      const uri =
          'package:licoreria_system/features/sales/presentation/pages/sale_page.dart';
      expect(
        _rules('lib/core/navigation/app_router.dart', "import '$uri';"),
        isEmpty,
      );
    });
  });

  group('datasources (ADR-0009)', () {
    const source = 'void f() { try { g(); } on Exception catch (e) { h(e); } }';

    test('should report when a datasource catches Exception', () {
      expect(_rules(_datasource, source), ['ADR-0009']);
    });

    test('should accept a concrete type, and Exception elsewhere', () {
      expect(
        _rules(
          _datasource,
          source.replaceFirst('Exception', 'SqliteException'),
        ),
        isEmpty,
      );
      expect(_rules(_page, source), isEmpty);
    });
  });

  group('use cases (ADR-0007)', () {
    test('should report when a use case implements nothing', () {
      expect(_rules(_useCase, 'class RecordSaleUseCase {}'), ['ADR-0007']);
    });

    test('should accept when it implements UseCase', () {
      expect(
        _rules(
          _useCase,
          'class RecordSaleUseCase implements UseCase<Sale, Params> {}',
        ),
        isEmpty,
      );
    });

    test('should accept the rules and the services next to the use cases', () {
      expect(_rules(_useCase, 'abstract final class SaleRules {}'), isEmpty);
    });
  });

  group('design values (ADR-0010)', () {
    for (final expression in [
      'const Icon(icon, color: Color(0xFFB23A5E))',
      'Icon(icon, color: Colors.red)',
      'Icon(icon, color: m.Colors.red)',
      'const Text(label, style: TextStyle(height: 2))',
      'Text(label, style: base.copyWith(fontSize: 14))',
      'const SizedBox(height: 12.5)',
      'SizedBox(width: 8)',
      'm.SizedBox(width: 8)',
      'Padding(padding: EdgeInsets.all(8))',
      'const Padding(padding: EdgeInsets.only(left: -8))',
      'const Padding(padding: m.EdgeInsets.all(8))',
    ]) {
      test('should report $expression', () {
        expect(_rules(_page, _widget(expression)), ['ADR-0010']);
        expect(_rules(_atom, _widget(expression)), ['ADR-0010']);
      });

      test('should accept $expression in the theme', () {
        expect(_rules(_theme, _widget(expression)), isEmpty);
      });
    }

    for (final expression in [
      'const SizedBox(height: AppSpacing.md)',
      'const SizedBox(height: 0)',
      'const SizedBox.shrink()',
      'Icon(icon, color: Colors.transparent)',
      'Text(label, style: AppTextStyles.body)',
    ]) {
      test('should accept $expression', () {
        expect(_rules(_page, _widget(expression)), isEmpty);
      });
    }
  });

  test('should name the place and the rule when it reports', () {
    expect(
      checkArchitecture(
        _page,
        '\n\n${_widget('SizedBox(width: 8)')}',
      ).single.toString(),
      '$_page:3: size literal in SizedBox; use AppSpacing (ADR-0010)',
    );
  });
}
