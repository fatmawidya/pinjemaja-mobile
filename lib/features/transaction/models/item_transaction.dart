import 'package:json_annotation/json_annotation.dart';

part 'item_transaction.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake)
class ItemTransaction {
  const ItemTransaction({
    required this.id,
    required this.name,
    required this.price,
  });

  factory ItemTransaction.fromJson(Map<String, dynamic> json) =>
      _$ItemTransactionFromJson(json);

  final String id;
  final String name;
  final int price;

  Map<String, dynamic> toJson() => _$ItemTransactionToJson(this);
}
