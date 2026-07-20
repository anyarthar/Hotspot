import 'package:flutter/material.dart';
import 'package:hotspot_app/models/wifi_connection_state.dart';

class ConnectionStatusBanner extends StatelessWidget {
  const ConnectionStatusBanner({super.key, required this.state});

  final WifiConnectionState state;

  Color _color(BuildContext context) {
    switch (state.status) {
      case WifiStatus.connected:
        return const Color(0xFF1B7F4E);
      case WifiStatus.connecting:
        return const Color(0xFFB7791F);
      case WifiStatus.failed:
      case WifiStatus.unavailable:
        return const Color(0xFFB42318);
      case WifiStatus.disconnected:
        return const Color(0xFF475467);
    }
  }

  IconData get _icon {
    switch (state.status) {
      case WifiStatus.connected:
        return Icons.wifi;
      case WifiStatus.connecting:
        return Icons.wifi_find;
      case WifiStatus.failed:
      case WifiStatus.unavailable:
        return Icons.wifi_off;
      case WifiStatus.disconnected:
        return Icons.wifi_off;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _color(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(_icon, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  state.label,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: color,
                        fontWeight: FontWeight.w700,
                      ),
                ),
                if (state.message != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    state.message!,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: color.withValues(alpha: 0.9),
                        ),
                  ),
                ],
              ],
            ),
          ),
          if (state.status == WifiStatus.connecting)
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: color,
              ),
            ),
        ],
      ),
    );
  }
}
