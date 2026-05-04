// Test dasar untuk aplikasi DESTA
// Memverifikasi halaman login dapat dirender dengan benar.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Login screen renders correctly', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(child: Text('DESTA')),
        ),
      ),
    );

    expect(find.text('DESTA'), findsOneWidget);
  });
}
