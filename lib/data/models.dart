class Customer {
  const Customer({
    required this.id,
    required this.fullName,
    required this.firstName,
    required this.email,
    required this.phone,
    required this.country,
    required this.city,
    required this.balance,
    required this.currency,
    required this.accountNumberMasked,
  });

  factory Customer.fromJson(Map<String, dynamic> j) => Customer(
    id: j['id'] as String,
    fullName: j['fullName'] as String,
    firstName: j['firstName'] as String,
    email: j['email'] as String,
    phone: j['phone'] as String,
    country: j['country'] as String,
    city: j['city'] as String,
    balance: (j['balance'] as num).toDouble(),
    currency: j['currency'] as String,
    accountNumberMasked: j['accountNumberMasked'] as String,
  );

  final String id;
  final String fullName;
  final String firstName;
  final String email;
  final String phone;
  final String country;
  final String city;
  final double balance;
  final String currency;
  final String accountNumberMasked;
}

class PaymentCard {
  const PaymentCard({
    required this.id,
    required this.brand,
    required this.holderName,
    required this.last4,
    required this.expiryMonth,
    required this.expiryYear,
    required this.status,
    required this.eligibleForWallet,
    required this.pan,
    required this.cvv,
  });

  factory PaymentCard.fromJson(Map<String, dynamic> j) => PaymentCard(
    id: j['id'] as String,
    brand: j['brand'] as String,
    holderName: j['holderName'] as String,
    last4: j['last4'] as String,
    expiryMonth: j['expiryMonth'] as int,
    expiryYear: j['expiryYear'] as int,
    status: j['status'] as String,
    eligibleForWallet: j['eligibleForWallet'] as bool? ?? true,
    // Demo-only published test PAN (4242…). Never log this field.
    pan: j['pan'] as String? ?? '',
    cvv: j['cvv'] as String? ?? '',
  );

  final String id;
  final String brand;
  final String holderName;
  final String last4;
  final int expiryMonth;
  final int expiryYear;
  final String status;
  final bool eligibleForWallet;
  final String pan;
  final String cvv;

  PaymentCard copyWith({bool? eligibleForWallet}) => PaymentCard(
    id: id,
    brand: brand,
    holderName: holderName,
    last4: last4,
    expiryMonth: expiryMonth,
    expiryYear: expiryYear,
    status: status,
    eligibleForWallet: eligibleForWallet ?? this.eligibleForWallet,
    pan: pan,
    cvv: cvv,
  );
}

class ActivityItem {
  const ActivityItem({
    required this.id,
    required this.merchant,
    required this.note,
    required this.amount,
    required this.currency,
    required this.date,
  });

  factory ActivityItem.fromJson(Map<String, dynamic> j) => ActivityItem(
    id: j['id'] as String,
    merchant: j['merchant'] as String,
    note: j['note'] as String,
    amount: (j['amount'] as num).toDouble(),
    currency: j['currency'] as String? ?? 'USD',
    date: DateTime.parse(j['date'] as String),
  );

  final String id;
  final String merchant;
  final String note;
  final double amount;
  final String currency;
  final DateTime date;
}

class DashboardData {
  const DashboardData({
    required this.customer,
    required this.card,
    required this.activity,
  });
  final Customer customer;
  final PaymentCard card;
  final List<ActivityItem> activity;
}
