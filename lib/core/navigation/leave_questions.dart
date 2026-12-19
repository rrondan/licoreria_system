import 'package:flutter/widgets.dart';

/// What the pages of the shell ask before the dark bar drops what they have
/// half done: "Cambiar usuario", and the ways to open another screen over
/// theirs (BR-111, BR-115; ADR-0013, 2026-12-19).
///
/// A page's own back arrow and closing the program reach the page by
/// themselves. The bar does not: signing out takes the whole shell away, and
/// `go` replaces a tab's screen without a pop, so no `PopScope` gets to ask.
/// go_router's `onExit` is not the place either: it also runs when another tab
/// opens, which keeps the page, and after the user has already signed out.
class LeaveQuestions {
  final List<_Question> _questions = [];

  /// Asks [mayLeave] before signing out, and before the screen of [tab] is
  /// replaced when the page is one that goes with it. Returns the way to
  /// withdraw it.
  VoidCallback add(Future<bool> Function() mayLeave, {int? tab}) {
    final question = _Question(mayLeave, tab);
    _questions.add(question);
    return () => _questions.remove(question);
  }

  /// Whether the user at the counter may change. Every page answers, and the
  /// first "no" ends it: nothing is dropped until all of them said yes.
  Future<bool> maySignOut() => _ask((_) => true);

  /// Whether the screen open in [tab] may be replaced by another.
  Future<bool> mayReplace(int tab) => _ask((question) => question.tab == tab);

  /// A page can go while another one asks, as the product form does once it is
  /// saved: it has nothing left to lose, and is not asked.
  Future<bool> _ask(bool Function(_Question) concerns) async {
    for (final question in _questions.where(concerns).toList()) {
      if (!_questions.contains(question)) continue;
      if (!await question.mayLeave()) return false;
    }
    return true;
  }
}

class _Question {
  _Question(this.mayLeave, this.tab);

  final Future<bool> Function() mayLeave;
  final int? tab;
}

/// Hands the shell's [LeaveQuestions] to the pages inside it.
class LeaveQuestionsScope extends InheritedWidget {
  const LeaveQuestionsScope({
    required this.questions,
    required super.child,
    super.key,
  });

  final LeaveQuestions questions;

  @override
  bool updateShouldNotify(LeaveQuestionsScope oldWidget) =>
      questions != oldWidget.questions;
}

/// A page that answers the shell's [LeaveQuestions] while it is built. Outside
/// the shell, as in a widget test of the page alone, nothing asks it.
mixin AsksBeforeLeaving<T extends StatefulWidget> on State<T> {
  VoidCallback? _withdraw;

  /// Whether what is half done may be dropped. It asks her when there is
  /// something to lose.
  Future<bool> mayLeave();

  /// The tab whose screen this page is, when opening another one there drops
  /// it. `null` for the first screen of a tab, which stays under the others.
  int? get leaveTab => null;

  @override
  void initState() {
    super.initState();
    _withdraw = context
        .getInheritedWidgetOfExactType<LeaveQuestionsScope>()
        ?.questions
        .add(mayLeave, tab: leaveTab);
  }

  @override
  void dispose() {
    _withdraw?.call();
    super.dispose();
  }
}
