import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/navigation/leave_questions.dart';

/// Who is asked before the dark bar drops a half-done screen — D47. The pages
/// themselves are asked in `app_router_test.dart`, in the whole app.
void main() {
  late LeaveQuestions questions;
  late List<String> asked;

  setUp(() {
    questions = LeaveQuestions();
    asked = [];
  });

  Future<bool> Function() page(String name, {bool answer = true}) => () async {
    asked.add(name);
    return answer;
  };

  test('should let both go with nobody to ask', () async {
    expect(await questions.maySignOut(), isTrue);
    expect(await questions.mayReplace(1), isTrue);
  });

  test('signing out should ask every page, and stop at the first no', () async {
    // Arrange
    questions
      ..add(page('purchase'))
      ..add(page('form', answer: false), tab: 1)
      ..add(page('sale'));

    // Act
    final may = await questions.maySignOut();

    // Assert
    expect(may, isFalse);
    expect(asked, ['purchase', 'form']);
  });

  test(
    'replacing the screen of a tab should ask only the page there',
    () async {
      // Arrange
      questions
        ..add(page('purchase', answer: false))
        ..add(page('form'), tab: 1);

      // Act
      final may = await questions.mayReplace(1);

      // Assert
      expect(may, isTrue);
      expect(asked, ['form']);
      expect(await questions.mayReplace(0), isTrue);
      expect(asked, ['form']);
    },
  );

  test('a page that goes while another one asks should not be asked', () async {
    // Arrange — the product form closes, its save done, under the purchase's
    // question.
    late VoidCallback withdrawForm;
    questions.add(() async {
      asked.add('purchase');
      withdrawForm();
      return true;
    });
    withdrawForm = questions.add(page('form', answer: false), tab: 1);

    // Act
    final may = await questions.maySignOut();

    // Assert
    expect(may, isTrue);
    expect(asked, ['purchase']);
  });

  testWidgets('a page should be asked while it is built, and not after', (
    tester,
  ) async {
    // Arrange
    await tester.pumpWidget(
      LeaveQuestionsScope(questions: questions, child: const _Page()),
    );
    expect(await questions.maySignOut(), isFalse);

    // Act
    await tester.pumpWidget(
      LeaveQuestionsScope(questions: questions, child: const SizedBox()),
    );

    // Assert
    expect(await questions.maySignOut(), isTrue);
  });
}

class _Page extends StatefulWidget {
  const _Page();

  @override
  State<_Page> createState() => _PageState();
}

class _PageState extends State<_Page> with AsksBeforeLeaving {
  @override
  Future<bool> mayLeave() async => false;

  @override
  Widget build(BuildContext context) => const SizedBox();
}
