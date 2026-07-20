import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:hotspot_app/models/kpay_access_state.dart';
import 'package:hotspot_app/services/kpay_access_service.dart';

/// Manages temporary KPay access requests and the on-screen countdown.
class KpayAccessProvider extends ChangeNotifier {
  KpayAccessProvider({KpayAccessService? service})
      : _service = service ?? KpayAccessService();

  final KpayAccessService _service;
  KpayAccessState _state = const KpayAccessState();
  Timer? _ticker;
  DateTime? _endsAt;

  KpayAccessState get state => _state;

  Future<void> requestAccess({String method = 'POST'}) async {
    if (_state.status == KpayRequestStatus.requesting || _state.isActive) {
      return;
    }

    _state = _state.copyWith(
      status: KpayRequestStatus.requesting,
      clearError: true,
    );
    notifyListeners();

    try {
      final duration = await _service.requestAccess(method: method);
      _endsAt = DateTime.now().add(duration);
      _state = KpayAccessState(
        status: KpayRequestStatus.active,
        remaining: duration,
      );
      _startTicker();
      notifyListeners();
    } on CooldownException catch (e) {
      _stopTicker();
      _state = KpayAccessState(
        status: KpayRequestStatus.cooldown,
        errorMessage: e.message,
      );
      notifyListeners();
    } catch (e) {
      _stopTicker();
      _state = KpayAccessState(
        status: KpayRequestStatus.error,
        errorMessage: e.toString(),
      );
      notifyListeners();
    }
  }

  void clearError() {
    if (_state.errorMessage == null) return;
    _state = _state.copyWith(
      status: _state.isActive
          ? KpayRequestStatus.active
          : KpayRequestStatus.idle,
      clearError: true,
    );
    notifyListeners();
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      final endsAt = _endsAt;
      if (endsAt == null) return;
      final remaining = endsAt.difference(DateTime.now());
      if (remaining <= Duration.zero) {
        _stopTicker();
        _state = const KpayAccessState(status: KpayRequestStatus.idle);
      } else {
        _state = _state.copyWith(
          status: KpayRequestStatus.active,
          remaining: remaining,
        );
      }
      notifyListeners();
    });
  }

  void _stopTicker() {
    _ticker?.cancel();
    _ticker = null;
    _endsAt = null;
  }

  @override
  void dispose() {
    _stopTicker();
    _service.dispose();
    super.dispose();
  }
}
