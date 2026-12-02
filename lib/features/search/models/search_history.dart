class SearchHistoryItem {
  final int id;
  final String keyword;
  final DateTime? createdAt;

  const SearchHistoryItem({
    required this.id,
    required this.keyword,
    this.createdAt,
  });

  factory SearchHistoryItem.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    final parsedId =
        rawId is int ? rawId : int.tryParse(rawId?.toString() ?? '') ?? 0;

    return SearchHistoryItem(
      id: parsedId,
      keyword: (json['keyword'] ?? '').toString(),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }
}
