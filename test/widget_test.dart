import 'package:flutter_test/flutter_test.dart';
import 'package:hzu_timetable/main.dart';

void main() {
  testWidgets('bootstrap shows brand', (WidgetTester tester) async {
    await tester.pumpWidget(const HzuApp());
    expect(find.text('贺州学院'), findsOneWidget);
    expect(find.textContaining('网络基础设施'), findsOneWidget);
  });
}
