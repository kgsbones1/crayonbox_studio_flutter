import 'package:flutter_test/flutter_test.dart';
import 'package:crayonbox_studio_flutter/main.dart';

void main() {
  testWidgets('CrayonBox Studio smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const CrayonBoxStudioApp());
    expect(find.text('CrayonBox Studio'), findsOneWidget);
  });
}
