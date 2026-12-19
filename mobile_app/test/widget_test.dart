import 'package:flutter_test/flutter_test.dart';
import 'package:crop_disease_app/main.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const CropDiseaseApp());
    expect(find.byType(CropDiseaseApp), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 200));
  });
}
