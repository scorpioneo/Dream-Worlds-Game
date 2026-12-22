import 'package:flutter/material.dart';

import '../../../../core/theme/index.dart';
import '../../../../data/game/garage_mock_social.dart';
import '../../../../data/models/map_spot.dart';

class GarageSocialFeed extends StatelessWidget {
  const GarageSocialFeed({
    super.key,
    required this.posts,
    required this.isHelped,
    required this.onHelp,
  });

  final List<GarageSocialPost> posts;
  final bool Function(String postId) isHelped;
  final Future<void> Function(String postId) onHelp;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text('Сообщество гаража', style: AppTextStyles.title(color: Colors.white)),
        const SizedBox(height: 8),
        Text(
          'Здесь можно спокойно пообщаться, попросить совет и помочь другим.',
          style: AppTextStyles.body(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 12),
        for (final GarageSocialPost post in posts) ...<Widget>[
          _GarageSocialCard(
            post: post,
            helped: isHelped(post.news.id),
            onHelp: () => onHelp(post.news.id),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class _GarageSocialCard extends StatelessWidget {
  const _GarageSocialCard({
    required this.post,
    required this.helped,
    required this.onHelp,
  });

  final GarageSocialPost post;
  final bool helped;
  final VoidCallback onHelp;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xCC0E1830),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(post.news.emoji, style: const TextStyle(fontSize: 22)),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(post.news.title, style: AppTextStyles.label(color: Colors.white)),
                    const SizedBox(height: 2),
                    Text(
                      '${post.news.sourceName} · ${post.news.tag}',
                      style: AppTextStyles.caption(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(post.news.summary, style: AppTextStyles.body(color: AppColors.textSecondary)),
          const SizedBox(height: 10),
          for (final MapComment comment in post.comments)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                '${comment.authorName}: ${comment.text}',
                style: AppTextStyles.caption(color: const Color(0xFFD7E6FF)),
              ),
            ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Icon(Icons.favorite_border_rounded, size: 16, color: AppColors.textSecondary),
              const SizedBox(width: 4),
              Text('${post.news.likes}', style: AppTextStyles.caption(color: AppColors.textSecondary)),
              const Spacer(),
              TextButton.icon(
                onPressed: helped ? null : onHelp,
                icon: Icon(
                  helped ? Icons.volunteer_activism_rounded : Icons.handshake_outlined,
                  size: 18,
                ),
                label: Text(helped ? 'Помогли' : 'Помочь'),
                style: TextButton.styleFrom(
                  foregroundColor: helped ? const Color(0xFF8BFFBF) : const Color(0xFF7BD7FF),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
