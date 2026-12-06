import 'package:pinjem_aja_mobile/features/profile/models/payment_options.dart';

String _s(dynamic v) => v == null ? '' : v.toString();

class Profile {
  const Profile({
    required this.userId,
    required this.username,
    required this.email,
    this.phoneNumber = '',
    this.bio = '',
    this.avatarUrl,
    this.province = '',
    this.city = '',
    this.district = '',
    this.subdistrict = '',
    this.streetAddress = '',
    this.paymentProvider = '',
    this.paymentNumber = '',
    this.paymentHolder = '',
    this.hasPaymentInfo = false,
    this.rating = 0,
    this.joined,
  });

  final int userId;
  final String username;
  final String email;
  final String phoneNumber;
  final String bio;
  final String? avatarUrl;
  final String province;
  final String city;
  final String district;
  final String subdistrict;
  final String streetAddress;
  final String paymentProvider;
  final String paymentNumber;
  final String paymentHolder;
  final bool hasPaymentInfo;
  final double rating;
  final DateTime? joined;

  bool get isEwallet => ewalletProviders.contains(paymentProvider);
  bool get hasRating => rating > 0;

  factory Profile.fromJson(Map<String, dynamic> j) => Profile(
        userId: (j['user_id'] as num).toInt(),
        username: _s(j['username']),
        email: _s(j['email']),
        phoneNumber: _s(j['phone_number']),
        bio: _s(j['bio']),
        avatarUrl: (j['avatar_url'] as String?)?.isNotEmpty == true
            ? j['avatar_url'] as String
            : null,
        province: _s(j['province']),
        city: _s(j['city']),
        district: _s(j['district']),
        subdistrict: _s(j['subdistrict']),
        streetAddress: _s(j['street_address']),
        paymentProvider: _s(j['payment_provider']),
        paymentNumber: _s(j['payment_number']),
        paymentHolder: _s(j['payment_holder']),
        hasPaymentInfo: j['has_payment_info'] == true,
        rating: (j['rating'] as num?)?.toDouble() ?? 0,
        joined: DateTime.tryParse(_s(j['joined']))?.toLocal(),
      );

  Map<String, dynamic> toCacheJson() => {
        'user_id': userId,
        'username': username,
        'email': email,
        'phone_number': phoneNumber,
        'bio': bio,
        'avatar_url': avatarUrl,
        'province': province,
        'city': city,
        'district': district,
        'subdistrict': subdistrict,
        'street_address': streetAddress,
        'payment_provider': paymentProvider,
        'payment_number': _mask(paymentNumber),
        'payment_holder': paymentHolder,
        'has_payment_info': hasPaymentInfo,
        'rating': rating,
        'joined': joined?.toUtc().toIso8601String(),
      };

  static String _mask(String n) =>
      n.length <= 4 ? n : '${'•' * (n.length - 4)}${n.substring(n.length - 4)}';

  Profile copyWith({
    String? email,
    String? phoneNumber,
    String? bio,
    String? avatarUrl,
    bool clearAvatar = false,
    String? province,
    String? city,
    String? district,
    String? subdistrict,
    String? streetAddress,
    String? paymentProvider,
    String? paymentNumber,
    String? paymentHolder,
  }) {
    final provider = paymentProvider ?? this.paymentProvider;
    final number = paymentNumber ?? this.paymentNumber;
    final holder = paymentHolder ?? this.paymentHolder;
    return Profile(
      userId: userId,
      username: username,
      email: email ?? this.email,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      bio: bio ?? this.bio,
      avatarUrl: clearAvatar ? null : (avatarUrl ?? this.avatarUrl),
      province: province ?? this.province,
      city: city ?? this.city,
      district: district ?? this.district,
      subdistrict: subdistrict ?? this.subdistrict,
      streetAddress: streetAddress ?? this.streetAddress,
      paymentProvider: provider,
      paymentNumber: number,
      paymentHolder: holder,
      hasPaymentInfo:
          provider.isNotEmpty && number.isNotEmpty && holder.isNotEmpty,
      rating: rating,
      joined: joined,
    );
  }
}