import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wansa/main.dart';

void main() {
  testWidgets('shows the Wansa sign-up screen', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();

    await tester.pumpWidget(WansaApp(preferences: preferences));
    await tester.pumpAndSettle();

    expect(find.text('ونسة'), findsOneWidget);
    expect(find.text('إنشاء حساب'), findsNWidgets(2));
    expect(find.text('تاريخ الميلاد'), findsOneWidget);
  });
}
