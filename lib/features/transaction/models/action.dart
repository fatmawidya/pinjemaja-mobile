enum TransactionActionType {
  accept('terima'),
  reject('tolak'),
  cancel('batal'),
  confirmPickup('konfirmasi_pengambilan'),
  resend('kirim_ulang');

  const TransactionActionType(this.value);
  final String value;
}

class TransactionAction {
  const TransactionAction(this.type);
  final TransactionActionType type;

  Map<String, dynamic> toJson({String? reason}) => {
    'aksi': type.value,
    if (reason != null && reason.trim().isNotEmpty) 'alasan': reason.trim(),
  };
}
