// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'transaction_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

TransactionCreateRequest _$TransactionCreateRequestFromJson(
  Map<String, dynamic> json,
) => TransactionCreateRequest(
  tanggalMulai: json['tanggal_mulai'] as String,
  tanggalSelesai: json['tanggal_selesai'] as String,
  metodePengambilan: json['metode_pengambilan'] as String,
  pesanPeminjam: json['pesan_peminjam'] as String? ?? '',
);

Map<String, dynamic> _$TransactionCreateRequestToJson(
  TransactionCreateRequest instance,
) => <String, dynamic>{
  'tanggal_mulai': instance.tanggalMulai,
  'tanggal_selesai': instance.tanggalSelesai,
  'metode_pengambilan': instance.metodePengambilan,
  'pesan_peminjam': instance.pesanPeminjam,
};

TransactionUpdateRequest _$TransactionUpdateRequestFromJson(
  Map<String, dynamic> json,
) => TransactionUpdateRequest(
  tanggalMulai: json['tanggal_mulai'] as String?,
  tanggalSelesai: json['tanggal_selesai'] as String?,
  metodePengambilan: json['metode_pengambilan'] as String?,
  pesanPeminjam: json['pesan_peminjam'] as String?,
);

Map<String, dynamic> _$TransactionUpdateRequestToJson(
  TransactionUpdateRequest instance,
) => <String, dynamic>{
  'tanggal_mulai': ?instance.tanggalMulai,
  'tanggal_selesai': ?instance.tanggalSelesai,
  'metode_pengambilan': ?instance.metodePengambilan,
  'pesan_peminjam': ?instance.pesanPeminjam,
};
