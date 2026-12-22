import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dreem_world/data/game/game_providers.dart';
import 'package:dreem_world/features/game/garage/garage_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('экран гаража открывается и показывает HUD', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final DateTime fixedNow = DateTime.utc(2026, 12, 22, 12, 0);

    final GoRouter router = GoRouter(
      initialLocation: '/garage',
      routes: <RouteBase>[
        GoRoute(
          path: '/garage',
          builder: (BuildContext context, GoRouterState state) => const GarageScreen(),
        ),
      ],
    );

    await tester.binding.setSurfaceSize(const Size(900, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          gameClockProvider.overrideWithValue(() => fixedNow),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Автомобили / Гараж'), findsOneWidget);
    expect(find.textContaining('Ур.'), findsWidgets);
    expect(find.text('Разобрать деталь'), findsOneWidget);
    expect(find.text('Почистить зону'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Сообщество гаража'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Сообщество гаража'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
