import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/widgets/tocapu_stripe.dart';

import '../../../support/widget_host.dart';

/// ADR-0037: the identity's one decoration, 6 px, under the shell's bar.
void main() {
  testWidgets('should be 6 px tall across the whole width', (tester) async {
    await pumpHosted(tester, const Column(children: [TocapuStripe()]));

    final size = tester.getSize(find.byType(TocapuStripe));
    expect(size.height, AppSpacing.tocapuStripeHeight);
    expect(size.width, storeScreen.width);
  });

  test('should repeat teja, corn, San Blas and cal', () {
    expect(AppColors.tocapuStripe, [
      AppColors.primary,
      AppColors.corn,
      AppColors.info,
      AppColors.background,
    ]);
  });
}
