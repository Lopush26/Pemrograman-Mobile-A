import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:scrollstop/main.dart';

void main() {
  testWidgets('ScrollStopApp smoke test merender Dashboard', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const ScrollStopApp());
    await tester.pump();

    expect(find.byType(ScrollStopApp), findsOneWidget);
  });
}
