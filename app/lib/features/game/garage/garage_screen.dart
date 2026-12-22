import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/index.dart';
import '../../../core/widgets/index.dart';
import '../../../data/game/game_balance.dart';
import '../../../data/game/game_providers.dart';
import '../../../data/game/garage_mock_social.dart';
import '../../../data/game/models/achievement.dart';
import '../../../data/game/models/collection_item.dart';
import '../../../data/game/models/planet_progress.dart';
import '../../../data/game/models/player_progress.dart';
import '../widgets/game_hud.dart';
import 'widgets/garage_action_card.dart';
import 'widgets/garage_social_feed.dart';

class GarageScreen extends ConsumerStatefulWidget {
  const GarageScreen({super.key});

  @override
  ConsumerState<GarageScreen> createState() => _GarageScreenState();
}

class _GarageScreenState extends ConsumerState<GarageScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      ref.read(gameControllerProvider(GameBalance.carsPlanetId).notifier).refresh();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<GameState> gameAsync = ref.watch(gameControllerProvider(GameBalance.carsPlanetId));

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: NeonAppBar(
        title: 'Гараж',
        leading: BackButton(onPressed: () => context.pop()),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[
              Color(0xFF1A2238),
              Color(0xFF0A1020),
              Color(0xFF080D18),
            ],
          ),
        ),
        child: SafeArea(
          child: gameAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (Object error, StackTrace stack) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Не удалось загрузить гараж. Попробуйте ещё раз.',
                  style: AppTextStyles.body(color: Colors.white),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
            data: (GameState state) => _GarageBody(state: state),
          ),
        ),
      ),
    );
  }
}

class _GarageBody extends ConsumerWidget {
  const _GarageBody({required this.state});

  final GameState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final PlayerProgress player = state.player;
    final PlanetProgress planet = state.planet;
    final GameController controller = ref.read(gameControllerProvider(GameBalance.carsPlanetId).notifier);
    final List<GameAchievement> achievements = ref.watch(garageAchievementsProvider);
    final bool canDismantle = player.energy >= GameBalance.dismantleEnergyCost;
    final bool canClean = planet.canCleanNow(ref.read(gameClockProvider)());
    final Duration cooldown = planet.cleanCooldownRemaining(ref.read(gameClockProvider)());
    final String cleanStatus;
    if (planet.cleanCyclesCompletedToday >= GameBalance.cleanZoneDailyCycleLimit) {
      cleanStatus = 'Лимит на сегодня: ${planet.cleanCyclesCompletedToday}/${GameBalance.cleanZoneDailyCycleLimit} циклов.';
    } else if (cooldown > Duration.zero) {
      final int minutes = cooldown.inMinutes;
      final int seconds = cooldown.inSeconds % 60;
      cleanStatus = 'Кулдаун: $minutesм ${seconds.toString().padLeft(2, '0')}с. Циклы сегодня: ${planet.cleanCyclesCompletedToday}/${GameBalance.cleanZoneDailyCycleLimit}.';
    } else {
      cleanStatus = 'Циклы сегодня: ${planet.cleanCyclesCompletedToday}/${GameBalance.cleanZoneDailyCycleLimit}.';
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: <Widget>[
        Text('Автомобили / Гараж', style: AppTextStyles.headline(color: Colors.white)),
        const SizedBox(height: 6),
        Text(
          'Спокойное место, где можно возиться с деталями, наводить порядок и помогать другим.',
          style: AppTextStyles.body(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 14),
        GameHud(progress: player),
        const SizedBox(height: 16),
        GarageActionCard(
          title: 'Разобрать деталь',
          description: 'Спокойный тап: разбираем старую деталь и собираем полезные находки. Стоимость: 1 энергия.',
          icon: Icons.build_circle_outlined,
          buttonLabel: canDismantle ? 'Разобрать (-1 🔋)' : 'Нет энергии',
          accent: const Color(0xFF58CFFF),
          onPressed: canDismantle
              ? () async {
                  final String? message = await controller.dismantlePart();
                  if (context.mounted && message != null) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
                  }
                }
              : null,
          trailing: _InfoBadge(text: '+${GameBalance.dismantleXp} XP'),
        ),
        const SizedBox(height: 12),
        GarageActionCard(
          title: 'Почистить зону',
          description: 'Несколько лёгких тапов, чтобы навести порядок. После цикла — награда и небольшой отдых зоны.',
          icon: Icons.cleaning_services_outlined,
          buttonLabel: canClean ? 'Убрать (+1 шаг)' : 'Сейчас недоступно',
          accent: const Color(0xFF7CFFB2),
          progressValue: planet.cleanProgress / GameBalance.cleanZoneTargetTaps,
          progressLabel: 'Прогресс: ${planet.cleanProgress}/${GameBalance.cleanZoneTargetTaps}. $cleanStatus',
          onPressed: canClean
              ? () async {
                  final String? message = await controller.cleanTap();
                  if (context.mounted && message != null) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
                  }
                }
              : null,
          trailing: _InfoBadge(text: 'до +${GameBalance.cleanTapXp + GameBalance.cleanZoneCompletionXp} XP'),
        ),
        const SizedBox(height: 18),
        _CollectionBlock(collectionIds: player.collectionItemIds),
        const SizedBox(height: 18),
        _AchievementsBlock(achievements: achievements),
        const SizedBox(height: 18),
        GarageSocialFeed(
          posts: GarageMockSocial.posts,
          isHelped: planet.isHelped,
          onHelp: (String postId) async {
            final String? message = await controller.helpMember(postId);
            if (context.mounted && message != null) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
            }
          },
        ),
      ],
    );
  }
}

class _InfoBadge extends StatelessWidget {
  const _InfoBadge({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(text, style: AppTextStyles.caption(color: Colors.white)),
    );
  }
}

class _CollectionBlock extends StatelessWidget {
  const _CollectionBlock({required this.collectionIds});

  final List<String> collectionIds;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text('Коллекция деталей', style: AppTextStyles.title(color: Colors.white)),
        const SizedBox(height: 8),
        if (collectionIds.isEmpty)
          Text(
            'Пока пусто. Разбирайте детали и наводите порядок — находки появятся здесь.',
            style: AppTextStyles.body(color: AppColors.textSecondary),
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: collectionIds.map((String id) {
              final CollectionItem? item = GarageCollectionCatalog.byId(id);
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xCC16223D),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                ),
                child: Text(
                  '${item?.emoji ?? '🔩'} ${item?.name ?? id}',
                  style: AppTextStyles.caption(color: Colors.white),
                ),
              );
            }).toList(),
          ),
      ],
    );
  }
}

class _AchievementsBlock extends StatelessWidget {
  const _AchievementsBlock({required this.achievements});

  final List<GameAchievement> achievements;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text('Достижения', style: AppTextStyles.title(color: Colors.white)),
        const SizedBox(height: 8),
        for (final GameAchievement achievement in achievements)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xCC121C34),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: achievement.unlocked
                    ? const Color(0xFF7CFFB2).withValues(alpha: 0.35)
                    : Colors.white.withValues(alpha: 0.08),
              ),
            ),
            child: Row(
              children: <Widget>[
                Icon(
                  achievement.unlocked ? Icons.verified_rounded : Icons.radio_button_unchecked_rounded,
                  color: achievement.unlocked ? const Color(0xFF7CFFB2) : AppColors.textSecondary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(achievement.title, style: AppTextStyles.label(color: Colors.white)),
                      const SizedBox(height: 2),
                      Text(achievement.description, style: AppTextStyles.caption(color: AppColors.textSecondary)),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
