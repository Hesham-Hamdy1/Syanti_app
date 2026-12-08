import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:syanti_app/data/mock_data.dart';
import 'package:syanti_app/screens/cars/search_screen.dart';
import 'package:syanti_app/screens/requests/mechanic_requests_screen.dart';
import 'package:syanti_app/screens/requests/my_requests_screen.dart';
import 'package:syanti_app/screens/requests/widgets/request_filter_chip_widget.dart';
import 'package:syanti_app/theme/app_theme.dart';

void main() {
  setUp(() {
    MockData.currentUser = MockData.mockUsers[0];
    MockData.mockRequests = <Map<String, dynamic>>[
      _request(id: 1, service: 'Pending Service', status: 'pending'),
      _request(id: 2, service: 'Accepted Service', status: 'accepted'),
      _request(id: 3, service: 'Completed Service', status: 'completed'),
    ];
  });

  Widget wrap(Widget child) {
    return MaterialApp(theme: AppTheme.dark, home: child);
  }

  testWidgets('owner request filter switches between the four sections', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(wrap(const MyRequestsScreen()));

    expect(find.text('Pending Service'), findsOneWidget);
    expect(find.text('Accepted Service'), findsOneWidget);
    expect(find.text('Completed Service'), findsOneWidget);

    await tester.tap(
      find.widgetWithText(RequestFilterChipWidget, 'قيد الانتظار'),
    );
    await tester.pump();
    expect(find.text('Pending Service'), findsOneWidget);
    expect(find.text('Accepted Service'), findsNothing);
    expect(find.text('Completed Service'), findsNothing);

    await tester.tap(
      find.widgetWithText(RequestFilterChipWidget, 'قيد الصيانة'),
    );
    await tester.pump();
    expect(find.text('Accepted Service'), findsOneWidget);
    expect(find.text('Pending Service'), findsNothing);

    await tester.tap(find.widgetWithText(RequestFilterChipWidget, 'مكتملة'));
    await tester.pump();
    expect(find.text('Completed Service'), findsOneWidget);
    expect(find.text('Accepted Service'), findsNothing);

    await tester.tap(find.widgetWithText(RequestFilterChipWidget, 'الكل'));
    await tester.pump();
    expect(find.text('Pending Service'), findsOneWidget);
    expect(find.text('Accepted Service'), findsOneWidget);
    expect(find.text('Completed Service'), findsOneWidget);
  });

  testWidgets('mechanic request filter switches between the four sections', (
    WidgetTester tester,
  ) async {
    MockData.currentUser = MockData.mockUsers[1];

    await tester.pumpWidget(wrap(const MechanicRequestsScreen()));

    await tester.tap(find.widgetWithText(RequestFilterChipWidget, 'جديدة'));
    await tester.pump();
    expect(find.text('Pending Service'), findsOneWidget);
    expect(find.text('Accepted Service'), findsNothing);

    await tester.tap(find.widgetWithText(RequestFilterChipWidget, 'مقبولة'));
    await tester.pump();
    expect(find.text('Accepted Service'), findsOneWidget);
    expect(find.text('Pending Service'), findsNothing);

    await tester.tap(find.widgetWithText(RequestFilterChipWidget, 'مكتملة'));
    await tester.pump();
    expect(find.text('Completed Service'), findsOneWidget);
    expect(find.text('Accepted Service'), findsNothing);
  });

  testWidgets('search finds workshops and services', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(wrap(const SearchScreen()));
    await tester.pump();

    await tester.enterText(find.byType(TextField), 'Auto');
    await tester.pump();
    expect(find.text('Auto Care Center'), findsOneWidget);
    expect(find.text('تغيير الزيت والفلاتر'), findsNothing);

    await tester.enterText(find.byType(TextField), 'زيت');
    await tester.pump();
    expect(find.text('تغيير الزيت والفلاتر'), findsOneWidget);
    expect(find.text('Auto Care Center'), findsNothing);
  });
}

Map<String, dynamic> _request({
  required int id,
  required String service,
  required String status,
}) {
  return <String, dynamic>{
    'id': id,
    'ownerPhone': MockData.mockUsers[0]['phone'],
    'carId': 1,
    'mechanicPhone': MockData.mockUsers[1]['phone'],
    'serviceType': service,
    'notes': '',
    'status': status,
    'createdAt': '2026-12-01',
  };
}
