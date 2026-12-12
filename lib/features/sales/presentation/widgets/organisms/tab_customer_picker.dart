import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/tab/tab_customer.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/core/utils/search_text.dart';
import 'package:licoreria_system/features/sales/constants/sales_strings.dart';
import 'package:licoreria_system/features/sales/presentation/forms/sale_labels.dart';
import 'package:licoreria_system/features/sales/presentation/widgets/molecules.dart';

/// Whose tab the sale goes on — F9 step 1, BR-80. She types part of the name,
/// the arrows move and Enter picks; once picked, it says where this sale
/// leaves their balance and, over their limit, warns without stopping her
/// (BR-82).
///
/// While nobody is picked, Enter stays here instead of confirming the sale. It
/// picks nobody until she types or uses the arrows: the first one of the list
/// is nobody she chose.
class TabCustomerPicker extends StatefulWidget {
  const TabCustomerPicker({
    required this.customers,
    required this.selected,
    required this.charge,
    required this.focusNode,
    required this.onChanged,
    super.key,
  });

  /// Only those allowed a tab.
  final List<TabCustomer> customers;
  final TabCustomer? selected;

  /// Céntimos of this sale that go on the tab.
  final int charge;

  /// Of the search field.
  final FocusNode focusNode;

  /// `null` to pick another one.
  final ValueChanged<TabCustomer?> onChanged;

  @override
  State<TabCustomerPicker> createState() => _TabCustomerPickerState();
}

class _TabCustomerPickerState extends State<TabCustomerPicker> {
  /// As many as fit under the field without scrolling the dialog. The list
  /// scrolls to the rest: whoever is left out could take no charge.
  static const int _rowsInSight = 4;

  final _query = TextEditingController();
  final _scroll = ScrollController();

  /// The one Enter picks; `null` while she has not typed nor used the arrows.
  int? _highlighted;

  /// To bring into view: in a mixed payment the dialog scrolls, and Enter must
  /// not pick somebody she cannot see.
  final _rowKeys = <String, GlobalKey>{};
  final _listKey = GlobalKey();
  final _pickedKey = GlobalKey();

  GlobalKey _rowKey(TabCustomer customer) =>
      _rowKeys.putIfAbsent(customer.id, GlobalKey.new);

  /// The closest name first: typing highlights that one, and Enter picks it.
  List<TabCustomer> get _matches => SearchText.closestFirst(
    widget.customers,
    _query.text,
    textOf: (customer) => customer.name,
  );

