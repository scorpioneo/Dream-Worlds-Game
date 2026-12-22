class CollectionItem {
  const CollectionItem({
    required this.id,
    required this.name,
    required this.emoji,
    required this.rarity,
    required this.source,
  });

  final String id;
  final String name;
  final String emoji;
  final String rarity;
  final String source;
}

class GarageCollectionCatalog {
  const GarageCollectionCatalog._();

  static const List<CollectionItem> items = <CollectionItem>[
    CollectionItem(
      id: 'bolt',
      name: 'Болт',
      emoji: '🔩',
      rarity: 'common',
      source: 'Разбор детали',
    ),
    CollectionItem(
      id: 'spark_plug',
      name: 'Свеча зажигания',
      emoji: '🔌',
      rarity: 'common',
      source: 'Разбор детали',
    ),
    CollectionItem(
      id: 'wrench',
      name: 'Ключ',
      emoji: '🔧',
      rarity: 'rare',
      source: 'Разбор детали',
    ),
    CollectionItem(
      id: 'headlight',
      name: 'Фара',
      emoji: '🔦',
      rarity: 'rare',
      source: 'Уборка зоны',
    ),
    CollectionItem(
      id: 'wheel',
      name: 'Колесо',
      emoji: '🛞',
      rarity: 'epic',
      source: 'Уборка зоны',
    ),
  ];

  static CollectionItem? byId(String id) {
    for (final CollectionItem item in items) {
      if (item.id == id) return item;
    }
    return null;
  }
}
