import 'package:json_annotation/json_annotation.dart';

import 'item_transaction.dart';
import 'user_transaction.dart';

part 'transaction.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake)
class Transaction {
  const Transaction({
    required this.id,
    required this.barangId,
    required this.barangNama,
    this.barangImageUrl = '',
    required this.peminjamUsername,
    required this.pemilikUsername,
    required this.tanggalMulai,
    required this.tanggalSelesai,
    required this.status,
    required this.statusDisplay,
    required this.totalHarga,
    required this.metodePengambilan,
    required this.metodePengambilanDisplay,
    required this.createdAt,
    this.peminjamDetail,
    this.pemilikDetail,
    this.barangDetail,
    this.hargaTerkunci,
    this.buktiPembayaran,
    this.buktiPembayaranUrl,
    this.pesanPeminjam,
    this.catatanPenolakan,
    this.dibatalkanOleh,
    this.dibatalkanPada,
    this.ratingPemilik,
    this.ratingDilewati,
    this.sudahDiberiRating,
  });

  factory Transaction.fromJson(Map<String, dynamic> json) =>
      _$TransactionFromJson(json);

  final String id;

  @JsonKey(name: 'barang')
  final String barangId;
  final String barangNama;

  @JsonKey(defaultValue: '')
  final String barangImageUrl;
  final String peminjamUsername;
  final String pemilikUsername;
  final DateTime tanggalMulai;
  final DateTime tanggalSelesai;
  final String status;
  final String statusDisplay;

  @JsonKey(defaultValue: '0')
  final String totalHarga;
  final String metodePengambilan;
  final String metodePengambilanDisplay;
  final DateTime createdAt;

  final UserTransaction? peminjamDetail;
  final UserTransaction? pemilikDetail;
  final ItemTransaction? barangDetail;
  final bool? hargaTerkunci;
  final String? buktiPembayaran;
  final String? buktiPembayaranUrl;
  final String? pesanPeminjam;
  final String? catatanPenolakan;
  final String? dibatalkanOleh;
  final DateTime? dibatalkanPada;
  final int? ratingPemilik;
  final bool? ratingDilewati;
  final bool? sudahDiberiRating;

  Map<String, dynamic> toJson() => _$TransactionToJson(this);

  int get durasiHari => tanggalSelesai.difference(tanggalMulai).inDays + 1;
  bool get masihAktif =>
      !const ['selesai', 'dibatalkan', 'ditolak'].contains(status);
  bool get bisaDiberiRating =>
      status == 'selesai' &&
      sudahDiberiRating == false &&
      ratingDilewati == false;
}
