/// Result of a temporary KPay access request against the hotspot gateway.
enum KpayRequestStatus {
  idle,
  requesting,
  active,
  cooldown,
  error,
}

class KpayAccessState {
  const KpayAccessState({
    this.status = KpayRequestStatus.idle,
    this.remaining = Duration.zero,
    this.errorMessage,
  });

  final KpayRequestStatus status;
  final Duration remaining;
  final String? errorMessage;

  bool get isActive => status == KpayRequestStatus.active && remaining > Duration.zero;

  String get countdownLabel {
    final totalSeconds = remaining.inSeconds.clamp(0, 9999);
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  KpayAccessState copyWith({
    KpayRequestStatus? status,
    Duration? remaining,
    String? errorMessage,
    bool clearError = false,
  }) {
    return KpayAccessState(
      status: status ?? this.status,
      remaining: remaining ?? this.remaining,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

/// Thrown when the gateway rejects a request due to cooldown.
class CooldownException implements Exception {
  const CooldownException([
    this.message =
        'You are in Cooldown period. Please wait before trying again.',
  ]);

  final String message;

  @override
  String toString() => message;
}
