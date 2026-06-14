import 'package:dia_danh_vietnam/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Sắc màu Việt app shows main navigation', (tester) async {
    await tester.pumpWidget(const SacMauVietNam());

    expect(find.text('Sắc màu Việt'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byIcon(Icons.explore), findsOneWidget);
    expect(find.byIcon(Icons.near_me_outlined), findsOneWidget);
    expect(find.byIcon(Icons.map_outlined), findsOneWidget);
    expect(find.byIcon(Icons.person_outline), findsOneWidget);
  });

  testWidgets('Nearby tab opens without a location', (tester) async {
    await tester.pumpWidget(const SacMauVietNam());

    await tester.tap(find.byIcon(Icons.near_me_outlined));
    await tester.pumpAndSettle();

    expect(find.text('Gợi ý gần tôi'), findsOneWidget);
    expect(
      find.text('Chọn hoặc cấp quyền vị trí để xem gợi ý gần bạn.'),
      findsOneWidget,
    );
  });
}
