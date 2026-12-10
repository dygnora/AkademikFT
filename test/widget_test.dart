import 'package:akademikft/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Shows configuration error screen when initError is provided',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: AkademikFTApp(initError: 'Missing SUPABASE_URL'),
      ),
    );

    expect(find.text('Konfigurasi Supabase Diperlukan'), findsOneWidget);
    expect(find.text('Missing SUPABASE_URL'), findsOneWidget);
  });
}
