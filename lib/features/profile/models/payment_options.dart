const List<String> paymentProviders = [
  'BCA', 'BRI', 'BNI', 'Mandiri', 'OVO', 'GoPay', 'DANA', 'ShopeePay',
];

const Set<String> ewalletProviders = {'OVO', 'GoPay', 'DANA', 'ShopeePay'};

bool isEwallet(String provider) => ewalletProviders.contains(provider);