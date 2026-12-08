// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'item_transaction.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ItemTransaction _$ItemTransactionFromJson(Map<String, dynamic> json) =>
    ItemTransaction(
      id: json['id'] as String,
      name: json['name'] as String,
      price: (json['price'] as num).toInt(),
    );

Map<String, dynamic> _$ItemTransactionToJson(ItemTransaction instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'price': instance.price,
    };
