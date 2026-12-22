import 'package:flutter/material.dart';

import '../../../core/theme/index.dart';
import '../../../data/game/game_balance.dart';
import '../../../data/game/models/player_progress.dart';

class GameHud extends StatelessWidget {
  const GameHud({
    super.key,
    required this.progress,
    this.compact = false,
  });

  final PlayerProgress progress;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double width = constraints.maxWidth;
        final bool showXpBar = width >= 340;
        final bool showXpNumbers = width >= 500;
        final bool showNutsLabel = width >= 420;
        final bool showParts = width >= 330;
        final bool showPartsLabel = width >= 470;

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xCC0A1630),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFF3D8BFF).withValues(alpha: 0.35)),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: const Color(0xFF2B7FFF).withValues(alpha: 0.18),
                blurRadius: 14,
              ),
            ],
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: SizedBox(
              width: width - 20,
              child: Row(
                children: <Widget>[
                  _HudPill(
                    icon: Icons.military_tech_rounded,
                    iconColor: const Color(0xFFFFD36A),
                    label: 'Ур. ${progress.level}',
                  ),
                  const SizedBox(width: 8),
                  if (showXpBar)
                    Expanded(
                      child: _XpMiniBar(
                        progress: progress,
                        showNumbers: showXpNumbers,
                      ),
                    )
                  else
                    _HudPill(
                      icon: Icons.auto_awesome_rounded,
                      iconColor: const Color(0xFF7BE7FF),
                      label: '${progress.xpInCurrentLevel}/${progress.xpToNextLevel}',
                    ),
                  const SizedBox(width: 8),
                  _HudPill(
                    icon: Icons.bolt_rounded,
                    iconColor: const Color(0xFF7CFFB2),
                    label: '${progress.energy}/${GameBalance.maxEnergy}',
                  ),
                  const SizedBox(width: 8),
                  _HudPill(
                    icon: Icons.settings_rounded,
                    iconColor: const Color(0xFFFFC86A),
                    label: showNutsLabel ? '${progress.nuts} гаек' : '${progress.nuts}',
                  ),
                  if (showParts) ...<Widget>[
                    const SizedBox(width: 8),
                    _HudPill(
                      icon: Icons.extension_rounded,
                      iconColor: const Color(0xFF9FD7FF),
                      label: showPartsLabel ? '${progress.parts} дет.' : '${progress.parts}',
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _XpMiniBar extends StatelessWidget {
  const _XpMiniBar({required this.progress, required this.showNumbers});

  final PlayerProgress progress;
  final bool showNumbers;

  @override
  Widget build(BuildContext context) {
    final double value = (progress.xpInCurrentLevel / progress.xpToNextLevel).clamp(0.0, 1.0);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (showNumbers)
          Text(
            'XP ${progress.xpInCurrentLevel}/${progress.xpToNextLevel}',
            style: AppTextStyles.caption(color: AppColors.textSecondary).copyWith(fontSize: 10),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        if (showNumbers) const SizedBox(height: 3),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: value,
            minHeight: 7,
            backgroundColor: Colors.white.withValues(alpha: 0.10),
            valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF54D6FF)),
          ),
        ),
      ],
    );
  }
}

class _HudPill extends StatelessWidget {
  const _HudPill({
    required this.icon,
    required this.iconColor,
    required this.label,
  });

  final IconData icon;
  final Color iconColor;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(icon, size: 14, color: iconColor),
        const SizedBox(width: 4),
        Text(
          label,
          style: AppTextStyles.caption(color: Colors.white).copyWith(
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}
