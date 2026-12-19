import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/forms/text_limits.dart';
import 'package:licoreria_system/core/design_system/forms/validated_submit.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/utils/id_generator.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging_returnable.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging_type.dart';
import 'package:licoreria_system/features/catalog/domain/entities/product.dart';
import 'package:licoreria_system/features/catalog/presentation/forms/catalog_field_validators.dart';

/// Add or edit one packaging — a cancellable overlay over the product form
/// (ADR-0013 rule 4), not a route: it does not change context, and its result
/// is not persisted until the product form itself is saved (2026-08-16
/// decision), the active switch of a stored packaging included (ADR-0042).
///
/// Returns `(Packaging, List<PackagingReturnable>)` via `Navigator.pop`, or
/// `null` if cancelled.
///
/// [watch] tells the page, while the dialog is open, whether it holds something
/// typed that closing the program would lose (D48.3).
Future<(Packaging, List<PackagingReturnable>)?> showPackagingDialog(
  BuildContext context, {
  required String productId,
  required bool productIsChillable,
  required List<Product> returnableProducts,
  Packaging? existing,
  bool isBasePackaging = false,
  List<PackagingReturnable> existingLinks = const [],
  PackagingDialogWatch? watch,
}) {
  return showDialog<(Packaging, List<PackagingReturnable>)>(
    context: context,
    builder: (context) => _PackagingDialog(
      productId: productId,
      productIsChillable: productIsChillable,
      returnableProducts: returnableProducts,
      existing: existing,
      isBasePackaging: isBasePackaging,
      existingLinks: existingLinks,
      watch: watch,
    ),
  );
}

/// What the open packaging dialog holds, for the page under it.
class PackagingDialogWatch {
  bool Function()? _hasChanges;

  /// Whether something in the dialog differs from what it opened with. False
  /// with no dialog open.
  bool get hasChanges => _hasChanges?.call() ?? false;
}

class _PackagingDialog extends StatefulWidget {
  const _PackagingDialog({
    required this.productId,
    required this.productIsChillable,
    required this.returnableProducts,
    required this.existing,
    required this.isBasePackaging,
    required this.existingLinks,
    required this.watch,
  });

  final String productId;
  final bool productIsChillable;
  final List<Product> returnableProducts;
  final Packaging? existing;
  final bool isBasePackaging;
  final List<PackagingReturnable> existingLinks;
  final PackagingDialogWatch? watch;

  @override
  State<_PackagingDialog> createState() => _PackagingDialogState();
}

class _PackagingDialogState extends State<_PackagingDialog> {
  late final TextEditingController _name;
  late final TextEditingController _factor;
  late final TextEditingController _barcode;
  late final TextEditingController _price;
  late final TextEditingController _surcharge;
  late PackagingType _type;
  late bool _isDefault;
  late bool _isActive;
  late List<PackagingReturnable> _links;
  final _formKey = GlobalKey<FormState>();