  @override
  void didUpdateWidget(TabCustomerPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selected != null && widget.selected != oldWidget.selected) {
      _reveal(_pickedKey);
    }
  }

  @override
  void dispose() {
    _query.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _highlight(int? index) {
    setState(() => _highlighted = index);
    if (index == null) return;
    final matches = _matches;
    if (index < matches.length) _reveal(_rowKey(matches[index]));
  }

  /// Another search starts from the top of its list.
  void _searchChanged(String text) {
    if (_scroll.hasClients) _scroll.jumpTo(0);
    _highlight(text.trim().isEmpty ? null : 0);
  }

  /// Scrolls only as far as it has to, down or up.
  void _reveal(GlobalKey key) =>
      WidgetsBinding.instance.addPostFrameCallback((_) {
        for (final policy in [
          ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
          ScrollPositionAlignmentPolicy.keepVisibleAtStart,
        ]) {
          final shown = key.currentContext;
          if (shown == null) return;
          unawaited(Scrollable.ensureVisible(shown, alignmentPolicy: policy));
        }
      });

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    final delta = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowDown => 1,
      LogicalKeyboardKey.arrowUp => -1,
      LogicalKeyboardKey.enter || LogicalKeyboardKey.numpadEnter => 0,
      _ => null,
    };
    if (delta == null || event is KeyUpEvent) return KeyEventResult.ignored;
    final matches = _matches;
    if (matches.isEmpty) return KeyEventResult.handled;
    if (delta != 0) {
      _highlight(switch (_highlighted) {
        null => 0,
        final current => (current + delta).clamp(0, matches.length - 1),
      });
    } else if (_highlighted case final index? when event is KeyDownEvent) {
      _pick(matches[index]);
    }
    return KeyEventResult.handled;
  }

  void _pick(TabCustomer customer) {
    _query.clear();
    _highlighted = null;
    widget.onChanged(customer);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.customers.isEmpty) {
      return const Text(
        SalesStrings.tabNoCustomers,
        style: AppTextStyles.bodySecondary,
      );
    }
    return switch (widget.selected) {
      null => _search(),
      final customer => _picked(customer),
    };
  }

  Widget _search() {
    final matches = _matches;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        Focus(
          canRequestFocus: false,
          skipTraversal: true,
          onKeyEvent: _onKey,
          // Whom she can pick, as soon as the keyboard is here.
          onFocusChange: (hasFocus) {
            if (hasFocus) _reveal(_listKey);
          },
          child: TextField(
            controller: _query,
            focusNode: widget.focusNode,
            decoration: const InputDecoration(
              labelText: SalesStrings.tabCustomerLabel,
              hintText: SalesStrings.tabCustomerHint,
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: _searchChanged,
          ),
        ),
        if (matches.isEmpty)
          Text(
            AppStrings.replace(SalesStrings.tabNoMatches, {
              'query': _query.text.trim(),
            }),
            style: AppTextStyles.bodySecondary,
          )
        else
          Container(
            key: _listKey,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: AppSpacing.borderRadiusMd,
              border: Border.all(color: AppColors.border),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxHeight: _rowsInSight * AppSpacing.tableRowHeight,
              ),
              child: _rows(matches),
            ),
          ),
        const KeyHint(
          keys: [
            SalesStrings.keyUp,
            SalesStrings.keyDown,
            SalesStrings.keyEnter,
          ],
          label: SalesStrings.tabPickHint,
        ),
      ],
    );
  }

  /// Its scrollbar always shows: it is what says that there are more.
  Widget _rows(List<TabCustomer> matches) => ScrollConfiguration(
    behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
    child: Scrollbar(
      controller: _scroll,
      thumbVisibility: true,
      child: SingleChildScrollView(
        controller: _scroll,
        child: Column(
          children: [
            for (final (index, customer) in matches.indexed)
              TabCustomerRow(
                key: _rowKey(customer),
                customer: customer,
                isHighlighted: index == _highlighted,
                onPicked: () => _pick(customer),
              ),
          ],
        ),
      ),
    ),
  );

  Widget _picked(TabCustomer customer) {
    final isOver = customer.exceedsLimitWith(widget.charge);
    return Container(
      key: _pickedKey,
      padding: AppSpacing.paddingLg,
      decoration: BoxDecoration(
        color: isOver ? AppColors.warningSurface : AppColors.infoSurface,
        borderRadius: AppSpacing.borderRadiusLg,
        border: Border.all(color: isOver ? AppColors.warning : AppColors.info),
      ),
      child: Row(
        spacing: AppSpacing.lg,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.xxs,
              children: [
                Text(customer.name, style: AppTextStyles.cardTitle),
                Text(
                  SaleLabels.balance(customer.balance),
                  style: AppTextStyles.bodySmall,
                ),
                Text(
                  SaleLabels.balanceAfter(customer.balanceWith(widget.charge)),
                  style: AppTextStyles.bodyStrong,
                ),
                if (isOver)
                  Text(
                    AppStrings.replace(SalesStrings.tabOverLimit, {
                      'limit': Money.format(customer.creditLimit),
                    }),
                    style: AppTextStyles.bodyStrong.copyWith(
                      color: AppColors.warning,
                    ),
                  ),
              ],
            ),
          ),
          ExcludeFocus(
            child: OutlinedButton(
              onPressed: () => widget.onChanged(null),
              child: const Text(SalesStrings.tabChange),
            ),
          ),
        ],
      ),
    );
  }
}
