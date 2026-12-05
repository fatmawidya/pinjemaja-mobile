String _s(dynamic v) => v == null ? '' : v.toString();

class PublicProfile {
  const PublicProfile({
    required this.userId,
    required this.username,
    this.avatarUrl,
    this.bio = '',
    this.rating = 0,
    this.joined,
    this.city = '',
  });

  final int userId;
  final String username;
  final String? avatarUrl;
  final String bio;
  final double rating;
  final DateTime? joined;
  final String city;

  bool get hasRating => rating > 0;

  factory PublicProfile.fromJson(Map<String, dynamic> j) => PublicProfile(
        userId: (j['user_id'] as num).toInt(),
        username: _s(j['username']),
        avatarUrl: (j['avatar_url'] as String?)?.isNotEmpty == true
            ? j['avatar_url'] as String
            : null,
        bio: _s(j['bio']),
        rating: (j['rating'] as num?)?.toDouble() ?? 0,
        joined: DateTime.tryParse(_s(j['joined']))?.toLocal(),
        city: _s(j['city']),
      );
}