  /// Every field as the dialog opened.
  late final Object _opened;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _name = TextEditingController(text: existing?.name ?? '');
    _factor = TextEditingController(text: '${existing?.factor ?? 1}');
    _barcode = TextEditingController(text: existing?.barcode ?? '');
    _price = TextEditingController(
      text: existing?.price == null
          ? ''
          : Money.formatForInput(existing!.price!),
    );
    _surcharge = TextEditingController(
      text: existing?.chilledSurcharge == null
          ? ''
          : Money.formatForInput(existing!.chilledSurcharge!),
    );
    _type = existing?.type ?? PackagingType.both;
    _isDefault = existing?.isDefault ?? false;
    _isActive = existing?.isActive ?? true;
    _links = [...widget.existingLinks];
    _opened = _fields;
    widget.watch?._hasChanges = _hasChanges;
  }

  Object get _fields => (
    _name.text,
    _factor.text,
    _barcode.text,
    _price.text,
    _surcharge.text,
    _type,
    _isDefault,
    _isActive,
  );

  bool _hasChanges() =>
      _fields != _opened || !listEquals(_links, widget.existingLinks);

  @override
  void dispose() {
    // It goes after its closing animation, when the next dialog may be open:
    // that one's callback stays.
    final watch = widget.watch;
    if (watch?._hasChanges == _hasChanges) watch?._hasChanges = null;
    _name.dispose();
    _factor.dispose();
    _barcode.dispose();
    _price.dispose();
    _surcharge.dispose();
    super.dispose();
  }

  void _addLink() {
    if (widget.returnableProducts.isEmpty) return;
    setState(() {
      _links = [
        ..._links,
        PackagingReturnable(
          id: IdGenerator.newId(),
          packagingId: widget.existing?.id ?? '',
          returnableProductId: widget.returnableProducts.first.id,
          quantity: 1,
          createdAt: 0,
          updatedAt: 0,
          deletedAt: null,
        ),
      ];
    });
  }

  void _removeLink(String id) {
    setState(() => _links = _links.where((l) => l.id != id).toList());
  }

  /// Every field is checked at once, each error under its field (ADR-0039).
  /// Until 2026-12-10 one message covered "name and factor" together, and a
  /// mistyped surcharge or quantity was dropped without a word.
  void _submit() {
    if (!_formKey.currentState!.validateAndFocusFirstError()) return;
    final name = _name.text.trim();
    final factor = widget.isBasePackaging ? 1 : int.parse(_factor.text.trim());
    final price = Money.parse(_price.text);
    final surcharge = widget.productIsChillable
        ? Money.parse(_surcharge.text)
        : null;

    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    final id = widget.existing?.id ?? IdGenerator.newId();
    final packaging = Packaging(
      id: id,
      productId: widget.productId,
      name: name,
      factor: factor,
      barcode: _barcode.text.trim().isEmpty ? null : _barcode.text.trim(),
      price: price,
      chilledSurcharge: surcharge,
      type: _type,
      isDefault: _isDefault,
      isActive: _isActive,
      createdAt: widget.existing?.createdAt ?? now,
      updatedAt: now,
      deletedAt: null,
    );

    final links = [for (final link in _links) link.copyWith(packagingId: id)];

    Navigator.of(context).pop((packaging, links));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.existing == null
            ? CatalogStrings.newPackagingTitle
            : CatalogStrings.editPackagingTitle,
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteractionIfError,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.isBasePackaging) ...[
                Text(
                  CatalogStrings.basePackagingHint,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                AppSpacing.verticalMd,
              ],
              TextFormField(
                controller: _name,
                autofocus: true,
                maxLength: TextLimits.name,
                buildCounter: TextLimits.counter,
                decoration: const InputDecoration(
                  labelText: CatalogStrings.packagingNameLabel,
                ),
                validator: CatalogFieldValidators.name,
              ),
              AppSpacing.verticalMd,
              TextFormField(
                controller: _factor,
                enabled: !widget.isBasePackaging,
                keyboardType: TextInputType.number,
                inputFormatters: TextLimits.wholeNumber,
                decoration: const InputDecoration(
                  labelText: CatalogStrings.factorLabel,
                ),
                // The base packaging's factor is 1 and the field is disabled
                // (INV-02). A disabled field is still validated, and "1" passes.
                validator: CatalogFieldValidators.factor,
              ),
              AppSpacing.verticalMd,
              TextFormField(
                controller: _barcode,
                maxLength: TextLimits.barcode,
                buildCounter: TextLimits.counter,
                decoration: const InputDecoration(
                  labelText: CatalogStrings.barcodeLabel,
                ),
              ),
              AppSpacing.verticalMd,
              DropdownButtonFormField<PackagingType>(
                initialValue: _type,
                decoration: const InputDecoration(
                  labelText: CatalogStrings.typeLabel,
                ),
                items: const [
                  DropdownMenuItem(
                    value: PackagingType.purchase,
                    child: Text(CatalogStrings.typePurchase),
                  ),
                  DropdownMenuItem(
                    value: PackagingType.sale,
                    child: Text(CatalogStrings.typeSale),
                  ),
                  DropdownMenuItem(
                    value: PackagingType.both,
                    child: Text(CatalogStrings.typeBoth),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _type = value);
                },
              ),
              AppSpacing.verticalMd,
              TextFormField(
                controller: _price,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: CatalogStrings.priceLabel,
                  prefixText: '${AppStrings.currencySymbol} ',
                ),
                // Read at validation time: the type above decides whether a
                // price is required.
                validator: (text) => CatalogFieldValidators.packagingPrice(
                  text,
                  requiresPrice: _type.requiresPrice,
                ),
              ),
              if (widget.productIsChillable) ...[
                AppSpacing.verticalMd,
                TextFormField(
                  controller: _surcharge,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: CatalogStrings.chilledSurchargeLabel,
                    prefixText: '${AppStrings.currencySymbol} ',
                  ),
                  validator: CatalogFieldValidators.surcharge,
                ),
              ],
              AppSpacing.verticalMd,
              // INV-01: the default is an active packaging, so an inactive one
              // cannot be ticked, and switching one off un-ticks it.
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(CatalogStrings.isDefaultPackagingLabel),
                value: _isDefault,
                onChanged: _isActive
                    ? (value) => setState(() => _isDefault = value ?? false)
                    : null,
              ),
              // Only a packaging that exists can be set aside; a new one starts
              // active. The base one never can be (INV-02), and the switch says
              // so rather than disappearing.
              if (widget.existing != null)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(CatalogStrings.isActivePackagingLabel),
                  subtitle: Text(
                    widget.isBasePackaging
                        ? CatalogStrings.basePackagingAlwaysActive
                        : CatalogStrings.isActivePackagingHelp,
                    style: AppTextStyles.caption,
                  ),
                  value: _isActive,
                  onChanged: widget.isBasePackaging
                      ? null
                      : (value) => setState(() {
                          _isActive = value;
                          if (!value) _isDefault = false;
                        }),
                ),
              AppSpacing.verticalLg,
              Text(
                CatalogStrings.returnablesSectionTitle,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              AppSpacing.verticalSm,
              for (final link in _links)
                Padding(
                  // Keyed by the link, so removing one row does not hand its
                  // product and quantity to the next (PR #8 review, S3).
                  key: ValueKey(link.id),
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: DropdownButtonFormField<String>(
                          initialValue: link.returnableProductId,
                          decoration: const InputDecoration(
                            labelText: CatalogStrings.returnableProductLabel,
                          ),
                          items: [
                            for (final product in widget.returnableProducts)
                              DropdownMenuItem(
                                value: product.id,
                                child: Text(product.name),
                              ),
                          ],
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() {
                              _links = [
                                for (final l in _links)
                                  if (l.id == link.id)
                                    l.copyWith(returnableProductId: value)
                                  else
                                    l,
                              ];
                            });
                          },
                        ),
                      ),
                      AppSpacing.horizontalSm,
                      Expanded(
                        flex: 1,
                        child: TextFormField(
                          initialValue: '${link.quantity}',
                          keyboardType: TextInputType.number,
                          inputFormatters: TextLimits.wholeNumber,
                          decoration: const InputDecoration(
                            labelText: CatalogStrings.returnableQuantityLabel,
                          ),
                          validator: CatalogFieldValidators.returnableQuantity,
                          onChanged: (value) {
                            // Only a valid quantity is kept; an invalid one is
                            // reported under the field on Save.
                            final quantity =
                                int.tryParse(value) ?? link.quantity;
                            setState(() {
                              _links = [
                                for (final l in _links)
                                  if (l.id == link.id)
                                    l.copyWith(quantity: quantity)
                                  else
                                    l,
                              ];
                            });
                          },
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline),
                        onPressed: () => _removeLink(link.id),
                      ),
                    ],
                  ),
                ),
              if (widget.returnableProducts.isNotEmpty)
                TextButton.icon(
                  onPressed: _addLink,
                  icon: const Icon(Icons.add),
                  label: const Text(CatalogStrings.addReturnableLink),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(AppStrings.cancel),
        ),
        FilledButton(
          onPressed: _submit,
          child: const Text(CatalogStrings.savePackaging),
        ),
      ],
    );
  }
}
