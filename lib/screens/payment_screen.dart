import 'package:flutter/material.dart';
import 'package:hotspot_app/config/app_config.dart';
import 'package:hotspot_app/widgets/account_info_tile.dart';
import 'package:hotspot_app/widgets/qr_code_display.dart';

class PaymentScreen extends StatelessWidget {
  const PaymentScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
      children: [
        Text(
          'Payment Gateway',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
        const SizedBox(height: 4),
        Text(
          'Scan a QR code or copy the account number, then transfer via KBZPay or WavePay.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF7E8),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE8C47A)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.info_outline, color: Color(0xFF9A6700)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  AppConfig.paymentInstruction,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: const Color(0xFF7A5200),
                        height: 1.35,
                      ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        LayoutBuilder(
          builder: (context, constraints) {
            final sideBySide = constraints.maxWidth >= 360;
            final kbz = QrCodeDisplay(
              title: 'KBZPay',
              assetPath: AppConfig.kbzPayQrAsset,
              fallbackData: AppConfig.kbzPayAccountNumber,
            );
            final wave = QrCodeDisplay(
              title: 'WavePay',
              assetPath: AppConfig.wavePayQrAsset,
              fallbackData: AppConfig.wavePayAccountNumber,
            );
            if (sideBySide) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: kbz),
                  const SizedBox(width: 12),
                  Expanded(child: wave),
                ],
              );
            }
            return Column(
              children: [
                kbz,
                const SizedBox(height: 20),
                wave,
              ],
            );
          },
        ),
        const SizedBox(height: 28),
        AccountInfoTile(
          label: 'KBZPay',
          accountName: AppConfig.ispAccountName,
          accountNumber: AppConfig.kbzPayAccountNumber,
        ),
        const SizedBox(height: 12),
        AccountInfoTile(
          label: 'WavePay',
          accountName: AppConfig.ispAccountName,
          accountNumber: AppConfig.wavePayAccountNumber,
        ),
      ],
    );
  }
}
