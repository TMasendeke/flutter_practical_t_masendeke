import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../core/debug_config.dart';
import 'models.dart';

class BankingException implements Exception {
  BankingException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Repository boundary. Screens depend on this interface, never on assets
/// directly, so tests inject fakes and a real API can replace the JSON impl.
abstract class BankingRepository {
  Future<DashboardData> loadDashboard();
  Future<Customer> loadCustomer();
  Future<PaymentCard> loadCard();
  Future<List<ActivityItem>> loadActivity();
}

/// Bundled-JSON repository with simulated latency + a debug failure switch.
/// Activity is a bundled, seeded file of exactly 1,000 items
/// (generated deterministically — see tool/generate_activity.py).
class JsonBankingRepository implements BankingRepository {
  JsonBankingRepository({
    DebugConfig? debug,
    Duration delay = const Duration(milliseconds: 900),
  }) : _debug = debug ?? DebugConfig(),
       _delay = delay;

  final DebugConfig _debug;
  final Duration _delay;

  Future<void> _simulate() async {
    await Future<void>.delayed(_delay);
    if (_debug.simulateRepositoryFailure) {
      throw BankingException(
        'We could not load your account. Check your connection and try again.',
      );
    }
  }

  @override
  Future<Customer> loadCustomer() async {
    await _simulate();
    final raw = await rootBundle.loadString('assets/data/customer.json');
    return Customer.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  @override
  Future<PaymentCard> loadCard() async {
    await _simulate();
    final raw = await rootBundle.loadString('assets/data/card.json');
    final card = PaymentCard.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    return _debug.cardNotEligible
        ? card.copyWith(eligibleForWallet: false)
        : card;
  }

  @override
  Future<List<ActivityItem>> loadActivity() async {
    await _simulate();
    if (_debug.emptyActivity) return const [];
    final raw = await rootBundle.loadString('assets/data/activity.json');
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => ActivityItem.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
  }

  @override
  Future<DashboardData> loadDashboard() async {
    // One simulated round-trip for the whole dashboard payload.
    await _simulate();
    final results = await Future.wait<dynamic>([
      rootBundle.loadString('assets/data/customer.json'),
      rootBundle.loadString('assets/data/card.json'),
      _debug.emptyActivity
          ? Future<String>.value('[]')
          : rootBundle.loadString('assets/data/activity.json'),
    ]);
    final customer = Customer.fromJson(
      jsonDecode(results[0] as String) as Map<String, dynamic>,
    );
    var card = PaymentCard.fromJson(
      jsonDecode(results[1] as String) as Map<String, dynamic>,
    );
    if (_debug.cardNotEligible) card = card.copyWith(eligibleForWallet: false);
    final activity = (jsonDecode(results[2] as String) as List<dynamic>)
        .map((e) => ActivityItem.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
    return DashboardData(customer: customer, card: card, activity: activity);
  }
}

/// In-memory fake for widget/unit tests. No asset or plugin access.
class FakeBankingRepository implements BankingRepository {
  FakeBankingRepository({
    this.shouldFail = false,
    this.emptyActivity = false,
    this.cardNotEligible = false,
    int activityCount = 3,
  }) : _activityCount = activityCount;

  final bool shouldFail;
  final bool emptyActivity;
  final bool cardNotEligible;
  final int _activityCount;

  Customer get _customer => const Customer(
    id: 'cust-001',
    fullName: 'Tinashe Moyo',
    firstName: 'Tinashe',
    email: 'tinashe.moyo@example.com',
    phone: '+263 71 234 5678',
    country: 'Zimbabwe',
    city: 'Harare',
    balance: 2486.35,
    currency: 'USD',
    accountNumberMasked: '•••• 4821',
  );

  PaymentCard get _card => PaymentCard(
    id: 'card-001',
    brand: 'Visa',
    holderName: 'TINASHE MOYO',
    last4: '4242',
    expiryMonth: 9,
    expiryYear: 2028,
    status: 'active',
    eligibleForWallet: !cardNotEligible,
    pan: '4242 4242 4242 4242',
    cvv: '123',
  );

  @override
  Future<DashboardData> loadDashboard() async {
    await Future<void>.delayed(const Duration(milliseconds: 10));
    if (shouldFail) throw BankingException('Simulated failure');
    return DashboardData(
      customer: _customer,
      card: _card,
      activity: emptyActivity ? const [] : await loadActivity(),
    );
  }

  @override
  Future<Customer> loadCustomer() async => _customer;

  @override
  Future<PaymentCard> loadCard() async => _card;

  @override
  Future<List<ActivityItem>> loadActivity() async {
    if (emptyActivity) return const [];
    return List.generate(
      _activityCount,
      (i) => ActivityItem(
        id: 'act-${i + 1}',
        merchant: i == 0 ? 'Shoprite Harare' : 'Merchant ${i + 1}',
        note: 'Card purchase',
        amount: i == 0 ? -42.5 : -10.0 * (i + 1),
        currency: 'USD',
        date: DateTime(2026, 12, 12 - i),
      ),
    );
  }
}
