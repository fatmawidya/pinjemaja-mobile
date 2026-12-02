class FilterOption {
  final String code;
  final String label;

  const FilterOption({required this.code, required this.label});

  factory FilterOption.fromJson(Map<String, dynamic> json) {
    return FilterOption(
      code: (json['code'] ?? '').toString(),
      label: (json['label'] ?? json['code'] ?? '').toString(),
    );
  }
}

class SearchFilter {
  final String query;
  final List<String> categories;
  final List<String> locations;
  final String customLocation;
  final bool nearbyOnly;
  final List<String> conditions;
  final int? minPrice;
  final int? maxPrice;
  final String sort;

  const SearchFilter({
    this.query = '',
    this.categories = const [],
    this.locations = const [],
    this.customLocation = '',
    this.nearbyOnly = false,
    this.conditions = const [],
    this.minPrice,
    this.maxPrice,
    this.sort = 'latest',
  });

  static const List<FilterOption> defaultCategories = [
    FilterOption(code: 'game', label: 'Game'),
    FilterOption(code: 'elektronik', label: 'Elektronik'),
    FilterOption(code: 'camping', label: 'Camping'),
    FilterOption(code: 'fotografi', label: 'Fotografi'),
    FilterOption(code: 'fashion', label: 'Fashion'),
    FilterOption(code: 'buku', label: 'Buku'),
    FilterOption(code: 'olahraga', label: 'Olahraga & Outdoor'),
    FilterOption(code: 'perkakas', label: 'Perkakas'),
    FilterOption(code: 'travel', label: 'Travel'),
    FilterOption(code: 'hobi', label: 'Hobi'),
    FilterOption(code: 'otomotif', label: 'Otomotif'),
    FilterOption(code: 'aksesoris', label: 'Aksesoris'),
    FilterOption(code: 'perlengkapan', label: 'Perlengkapan'),
  ];

  static const List<FilterOption> defaultConditions = [
    FilterOption(code: 'baru', label: 'Baru'),
    FilterOption(code: 'baik', label: 'Baik'),
    FilterOption(code: 'cukup', label: 'Cukup Baik'),
  ];

  static const List<FilterOption> sortOptions = [
    FilterOption(code: 'latest', label: 'Terbaru'),
    FilterOption(code: 'price_asc', label: 'Termurah'),
    FilterOption(code: 'price_desc', label: 'Termahal'),
    FilterOption(code: 'name_asc', label: 'Nama (A-Z)'),
  ];

  static const List<String> defaultLocations = [
    'Bandung',
    'Bekasi',
    'Bogor',
    'Depok',
    'Jakarta',
    'Surabaya',
    'Tangerang',
    'Yogyakarta',
  ];

  /// Jumlah filter aktif (tidak menghitung kata kunci pencarian).
  int get activeFilterCount {
    var count = 0;
    count += categories.length;
    count += locations.length;
    if (customLocation.trim().isNotEmpty) count += 1;
    if (nearbyOnly) count += 1;
    count += conditions.length;
    if (minPrice != null || maxPrice != null) count += 1;
    if (sort != 'latest') count += 1;
    return count;
  }

  bool get hasAnyFilter => activeFilterCount > 0 || query.trim().isNotEmpty;

  SearchFilter copyWith({
    String? query,
    List<String>? categories,
    List<String>? locations,
    String? customLocation,
    bool? nearbyOnly,
    List<String>? conditions,
    int? minPrice,
    bool clearMinPrice = false,
    int? maxPrice,
    bool clearMaxPrice = false,
    String? sort,
  }) {
    return SearchFilter(
      query: query ?? this.query,
      categories: categories ?? this.categories,
      locations: locations ?? this.locations,
      customLocation: customLocation ?? this.customLocation,
      nearbyOnly: nearbyOnly ?? this.nearbyOnly,
      conditions: conditions ?? this.conditions,
      minPrice: clearMinPrice ? null : (minPrice ?? this.minPrice),
      maxPrice: clearMaxPrice ? null : (maxPrice ?? this.maxPrice),
      sort: sort ?? this.sort,
    );
  }

  SearchFilter resetFiltersOnly() {
    return SearchFilter(query: query);
  }

  SearchFilter resetAll() {
    return const SearchFilter();
  }

  Map<String, String> toQueryParameters() {
    final params = <String, String>{};
    final trimmedQuery = query.trim();
    if (trimmedQuery.isNotEmpty) {
      params['q'] = trimmedQuery;
    }
    if (categories.isNotEmpty) {
      params['category'] = categories.join(',');
    }

    final allLocations = <String>[
      ...locations,
      if (customLocation.trim().isNotEmpty) customLocation.trim(),
    ];
    if (allLocations.isNotEmpty) {
      params['location'] = allLocations.join(',');
    }
    if (nearbyOnly) {
      params['nearby'] = '1';
    }
    if (conditions.isNotEmpty) {
      params['condition'] = conditions.join(',');
    }
    if (minPrice != null) {
      params['min_price'] = minPrice.toString();
    }
    if (maxPrice != null) {
      params['max_price'] = maxPrice.toString();
    }
    if (sort.isNotEmpty && sort != 'latest') {
      params['sort'] = sort;
    }
    return params;
  }
}
