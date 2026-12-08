// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'transaction.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Transaction _$TransactionFromJson(Map<String, dynamic> json) => Transaction(
  id: json['id'] as String,
  barangId: json['barang'] as String,
  barangNama: json['barang_nama'] as String,
  barangImageUrl: json['barang_image_url'] as String? ?? '',
  peminjamUsername: json['peminjam_username'] as String,
  pemilikUsername: json['pemilik_username'] as String,
  tanggalMulai: DateTime.parse(json['tanggal_mulai'] as String),
  tanggalSelesai: DateTime.parse(json['tanggal_selesai'] as String),
  status: json['status'] as String,
  statusDisplay: json['status_display'] as String,
  totalHarga: json['total_harga'] as String? ?? '0',
  metodePengambilan: json['metode_pengambilan'] as String,
  metodePengambilanDisplay: json['metode_pengambilan_display'] as String,
  createdAt: DateTime.parse(json['created_at'] as String),
  peminjamDetail: json['peminjam_detail'] == null
      ? null
      : UserTransaction.fromJson(
          json['peminjam_detail'] as Map<String, dynamic>,
        ),
  pemilikDetail: json['pemilik_detail'] == null
      ? null
      : UserTransaction.fromJson(
          json['pemilik_detail'] as Map<String, dynamic>,
        ),
  barangDetail: json['barang_detail'] == null
      ? null
      : ItemTransaction.fromJson(json['barang_detail'] as Map<String, dynamic>),
  hargaTerkunci: json['harga_terkunci'] as bool?,
  buktiPembayaran: json['bukti_pembayaran'] as String?,
  buktiPembayaranUrl: json['bukti_pembayaran_url'] as String?,
  pesanPeminjam: json['pesan_peminjam'] as String?,
  catatanPenolakan: json['catatan_penolakan'] as String?,
  dibatalkanOleh: json['dibatalkan_oleh'] as String?,
  dibatalkanPada: json['dibatalkan_pada'] == null
      ? null
      : DateTime.parse(json['dibatalkan_pada'] as String),
  ratingPemilik: (json['rating_pemilik'] as num?)?.toInt(),
  ratingDilewati: json['rating_dilewati'] as bool?,
  sudahDiberiRating: json['sudah_diberi_rating'] as bool?,
);

Map<String, dynamic> _$TransactionToJson(Transaction instance) =>
    <String, dynamic>{
      'id': instance.id,
      'barang': instance.barangId,
      'barang_nama': instance.barangNama,
      'barang_image_url': instance.barangImageUrl,
      'peminjam_username': instance.peminjamUsername,
      'pemilik_username': instance.pemilikUsername,
      'tanggal_mulai': instance.tanggalMulai.toIso8601String(),
      'tanggal_selesai': instance.tanggalSelesai.toIso8601String(),
      'status': instance.status,
      'status_display': instance.statusDisplay,
      'total_harga': instance.totalHarga,
      'metode_pengambilan': instance.metodePengambilan,
      'metode_pengambilan_display': instance.metodePengambilanDisplay,
      'created_at': instance.createdAt.toIso8601String(),
      'peminjam_detail': instance.peminjamDetail,
      'pemilik_detail': instance.pemilikDetail,
      'barang_detail': instance.barangDetail,
      'harga_terkunci': instance.hargaTerkunci,
      'bukti_pembayaran': instance.buktiPembayaran,
      'bukti_pembayaran_url': instance.buktiPembayaranUrl,
      'pesan_peminjam': instance.pesanPeminjam,
      'catatan_penolakan': instance.catatanPenolakan,
      'dibatalkan_oleh': instance.dibatalkanOleh,
      'dibatalkan_pada': instance.dibatalkanPada?.toIso8601String(),
      'rating_pemilik': instance.ratingPemilik,
      'rating_dilewati': instance.ratingDilewati,
      'sudah_diberi_rating': instance.sudahDiberiRating,
    };
