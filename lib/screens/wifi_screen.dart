import 'package:flutter/material.dart';
import 'package:hotspot_app/config/app_config.dart';
import 'package:hotspot_app/models/kpay_access_state.dart';
import 'package:hotspot_app/models/wifi_connection_state.dart';
import 'package:hotspot_app/providers/kpay_access_provider.dart';
import 'package:hotspot_app/providers/wifi_provider.dart';
import 'package:hotspot_app/widgets/connection_status_banner.dart';
import 'package:hotspot_app/widgets/countdown_timer.dart';
import 'package:provider/provider.dart';

class WifiScreen extends StatefulWidget {
  const WifiScreen({super.key});

  @override
  State<WifiScreen> createState() => _WifiScreenState();
}

class _WifiScreenState extends State<WifiScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<WifiProvider>().initialize();
    });
  }

  Future<void> _onRequestKpay(BuildContext context) async {
    final provider = context.read<KpayAccessProvider>();
    await provider.requestAccess(method: 'POST');
    if (!context.mounted) return;

    final state = provider.state;
    if (state.status == KpayRequestStatus.cooldown) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Cooldown'),
          content: Text(
            state.errorMessage ??
                'You are in Cooldown period. Please wait before trying again.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                provider.clearError();
                Navigator.of(ctx).pop();
              },
              child: const Text('OK'),
            ),
          ],
        ),
      );
    } else if (state.status == KpayRequestStatus.error) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Request Failed'),
          content: Text(state.errorMessage ?? 'Unable to reach gateway'),
          actions: [
            TextButton(
              onPressed: () {
                provider.clearError();
                Navigator.of(ctx).pop();
              },
              child: const Text('OK'),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final wifi = context.watch<WifiProvider>();
    final kpay = context.watch<KpayAccessProvider>();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
      children: [
        Text(
          'Hidden Hotspot',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
        const SizedBox(height: 4),
        Text(
          'Connect to SSID "${AppConfig.hotspotSsid}" and open a short payment window.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
        const SizedBox(height: 20),
        ConnectionStatusBanner(state: wifi.state),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: wifi.isBusy ||
                        wifi.state.status == WifiStatus.connecting
                    ? null
                    : () => wifi.connect(),
                icon: const Icon(Icons.wifi_lock),
                label: const Text('Connect Hidden SSID'),
              ),
            ),
            const SizedBox(width: 12),
            OutlinedButton(
              onPressed: wifi.isBusy ? null : () => wifi.disconnect(),
              child: const Text('Disconnect'),
            ),
          ],
        ),
        const SizedBox(height: 28),
        CountdownTimer(
          label: kpay.state.isActive ? kpay.state.countdownLabel : '00:00',
          active: kpay.state.isActive,
        ),
        const SizedBox(height: 16),
        FilledButton.tonalIcon(
          onPressed: kpay.state.status == KpayRequestStatus.requesting ||
                  kpay.state.isActive
              ? null
              : () => _onRequestKpay(context),
          icon: kpay.state.status == KpayRequestStatus.requesting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.timer_outlined),
          label: Text(
            kpay.state.isActive
                ? 'Access Window Active'
                : 'Request 2-Min KPay Access',
          ),
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Calls ${AppConfig.kpayRequestUrl}. If the gateway is in a 1-hour or 5-hour cooldown, an error dialog is shown.',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
      ],
    );
  }
}
