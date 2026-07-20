import 'package:flutter/material.dart';
import 'package:hotspot_app/providers/kpay_access_provider.dart';
import 'package:hotspot_app/providers/wifi_provider.dart';
import 'package:hotspot_app/screens/home_screen.dart';
import 'package:provider/provider.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const HotspotApp());
}

class HotspotApp extends StatelessWidget {
  const HotspotApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => WifiProvider()),
        ChangeNotifierProvider(create: (_) => KpayAccessProvider()),
      ],
      child: MaterialApp(
        title: 'ISP Hotspot',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF0F6E56),
            brightness: Brightness.light,
          ),
          appBarTheme: const AppBarTheme(scrolledUnderElevation: 0),
        ),
        home: const HomeScreen(),
      ),
    );
  }
}
