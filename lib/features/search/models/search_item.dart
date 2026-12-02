class SearchItem {
  final String id;
  final String name;
  final String description;
  final String category;
  final String categoryDisplay;
  final double price;
  final String formattedPrice;
  final String location;
  final String condition;
  final String conditionDisplay;
  final String status;
  final String statusDisplay;
  final bool isAvailable;
  final String? imageUrl;
  final int? ownerId;
  final String ownerUsername;

  const SearchItem({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    required this.categoryDisplay,
    required this.price,
    required this.formattedPrice,
    required this.location,
    required this.condition,
    required this.conditionDisplay,
    required this.status,
    required this.statusDisplay,
    required this.isAvailable,
    this.imageUrl,
    this.ownerId,
    this.ownerUsername = '',
  });

  factory SearchItem.fromJson(Map<String, dynamic> json) {
    final rawPrice = json['price'];
    final parsedPrice = rawPrice is num
        ? rawPrice.toDouble()
        : double.tryParse(rawPrice?.toString() ?? '') ?? 0.0;

    final rawCategory = (json['category'] ?? json['category_code'] ?? '').toString();
    final rawCondition = (json['condition'] ?? '').toString();
    final rawStatus = (json['status'] ?? 'tersedia').toString();

    return SearchItem(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      category: rawCategory,
      categoryDisplay: (json['category_display'] ?? rawCategory).toString(),
      price: parsedPrice,
      formattedPrice:
          (json['formatted_price'] ?? _formatRupiah(parsedPrice)).toString(),
      location: (json['location'] ?? 'Lokasi belum diatur').toString(),
      condition: rawCondition,
      conditionDisplay: (json['condition_display'] ?? rawCondition).toString(),
      status: rawStatus,
      statusDisplay: (json['status_display'] ?? _defaultStatusLabel(rawStatus))
          .toString(),
      isAvailable: json['is_available'] is bool
          ? json['is_available'] as bool
          : rawStatus == 'tersedia',
      imageUrl: json['image_url']?.toString(),
      ownerId: json['owner_id'] is int
          ? json['owner_id'] as int
          : int.tryParse(json['owner_id']?.toString() ?? ''),
      ownerUsername: (json['owner_username'] ?? '').toString(),
    );
  }

  static String _formatRupiah(double amount) {
    final digits = amount.round().toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final posFromEnd = digits.length - i;
      buffer.write(digits[i]);
      if (posFromEnd > 1 && posFromEnd % 3 == 1) {
        buffer.write('.');
      }
    }
    return 'Rp$buffer';
  }

  static String _defaultStatusLabel(String status) {
    switch (status) {
      case 'tersedia':
        return 'Tersedia';
      case 'dipinjam':
        return 'Terpinjam';
      case 'pending':
        return 'Menunggu Konfirmasi';
      default:
        return 'Tidak Tersedia';
    }
  }
}
