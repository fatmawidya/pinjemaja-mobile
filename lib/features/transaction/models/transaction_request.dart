import 'package:json_annotation/json_annotation.dart';

part 'transaction_request.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake)
class TransactionCreateRequest {
  const TransactionCreateRequest({
    required this.tanggalMulai,
    required this.tanggalSelesai,
    required this.metodePengambilan,
    this.pesanPeminjam = '',
  });

  factory TransactionCreateRequest.fromJson(Map<String, dynamic> json) =>
      _$TransactionCreateRequestFromJson(json);

  final String tanggalMulai;
  final String tanggalSelesai;
  final String metodePengambilan;
  final String pesanPeminjam;

  Map<String, dynamic> toJson() => _$TransactionCreateRequestToJson(this);
}

@JsonSerializable(fieldRename: FieldRename.snake, includeIfNull: false)
class TransactionUpdateRequest {
  const TransactionUpdateRequest({
    this.tanggalMulai,
    this.tanggalSelesai,
    this.metodePengambilan,
    this.pesanPeminjam,
  });

  factory TransactionUpdateRequest.fromJson(Map<String, dynamic> json) =>
      _$TransactionUpdateRequestFromJson(json);

  final String? tanggalMulai;
  final String? tanggalSelesai;
  final String? metodePengambilan;
  final String? pesanPeminjam;

  Map<String, dynamic> toJson() => _$TransactionUpdateRequestToJson(this);
}
