import 'dart:typed_data';

const int maxItemImages = 5;
const int maxItemImageBytes = 5 * 1024 * 1024;
const int maxItemPrice = 99999999;

class ItemOption {
  const ItemOption({required this.code, required this.label});

  final String code;
  final String label;
}

const List<ItemOption> itemCategories = [
  ItemOption(code: 'camping', label: 'Camping'),
  ItemOption(code: 'perkakas', label: 'Perkakas'),
  ItemOption(code: 'fotografi', label: 'Fotografi'),
  ItemOption(code: 'fashion', label: 'Fashion'),
  ItemOption(code: 'buku', label: 'Buku'),
  ItemOption(code: 'olahraga', label: 'Olahraga & Outdoor'),
  ItemOption(code: 'game', label: 'Game'),
  ItemOption(code: 'travel', label: 'Travel'),
  ItemOption(code: 'elektronik', label: 'Elektronik'),
  ItemOption(code: 'hobi', label: 'Hobi'),
  ItemOption(code: 'otomotif', label: 'Otomotif'),
  ItemOption(code: 'aksesoris', label: 'Aksesoris'),
  ItemOption(code: 'perlengkapan', label: 'Perlengkapan'),
];

const List<ItemOption> itemConditions = [
  ItemOption(code: 'baru', label: 'Baru'),
  ItemOption(code: 'baik', label: 'Baik'),
  ItemOption(code: 'cukup', label: 'Cukup Baik'),
];

String formatRupiah(int amount) {
  final digits = amount.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    final posFromEnd = digits.length - i;
    buffer.write(digits[i]);
    if (posFromEnd > 1 && posFromEnd % 3 == 1) {
      buffer.write('.');
    }
  }
  return amount < 0 ? '-Rp$buffer' : 'Rp$buffer';
}

String _str(dynamic value, [String fallback = '']) {
  if (value == null) return fallback;
  return value.toString();
}

int _int(dynamic value, [int fallback = 0]) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}

double? _nullableDouble(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString());
}

class ItemImageUpload {
  const ItemImageUpload({
    required this.bytes,
    required this.filename,
    required this.mimeType,
  });

  final Uint8List bytes;
  final String filename;
  final String mimeType;
}

class ItemImageModel {
  const ItemImageModel({
    required this.id,
    required this.url,
    required this.order,
  });

  final int id;
  final String url;
  final int order;

  factory ItemImageModel.fromJson(Map<String, dynamic> json) {
    return ItemImageModel(
      id: _int(json['id']),
      url: _str(json['url']),
      order: _int(json['order']),
    );
  }
}

class ItemOwner {
  const ItemOwner({
    required this.id,
    required this.username,
    this.avatarUrl,
    this.city = 'Lokasi belum diatur',
  });

  final int id;
  final String username;
  final String? avatarUrl;
  final String city;

  factory ItemOwner.fromJson(Map<String, dynamic> json) {
    final rawAvatar = _str(json['avatar_url']).trim();
    final rawCity = _str(json['city']).trim();
    return ItemOwner(
      id: _int(json['id']),
      username: _str(json['username']),
      avatarUrl: rawAvatar.isEmpty ? null : rawAvatar,
      city: rawCity.isEmpty ? 'Lokasi belum diatur' : rawCity,
    );
  }
}

class ItemSummary {
  const ItemSummary({
    required this.id,
    required this.name,
    required this.price,
    required this.category,
    required this.categoryDisplay,
    required this.city,
    required this.status,
    required this.displayStatus,
    this.imageUrl,
    required this.ownerId,
    required this.ownerUsername,
    this.createdAt,
  });

  final String id;
  final String name;
  final int price;
  final String category;
  final String categoryDisplay;
  final String city;
  final String status;
  final String displayStatus;
  final String? imageUrl;
  final int ownerId;
  final String ownerUsername;
  final DateTime? createdAt;

  String get formattedPrice => formatRupiah(price);
  bool get isAvailable => displayStatus == 'tersedia';

  String get statusLabel {
    switch (displayStatus) {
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

  factory ItemSummary.fromJson(Map<String, dynamic> json) {
    final rawImage = _str(json['image_url']).trim();
    final rawCity = _str(json['city']).trim();
    final rawCategory = _str(json['category'], 'perlengkapan');
    final rawStatus = _str(json['status'], 'tersedia');
    final rawDisplayStatus = _str(json['display_status'], rawStatus);

    return ItemSummary(
      id: _str(json['id']),
      name: _str(json['name']),
      price: _int(json['price']),
      category: rawCategory,
      categoryDisplay: _str(json['category_display'], rawCategory),
      city: rawCity.isEmpty ? 'Lokasi belum diatur' : rawCity,
      status: rawStatus,
      displayStatus: rawDisplayStatus,
      imageUrl: rawImage.isEmpty ? null : rawImage,
      ownerId: _int(json['owner_id']),
      ownerUsername: _str(json['owner_username']),
      createdAt: DateTime.tryParse(_str(json['created_at']))?.toLocal(),
    );
  }
}

class ItemDetail extends ItemSummary {
  const ItemDetail({
    required super.id,
    required super.name,
    required super.price,
    required super.category,
    required super.categoryDisplay,
    required super.city,
    required super.status,
    required super.displayStatus,
    super.imageUrl,
    required super.ownerId,
    required super.ownerUsername,
    super.createdAt,
    required this.description,
    required this.condition,
    required this.conditionDisplay,
    this.latitude,
    this.longitude,
    required this.images,
    required this.owner,
    required this.isOwner,
    this.updatedAt,
  });

  final String description;
  final String condition;
  final String conditionDisplay;
  final double? latitude;
  final double? longitude;
  final List<ItemImageModel> images;
  final ItemOwner owner;
  final bool isOwner;
  final DateTime? updatedAt;

  factory ItemDetail.fromJson(Map<String, dynamic> json) {
    final summary = ItemSummary.fromJson(json);
    final rawCondition = _str(json['condition'], 'baik');
    final rawImages = (json['images'] as List?) ?? const [];
    final images = rawImages
        .whereType<Map>()
        .map((e) => ItemImageModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();

    final rawOwner = json['owner'];
    final owner = rawOwner is Map
        ? ItemOwner.fromJson(Map<String, dynamic>.from(rawOwner))
        : ItemOwner(
            id: summary.ownerId,
            username: summary.ownerUsername,
            city: summary.city,
          );

    return ItemDetail(
      id: summary.id,
      name: summary.name,
      price: summary.price,
      category: summary.category,
      categoryDisplay: summary.categoryDisplay,
      city: summary.city,
      status: summary.status,
      displayStatus: summary.displayStatus,
      imageUrl: summary.imageUrl ?? (images.isNotEmpty ? images.first.url : null),
      ownerId: summary.ownerId,
      ownerUsername: summary.ownerUsername,
      createdAt: summary.createdAt,
      description: _str(json['description']),
      condition: rawCondition,
      conditionDisplay: _str(json['condition_display'], rawCondition),
      latitude: _nullableDouble(json['latitude']),
      longitude: _nullableDouble(json['longitude']),
      images: images,
      owner: owner,
      isOwner: json['is_owner'] == true,
      updatedAt: DateTime.tryParse(_str(json['updated_at']))?.toLocal(),
    );
  }
}
