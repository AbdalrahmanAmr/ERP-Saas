import 'package:erp_core/erp_core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows setup guidance when cloud config is missing', (
    tester,
  ) async {
    await tester.pumpWidget(const ErpCoreApp());
    await tester.tap(find.text('EN'));
    await tester.pumpAndSettle();

    expect(
      find.text('Supabase is not configured in this build.'),
      findsOneWidget,
    );
    expect(find.textContaining('SUPABASE_PUBLISHABLE_KEY'), findsOneWidget);
  });
}
