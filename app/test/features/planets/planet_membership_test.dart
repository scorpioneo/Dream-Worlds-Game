import 'package:dreem_world/core/theme/index.dart';
import 'package:dreem_world/data/providers/app_providers.dart';
import 'package:dreem_world/data/providers/planet_providers.dart';
import 'package:dreem_world/data/repositories/mock_planet_membership_repository.dart';
import 'package:dreem_world/features/discovery/widgets/user_id_search.dart';
import 'package:dreem_world/features/planets/detail/planet_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('участник учитывается один раз на планете', () async {
    final MockPlanetMembershipRepository repository =
        MockPlanetMembershipRepository();

    await repository.join('p_fishing', 'user-one');
    await repository.join('p_fishing', 'user-one');
    await repository.join('p_fishing', 'user-two');

    final Map<String, int> counts = await repository.watchCounts(<String>[
      'p_fishing',
    ]).first;

    expect(counts['p_fishing'], 2);
    expect(await repository.isMember('p_fishing', 'user-one'), isTrue);
  });

  testWidgets('кнопка меняется на состояние вступившего участника', (
    WidgetTester tester,
  ) async {
    final MockPlanetMembershipRepository repository =
        MockPlanetMembershipRepository();
    tester.view.physicalSize = const Size(900, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          currentUserIdProvider.overrideWithValue('user-one'),
          planetMembershipRepositoryProvider.overrideWithValue(repository),
        ],
        child: MaterialApp(
          theme: AppTheme.of(AppThemeName.neonViolet),
          home: const PlanetDetailScreen(planetId: 'p_fishing'),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));

    final Finder joinButton = find.text('Присоединиться');
    await tester.ensureVisible(joinButton);
    await tester.tap(joinButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Вы уже присоединились к этой планете'), findsOneWidget);
  });

  testWidgets('поиск требует полный ID аккаунта', (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.of(AppThemeName.neonViolet),
          home: const Scaffold(body: UserIdSearch()),
        ),
      ),
    );

    await tester.enterText(find.byType(TextField), 'короткий-id');
    await tester.tap(find.byTooltip('Найти'));
    await tester.pump();

    expect(find.text('Введите полный ID из 36 символов'), findsOneWidget);
  });
}
