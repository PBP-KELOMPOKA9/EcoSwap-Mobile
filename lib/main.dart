import 'package:flutter/material.dart';

import 'package:google_fonts/google_fonts.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:ecoswap_mobile/screens/login.dart';
import 'package:ecoswap_mobile/screens/splash_screen.dart';

// fungsi main: titik awal pertama kali aplikasi dijalankan
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final request = CookieRequest();
  await request.init();
  if (request.loggedIn) {
    LoginPage.currentUsername =
        request.local.getString('ecoswap_username') ?? '';
  }
  runApp(MyApp(request: request));
}

class MyApp extends StatelessWidget {
  final CookieRequest? request;

  const MyApp({super.key, this.request});

  @override
  Widget build(BuildContext context) {
    // bungkus pakai provider biar sesi login cookierequest bisa dipake di seluruh halaman
    return Provider<CookieRequest>(
      create: (_) => request ?? CookieRequest(),
      child: MaterialApp(
        title: 'EcoSwap Mobile',
        // atur tema warna dan font aplikasi (Plus Jakarta Sans)
        theme: ThemeData(
          useMaterial3: true,
          fontFamily: GoogleFonts.plusJakartaSans().fontFamily,
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF00804C), // hijau ecoswap
            primary: const Color(0xFF00804C),
            secondary: const Color(0xFF001F3F), // navy
          ),
          scaffoldBackgroundColor: const Color(0xFFF5F6EC), // background krem
        ),
        // halaman pembuka sebelum masuk ke aplikasi
        home: const SplashScreen(),
      ),
    );
  }
}
