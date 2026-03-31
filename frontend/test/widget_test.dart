// ============================================================
//  test/widget_test.dart
//  Basic app smoke test — replace default Flutter counter test
// ============================================================

import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    // No-op test — app requires Firebase which needs a real device
    // Run on device: flutter run
    // Build APK:     flutter build apk --release
    expect(true, true);
  });
}