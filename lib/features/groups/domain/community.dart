/// Future-ready community container (multiple groups under one umbrella).
class CommunityBlueprint {
  CommunityBlueprint({
    required this.id,
    required this.name,
    this.description,
    this.announcementConversationId,
    this.groupIds = const [],
  });

  final String id;
  final String name;
  final String? description;
  final String? announcementConversationId;
  final List<String> groupIds;
}

/// Local-only community registry until backend communities land.
class CommunityRegistry {
  final Map<String, CommunityBlueprint> _items = {};

  List<CommunityBlueprint> get all => _items.values.toList();

  void upsert(CommunityBlueprint c) => _items[c.id] = c;

  CommunityBlueprint? get(String id) => _items[id];
}
