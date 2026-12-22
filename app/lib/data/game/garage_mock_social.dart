import '../models/map_spot.dart';
import '../models/planet_news.dart';

class GarageSocialPost {
  const GarageSocialPost({
    required this.news,
    required this.comments,
  });

  final PlanetNewsItem news;
  final List<MapComment> comments;
}

class GarageMockSocial {
  const GarageMockSocial._();

  static final List<GarageSocialPost> posts = <GarageSocialPost>[
    GarageSocialPost(
      news: PlanetNewsItem(
        id: 'garage_post_1',
        title: 'Не заводится после зимы — что проверить первым?',
        summary:
            'Стоял два месяца, аккумулятор сел. Поставил новый — крутит, но не схватывает. Подскажите спокойный план проверки без лишней суеты.',
        emoji: '🚗',
        sourceName: 'Алексей, гаражный чат',
        tag: 'Помощь',
        publishedAt: DateTime(2026, 12, 21, 10, 30),
        likes: 12,
      ),
      comments: const <MapComment>[
        MapComment(authorName: 'Марина', text: 'Проверь свечи и подачу топлива, часто после простоя дело в них.'),
        MapComment(authorName: 'Илья', text: 'Ещё посмотри ошибки диагностики, если есть сканер.'),
      ],
    ),
    GarageSocialPost(
      news: PlanetNewsItem(
        id: 'garage_post_2',
        title: 'Собрал полку для инструмента своими руками',
        summary:
            'Наконец разложил ключи и расходники по местам. В гараже стало спокойнее и проще работать. Делюсь фото-идеей в комментариях.',
        emoji: '🧰',
        sourceName: 'Дима, мастерская',
        tag: 'Уют в гараже',
        publishedAt: DateTime(2026, 12, 21, 9, 10),
        likes: 8,
      ),
      comments: const <MapComment>[
        MapComment(authorName: 'Света', text: 'Очень аккуратно! Хочу так же навести порядок.'),
      ],
    ),
    GarageSocialPost(
      news: PlanetNewsItem(
        id: 'garage_post_3',
        title: 'Ищу совет по мягкой полировке фар',
        summary:
            'Фары помутнели, но царапин почти нет. Хочется аккуратно вернуть прозрачность без агрессивной химии.',
        emoji: '🔦',
        sourceName: 'Олег, новичок',
        tag: 'Совет',
        publishedAt: DateTime(2026, 12, 20, 18, 45),
        likes: 5,
      ),
      comments: const <MapComment>[
        MapComment(authorName: 'Руслан', text: 'Начни с мягкой пасты и микрофибры, обычно этого хватает.'),
        MapComment(authorName: 'Катя', text: 'После полировки лучше добавить защитный слой.'),
      ],
    ),
  ];
}
