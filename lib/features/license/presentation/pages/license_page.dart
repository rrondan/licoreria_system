import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:licoreria_system/core/design_system/forms/text_limits.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/design_system/widgets/on_hidden.dart';
import 'package:licoreria_system/core/di/injection.dart';
import 'package:licoreria_system/features/license/constants/license_strings.dart';
import 'package:licoreria_system/features/license/presentation/bloc/license_bloc.dart';
import 'package:licoreria_system/features/license/presentation/license_labels.dart';

/// Licencia — BR-128, for both roles: what the license of this PC allows, the
/// code to ask for one, and the field to load it. Reached from the user menu
/// and from the notice of Venta.
class LicensePage extends StatelessWidget {
  const LicensePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<LicenseBloc>()..add(const LicenseEvent.opened()),
      child: const LicensePageBody(),
    );
  }
}

/// The screen without its `BlocProvider`, for widget tests.
class LicensePageBody extends StatefulWidget {
  const LicensePageBody({super.key});

  @override
  State<LicensePageBody> createState() => _LicensePageBodyState();
}

class _LicensePageBodyState extends State<LicensePageBody> {
  final TextEditingController _text = TextEditingController();
  final FocusNode _focus = FocusNode();

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _load() =>
      context.read<LicenseBloc>().add(LicenseEvent.loadRequested(_text.text));

  void _copy(String code) {
    unawaited(Clipboard.setData(ClipboardData(text: code)));
    context.read<LicenseBloc>().add(const LicenseEvent.codeCopied());
  }

  /// A refused text stays, to be corrected; an accepted one is done with.
  void _onAnswered(BuildContext context, LicenseState state) {
    if (state is LicenseReady && state.refusal == null) _text.clear();
    // With another tab in front, the keyboard is that tab's.
    if (TickerMode.valuesOf(context).enabled) _focus.requestFocus();
  }

  static bool _isLoading(LicenseState state) =>
      state is LicenseReady && state.isLoading;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<LicenseBloc>();
    return Scaffold(
      appBar: AppBar(title: const Text(LicenseStrings.title)),
      body: OnHidden(
        onHidden: () => bloc.add(const LicenseEvent.messageDismissed()),
        child: BlocConsumer<LicenseBloc, LicenseState>(
          listenWhen: (before, now) => _isLoading(before) && !_isLoading(now),
          listener: _onAnswered,
          builder: (context, state) => Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: AppSpacing.narrowPageWidth,
              child: ListView(
                padding: AppSpacing.pagePadding,
                children: [
                  const Text(
                    LicenseStrings.help,
                    style: AppTextStyles.bodySecondary,
                  ),
                  AppSpacing.verticalLg,
                  ...switch (state) {
                    LicenseLoading() => const [
                      Text(
                        LicenseStrings.loading,
                        style: AppTextStyles.bodySecondary,
                      ),
                    ],
                    LicenseCodeUnreadable() => _known(null),
                    LicenseReady() => _known(state),
                  },
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// [ready] is null when the code could not be read.
  List<Widget> _known(LicenseReady? ready) => [
    if (ready == null)
      const Text(LicenseStrings.codeNotRead, style: AppTextStyles.error)
    else ...[
      Text(
        ready.status.label,
        style: ready.status.sells
            ? AppTextStyles.bodyStrong
            : AppTextStyles.error,
      ),
      AppSpacing.verticalLg,
      const Text(LicenseStrings.code, style: AppTextStyles.bodySecondary),
      Text(ready.pcCode, style: AppTextStyles.recoveryCode),
    ],
    AppSpacing.verticalMd,
    Wrap(
      spacing: AppSpacing.md,
      runSpacing: AppSpacing.md,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        OutlinedButton.icon(
          onPressed: ready == null ? null : () => _copy(ready.pcCode),
          icon: const Icon(Icons.copy_outlined),
          label: const Text(LicenseStrings.copyCode),
        ),
        if (ready?.isCodeCopied ?? false)
          const Text(
            LicenseStrings.codeCopied,
            style: AppTextStyles.bodyStrong,
          ),
      ],
    ),
    AppSpacing.verticalSm,
    const Text(LicenseStrings.codeHelp, style: AppTextStyles.bodySecondary),
    AppSpacing.verticalXl,
    TextField(
      controller: _text,
      focusNode: _focus,
      autofocus: true,
      maxLength: TextLimits.license,
      buildCounter: TextLimits.counter,
      decoration: InputDecoration(
        labelText: LicenseStrings.field,
        errorText: ready?.refusal,
      ),
      onChanged: (_) =>
          context.read<LicenseBloc>().add(const LicenseEvent.textChanged()),
      // Enter loads, and leaves the focus here.
      onEditingComplete: () {},
      onSubmitted: (_) => _load(),
    ),
    AppSpacing.verticalMd,
    Align(
      alignment: Alignment.centerLeft,
      child: FilledButton.icon(
        onPressed: ready == null || ready.isLoading ? null : _load,
        icon: const Icon(Icons.vpn_key_outlined),
        label: const Text(LicenseStrings.loadLicense),
      ),
    ),
    if (ready?.notice case final notice?) ...[
      AppSpacing.verticalMd,
      Text(notice, style: AppTextStyles.bodyStrong),
    ],
  ];
}
