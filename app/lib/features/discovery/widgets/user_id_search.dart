import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/index.dart';
import '../../../core/widgets/index.dart';
import '../../../data/models/profile.dart';
import '../../../data/providers/app_providers.dart';

class UserIdSearch extends ConsumerStatefulWidget {
  const UserIdSearch({super.key});

  @override
  ConsumerState<UserIdSearch> createState() => _UserIdSearchState();
}

class _UserIdSearchState extends ConsumerState<UserIdSearch> {
  final TextEditingController _controller = TextEditingController();
  String? _searchedId;
  bool _invalidId = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _search() {
    final String id = _controller.text.trim();
    final bool valid = RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
    ).hasMatch(id);
    setState(() {
      _invalidId = !valid;
      _searchedId = valid ? id : null;
    });
  }

  Future<void> _startChat(Profile profile) async {
    try {
      final conversation = await ref
          .read(chatRepositoryProvider)
          .getOrCreateConversation(profile.id);
      if (mounted) context.push('/chat/${conversation.id}');
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Не удалось открыть чат. Повторите попытку.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final String currentId = ref.watch(currentUserIdProvider);
    final AsyncValue<Profile?>? result = _searchedId == null
        ? null
        : ref.watch(userProfileByIdProvider(_searchedId!));

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.xs,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          TextField(
            controller: _controller,
            keyboardType: TextInputType.text,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _search(),
            decoration: InputDecoration(
              labelText: 'Найти пользователя по ID',
              hintText: 'Вставьте ID аккаунта',
              prefixIcon: const Icon(Icons.person_search_rounded),
              errorText: _invalidId ? 'Введите полный ID из 36 символов' : null,
              suffixIcon: IconButton(
                tooltip: 'Найти',
                onPressed: _search,
                icon: const Icon(Icons.search_rounded),
              ),
            ),
          ),
          if (result != null) ...<Widget>[
            const SizedBox(height: AppSpacing.xs),
            result.when(
              loading: () => const LinearProgressIndicator(),
              error: (Object error, StackTrace stackTrace) => Text(
                'Не удалось выполнить поиск. Проверьте подключение.',
                style: AppTextStyles.caption(color: AppColors.textMuted),
              ),
              data: (Profile? profile) {
                if (profile == null) {
                  return Text(
                    'Пользователь с таким ID не найден.',
                    style: AppTextStyles.caption(color: AppColors.textMuted),
                  );
                }
                if (profile.id == currentId) {
                  return Text(
                    'Это ваш ID.',
                    style: AppTextStyles.caption(color: AppColors.textMuted),
                  );
                }
                return GlassCard(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: Row(
                    children: <Widget>[
                      AuraAvatar(
                        photoUrl: profile.photoUrl,
                        size: 44,
                        fallbackText: profile.name,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(profile.name, style: AppTextStyles.bodyBold()),
                            SelectableText(
                              profile.id,
                              style: AppTextStyles.caption(
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Начать чат',
                        onPressed: () => _startChat(profile),
                        icon: const Icon(Icons.chat_bubble_outline_rounded),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}
