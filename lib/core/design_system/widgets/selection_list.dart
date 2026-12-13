import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/widgets/reveal.dart';

/// A list beside a detail pane: one of [ids] is selected, and picking another
/// one, with the arrows or otherwise, brings it into view. So does moving the
/// selected one by what she did, see [placedBy].
///
/// Every row is built, not only those in sight: a row that is not built cannot
/// be scrolled to, and the wheel may have left the selected one far behind.
/// The lists it is for, a session's sales and the store's customers, are short.
class SelectionList extends StatefulWidget {
  const SelectionList({
    required this.ids,
    required this.selectedId,
    required this.placedBy,
    required this.itemBuilder,
    super.key,
  });

  final List<String> ids;
  final String? selectedId;

  /// What she can change that moves the selected row without picking another
  /// one: the search, and what the list is ordered by. A row that is added
  /// above moves it too, and then the list stays where the wheel left it.
  final Object? placedBy;

  /// The row of `ids[index]`.
  final Widget Function(int index) itemBuilder;

  @override
  State<SelectionList> createState() => _SelectionListState();
}

class _SelectionListState extends State<SelectionList> {
  final _keys = <String, GlobalKey>{};

  GlobalKey _keyOf(String id) => _keys.putIfAbsent(id, GlobalKey.new);

  @override
  void didUpdateWidget(SelectionList oldWidget) {
    super.didUpdateWidget(oldWidget);
    final selected = widget.selectedId;
    if (selected == null) return;
    if (selected != oldWidget.selectedId ||
        widget.placedBy != oldWidget.placedBy) {
      revealAfterFrame(_keyOf(selected));
    }
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, id) in widget.ids.indexed) ...[
          if (index > 0) const Divider(),
          KeyedSubtree(key: _keyOf(id), child: widget.itemBuilder(index)),
        ],
      ],
    ),
  );
}
