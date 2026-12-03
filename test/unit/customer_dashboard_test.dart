import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:milk_hub/features/customer/customer_shell.dart';
import 'package:milk_hub/models/notification_model.dart';
import 'package:milk_hub/providers/notification_provider.dart';

void main() {
  group('Customer Dashboard & Backend Integration Tests', () {
    test('unreadNotificationsCountProvider calculates unread notifications count', () {
      final container = ProviderContainer(
        overrides: [
          notificationsProvider.overrideWith((ref) => [
                NotificationModel(
                  id: 'n1',
                  targetRole: 'customer',
                  title: 'Order Confirmed',
                  message: 'Milk delivered',
                  isRead: false,
                  createdAt: DateTime.now(),
                ),
                NotificationModel(
                  id: 'n2',
                  targetRole: 'customer',
                  title: 'Rate Update',
                  message: 'New rates apply',
                  isRead: true,
                  createdAt: DateTime.now(),
                ),
                NotificationModel(
                  id: 'n3',
                  targetRole: 'customer',
                  title: 'Bill Generated',
                  message: 'Monthly bill',
                  isRead: false,
                  createdAt: DateTime.now(),
                ),
              ]),
        ],
      );

      final unreadCount = container.read(unreadNotificationsCountProvider);
      expect(unreadCount, equals(2));
    });

    testWidgets('CustomerShell renders 4 navigation icons and center orange FAB',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: CustomerShell(
            child: Text('Home Content'),
          ),
        ),
      );

      expect(find.text('Home Content'), findsOneWidget);
      expect(find.byIcon(Icons.home_rounded), findsOneWidget);
      expect(find.byIcon(Icons.calendar_month_outlined), findsOneWidget);
      expect(find.byIcon(Icons.add_rounded), findsOneWidget);
      expect(find.byIcon(Icons.receipt_long_outlined), findsOneWidget);
      expect(find.byIcon(Icons.person_outline_rounded), findsOneWidget);
    });
  });
}
