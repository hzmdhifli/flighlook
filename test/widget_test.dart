import 'package:flutter_test/flutter_test.dart';
import 'package:flight_look/main.dart';

void main() {
  testWidgets('Search screen displays route and dates', (tester) async {
    await tester.pumpWidget(const FlightApp());
    expect(find.text('Find your flight'), findsOneWidget);
    expect(find.text('Search flights'), findsOneWidget);
  });
  test('Formats local flight times and durations', () {
    expect(clockText('2026-12-25T18:30:00'), '18:30');
    expect(durationText('PT7H30M'), '7h 30m');
  });
}
