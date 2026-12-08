import 'package:json_annotation/json_annotation.dart';

part 'user_transaction.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake)
class UserTransaction {
  const UserTransaction({
    required this.id,
    required this.username,
    this.firstName = '',
    this.lastName = '',
  });

  factory UserTransaction.fromJson(Map<String, dynamic> json) =>
      _$UserTransactionFromJson(json);

  final int id;
  final String username;
  final String firstName;
  final String lastName;

  String get namaLengkap {
    final nama = '$firstName $lastName'.trim();
    return nama.isEmpty ? username : nama;
  }

  Map<String, dynamic> toJson() => _$UserTransactionToJson(this);
}
