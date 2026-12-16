import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/banking_repository.dart';
import '../data/models.dart';

enum IdentityStatus { notStarted, inProgress, verified, failed }

enum WalletStatus { notAdded, adding, added, failed, notEligible }

enum DashboardPhase { loading, ready, error }

/// App-level state: dashboard data + remembered preferences + flow results.
/// Persisted: hide-balance, theme override, identity & wallet status.
class AppState extends ChangeNotifier {
  AppState({required BankingRepository repository, SharedPreferences? prefs})
    : _repository = repository,
      _prefs = prefs;

  final BankingRepository _repository;
  SharedPreferences? _prefs;

  static const _kHideBalance = 'hide_balance';
  static const _kThemeMode = 'theme_mode';
  static const _kIdentity = 'identity_status';
  static const _kWallet = 'wallet_status';

  DashboardPhase phase = DashboardPhase.loading;
  DashboardData? data;
  String? errorMessage;

  bool hideBalance = false;
  ThemeMode themeMode = ThemeMode.system;
  IdentityStatus identityStatus = IdentityStatus.notStarted;
  WalletStatus walletStatus = WalletStatus.notAdded;

  Customer? get customer => data?.customer;
  PaymentCard? get card => data?.card;
  List<ActivityItem> get activity => data?.activity ?? const [];

  bool get isWalletEligible => card?.eligibleForWallet ?? true;
  bool get isInWallet => walletStatus == WalletStatus.added;

  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
    final p = _prefs!;
    hideBalance = p.getBool(_kHideBalance) ?? false;
    themeMode = switch (p.getString(_kThemeMode)) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    identityStatus = IdentityStatus.values.firstWhere(
      (e) => e.name == p.getString(_kIdentity),
      orElse: () => IdentityStatus.notStarted,
    );
    walletStatus = WalletStatus.values.firstWhere(
      (e) => e.name == p.getString(_kWallet),
      orElse: () => WalletStatus.notAdded,
    );
    notifyListeners();
    await load();
  }

  Future<void> load() async {
    phase = DashboardPhase.loading;
    errorMessage = null;
    notifyListeners();
    try {
      data = await _repository.loadDashboard();
      // A not-eligible card (incl. debug switch) is reflected immediately.
      if (data != null &&
          !data!.card.eligibleForWallet &&
          walletStatus != WalletStatus.added) {
        walletStatus = WalletStatus.notEligible;
      }
      phase = DashboardPhase.ready;
    } on BankingException catch (e) {
      phase = DashboardPhase.error;
      errorMessage = e.message;
    } catch (_) {
      phase = DashboardPhase.error;
      errorMessage = 'Something went wrong. Please try again.';
    }
    notifyListeners();
  }

  /// Pull-to-refresh: keep existing data visible on failure.
  Future<void> refresh() async {
    try {
      final fresh = await _repository.loadDashboard();
      data = fresh;
      if (!fresh.card.eligibleForWallet && walletStatus != WalletStatus.added) {
        walletStatus = WalletStatus.notEligible;
        await _prefs?.setString(_kWallet, walletStatus.name);
      }
      phase = DashboardPhase.ready;
      errorMessage = null;
    } on BankingException catch (e) {
      errorMessage = e.message;
    }
    notifyListeners();
  }

  Future<void> setHideBalance(bool value) async {
    hideBalance = value;
    notifyListeners();
    await _prefs?.setBool(_kHideBalance, value);
  }

  Future<void> toggleHideBalance() => setHideBalance(!hideBalance);

  Future<void> setThemeMode(ThemeMode mode) async {
    themeMode = mode;
    notifyListeners();
    await _prefs?.setString(_kThemeMode, mode.name);
  }

  Future<void> setIdentityStatus(IdentityStatus status) async {
    identityStatus = status;
    notifyListeners();
    await _prefs?.setString(_kIdentity, status.name);
  }

  Future<void> setWalletStatus(WalletStatus status) async {
    walletStatus = status;
    notifyListeners();
    await _prefs?.setString(_kWallet, status.name);
  }

  /// Test/debug helper: clear flow results back to first-run.
  Future<void> resetFlowStatuses() async {
    await setIdentityStatus(IdentityStatus.notStarted);
    await setWalletStatus(
      (card?.eligibleForWallet ?? true)
          ? WalletStatus.notAdded
          : WalletStatus.notEligible,
    );
  }
}
