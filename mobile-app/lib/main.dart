import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'presentation/providers/app_providers.dart';
import 'presentation/screens/auth/login_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: FieldSalesApp()));
}

class FieldSalesApp extends ConsumerStatefulWidget {
  const FieldSalesApp({super.key});

  @override
  ConsumerState<FieldSalesApp> createState() => _FieldSalesAppState();
}

class _FieldSalesAppState extends ConsumerState<FieldSalesApp> {
  @override
  void initState() {
    super.initState();
    ref.read(syncEngineProvider).startAutoSyncListener();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Field Sales Offline App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0F766E)),
        useMaterial3: true,
      ),
      home: const LoginScreen(),
    );
  }
}
