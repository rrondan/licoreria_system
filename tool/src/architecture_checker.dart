import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/source/line_info.dart';

/// A broken architecture rule, at a place in the code.
class Violation {
  const Violation(this.path, this.line, this.rule, this.message);

  final String path;
  final int line;

  /// The ADR the rule comes from.
  final String rule;
  final String message;

  @override
  String toString() => '$path:$line: $message ($rule)';
}

/// Checks one Dart file under `lib/` against the rules of ADR-0019, point 2.
///
/// It reads the syntax tree, not the text, so a comment or a string never
/// raises a false alarm. It resolves no types, so it is fast.
///
/// [path] is relative to the repository, with forward slashes.
List<Violation> checkArchitecture(String path, String source) {
  final result = parseString(content: source, path: path);
  final visitor = _ArchitectureVisitor(path, result.lineInfo);
  result.unit.accept(visitor);
  return visitor.violations;
}

/// What `domain/` may never import: Flutter and its packages, drift, and the
/// design system. Its own `data/` and `presentation/` are checked apart.
final _notForDomain = RegExp(
  '^(dart:ui|package:flutter|package:drift|'
  'package:licoreria_system/core/design_system/)',
);

final _featureUri = RegExp(
  '^package:licoreria_system/features/([^/]+)/(?:([^/]+)/)?',
);

const _sizedConstructors = {'EdgeInsets', 'EdgeInsetsDirectional', 'SizedBox'};

class _ArchitectureVisitor extends RecursiveAstVisitor<void> {
  _ArchitectureVisitor(this.path, this.lineInfo) : _segments = path.split('/');

  final String path;
  final LineInfo lineInfo;
  final List<String> _segments;
  final violations = <Violation>[];

  /// The `m` of every `import '...' as m`. Imports come before any code.
  final _importPrefixes = <String>{};

  String? get _feature =>
      _segments.length > 3 && _segments[1] == 'features' ? _segments[2] : null;

  bool get _isDomain => _feature != null && _segments[3] == 'domain';

  bool get _isTheme => path.startsWith('lib/core/design_system/theme/');

  void _report(AstNode node, String rule, String message) => violations.add(
    Violation(
      path,
      lineInfo.getLocation(node.offset).lineNumber,
      rule,
      message,
    ),
  );

  @override
  void visitImportDirective(ImportDirective node) {
    if (node.prefix case final prefix?) _importPrefixes.add(prefix.name);
    _checkDependency(node);
    super.visitImportDirective(node);
  }

  @override
  void visitExportDirective(ExportDirective node) {
    _checkDependency(node);
    super.visitExportDirective(node);
  }

  void _checkDependency(NamespaceDirective node) {
    final uri = node.uri.stringValue;
    final feature = _feature;
    if (uri == null || feature == null) return;

    final target = _featureUri.firstMatch(uri);
    final targetFeature = target?.group(1);
    if (targetFeature != null && targetFeature != feature) {
      _report(
        node,
        'ADR-0001',
        'feature "$feature" imports feature "$targetFeature"; '
            'move what both need to core/',
      );
      return;
    }

    final targetLayer = target?.group(2);
    if (_isDomain &&
        (_notForDomain.hasMatch(uri) ||
            targetLayer == 'data' ||
            targetLayer == 'presentation')) {
      _report(node, 'ADR-0001', 'domain/ imports $uri');
    }
  }

  @override
  void visitCatchClause(CatchClause node) {
    if (_segments.contains('datasources') &&
        node.exceptionType?.toSource() == 'Exception') {
      _report(
        node,
        'ADR-0009',
        '"on Exception catch" in a datasource; catch the concrete type',
      );
    }
    super.visitCatchClause(node);
  }

  @override
  void visitClassDeclaration(ClassDeclaration node) {
    final name = node.namePart.typeName.lexeme;
    if (_isDomain && name.endsWith('UseCase')) {
      final contracts =
          node.implementsClause?.interfaces ?? const <NamedType>[];
      if (!contracts.any((type) => type.name.lexeme == 'UseCase')) {
        _report(node, 'ADR-0007', '$name must implement UseCase');
      }
    }
    super.visitClassDeclaration(node);
  }

  // Without resolution, `const SizedBox()` is an InstanceCreationExpression and
  // `SizedBox()` a MethodInvocation. Both are constructor calls here. For the
  // same reason the parser cannot tell the `m` of `m.SizedBox` from the class of
  // `EdgeInsets.all`; only the imports can.

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    final type = node.constructorName.type;
    final qualifier = type.importPrefix?.name.lexeme;
    _checkCall(
      node,
      qualifier == null || _importPrefixes.contains(qualifier)
          ? type.name.lexeme
          : qualifier,
      node.argumentList,
    );
    super.visitInstanceCreationExpression(node);
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final name = switch (node.target) {
      SimpleIdentifier(:final name) when !_importPrefixes.contains(name) =>
        name,
      PrefixedIdentifier(:final prefix, :final identifier)
          when _importPrefixes.contains(prefix.name) =>
        identifier.name,
      _ => node.methodName.name,
    };
    _checkCall(node, name, node.argumentList);
    super.visitMethodInvocation(node);
  }

  void _checkCall(AstNode node, String name, ArgumentList arguments) {
    if (_isTheme) return;
    if (name == 'Color') {
      _report(node, 'ADR-0010', 'colour literal; use AppColors');
    }
    if (name == 'TextStyle') {
      _report(node, 'ADR-0010', 'TextStyle; use AppTextStyles');
    }
    if (_sizedConstructors.contains(name) &&
        arguments.arguments.any(
          (a) => _isSize(a is NamedExpression ? a.expression : a),
        )) {
      _report(node, 'ADR-0010', 'size literal in $name; use AppSpacing');
    }
  }

  /// `Colors.transparent` is the absence of a colour, so it has no token.
  @override
  void visitPrefixedIdentifier(PrefixedIdentifier node) {
    if (!_isTheme &&
        node.prefix.name == 'Colors' &&
        node.identifier.name != 'transparent') {
      _reportColors(node);
    }
    super.visitPrefixedIdentifier(node);
  }

  /// `m.Colors.red`, where `m` is an import prefix.
  @override
  void visitPropertyAccess(PropertyAccess node) {
    if (node.target case PrefixedIdentifier(:final prefix, :final identifier)
        when !_isTheme && _importPrefixes.contains(prefix.name)) {
      if (identifier.name == 'Colors' &&
          node.propertyName.name != 'transparent') {
        _reportColors(node);
      }
    }
    super.visitPropertyAccess(node);
  }

  void _reportColors(AstNode node) =>
      _report(node, 'ADR-0010', 'colour literal; use AppColors');

  @override
  void visitNamedExpression(NamedExpression node) {
    if (!_isTheme &&
        node.name.label.name == 'fontSize' &&
        _isSize(node.expression)) {
      _report(node, 'ADR-0010', 'fontSize literal; use AppTextStyles');
    }
    super.visitNamedExpression(node);
  }

  /// Zero is no design decision.
  bool _isSize(Expression value) => switch (value) {
    IntegerLiteral(:final value) => value != 0,
    DoubleLiteral(:final value) => value != 0,
    PrefixExpression(:final operator, :final operand)
        when operator.lexeme == '-' =>
      _isSize(operand),
    _ => false,
  };
}
