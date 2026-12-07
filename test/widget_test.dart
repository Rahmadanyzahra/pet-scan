// Ini adalah tes widget Flutter dasar.

import 'package:flutter_test/flutter_test.dart';

import 'package:login/main.dart';

void main() {
  testWidgets('App launches successfully', (WidgetTester tester) async {
    // Bangun aplikasi kita dan picu frame.
    await tester.pumpWidget(const PetScanApp());

    // Verifikasi bahwa aplikasi diluncurkan
    await tester.pumpAndSettle();
    
    // Tes berhasil jika aplikasi dimuat tanpa error
    expect(find.byType(PetScanApp), findsOneWidget);
  });
}
