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
/// the arrows move and Enter picks; once picked, it says what they will owe
/// and, over their limit, warns without stopping her (BR-82).
///
/// While nobody is picked, Enter stays here instead of confirming the sale.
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
  /// As many as fit under the field without scrolling the dialog.
  static const int _maxResults = 4;

  final _query = TextEditingController();
  int _highlighted = 0;

  List<TabCustomer> get _matches => widget.customers
      .where((c) => SearchText.matches(c.name, _query.text))
      .take(_maxResults)
      .toList();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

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
      setState(
        () =>
            _highlighted = (_highlighted + delta).clamp(0, matches.length - 1),
      );
    } else if (event is KeyDownEvent) {
      _pick(matches[_highlighted]);
    }
    return KeyEventResult.handled;
  }

  void _pick(TabCustomer customer) {
    _query.clear();
    _highlighted = 0;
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
          child: TextField(
            controller: _query,
            focusNode: widget.focusNode,
            decoration: const InputDecoration(
              labelText: SalesStrings.tabCustomerLabel,
              hintText: SalesStrings.tabCustomerHint,
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (_) => setState(() => _highlighted = 0),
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
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: AppSpacing.borderRadiusMd,
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                for (final (index, customer) in matches.indexed)
                  TabCustomerRow(
                    customer: customer,
                    isHighlighted: index == _highlighted,
                    onPicked: () => _pick(customer),
                  ),
              ],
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

  Widget _picked(TabCustomer customer) {
    final isOver = customer.exceedsLimitWith(widget.charge);
    return Container(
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
                if (customer.balanceWith(widget.charge) case final owed
                    when owed > 0)
                  Text(
                    AppStrings.replace(SalesStrings.tabWillOwe, {
                      'amount': Money.format(owed),
                    }),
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
