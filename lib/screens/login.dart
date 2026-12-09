import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:ecoswap_mobile/screens/main_shell.dart';
import 'package:ecoswap_mobile/screens/register.dart';
import 'package:ecoswap_mobile/config/api_config.dart';
import 'package:ecoswap_mobile/services/chat_service.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  static String currentUsername = '';

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  // buat nampung ketikan username & password
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  // true = password disensor bintang, false = kebuka
  bool _obscurePassword = true;

  @override
  Widget build(BuildContext context) {
    // buat ngurus sesi login dan cookies ke django
    final request = context.watch<CookieRequest>();

    return Scaffold(
      backgroundColor: const Color(0xFFF5F6EC),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - 32,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // bagian atas & form login
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // tombol kembali di pojok kiri atas
                        IconButton(
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          icon: const Icon(
                            Icons.arrow_back_ios_new_rounded,
                            size: 20,
                            color: Color(0xFF001F3F),
                          ),
                          onPressed: () {
                            if (Navigator.canPop(context)) {
                              Navigator.pop(context);
                            } else {
                              Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const MainShell(),
                                ),
                              );
                            }
                          },
                        ),
                        const SizedBox(height: 20),

                        // logo resmi ecoswap
                        Image.asset(
                          'assets/logo-ecoswap.png',
                          height: 44,
                          fit: BoxFit.contain,
                        ),
                        const SizedBox(height: 24),

                        const Text(
                          'SELAMAT DATANG KEMBALI',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.0,
                            color: Color(0xFF00804C),
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Masuk ke EcoSwap.',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF001F3F),
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Lanjutkan cerita baik di sekitarmu.',
                          style: TextStyle(fontSize: 14, color: Colors.black54),
                        ),
                        const SizedBox(height: 28),

                        // label & kolom ketik username
                        const Text(
                          'Username atau email',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF001F3F),
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _usernameController,
                          decoration: InputDecoration(
                            hintText: 'Masukkan username',
                            hintStyle: const TextStyle(
                              fontSize: 14,
                              color: Colors.grey,
                            ),
                            filled: true,
                            fillColor: Colors.white,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 15,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(
                                color: Colors.grey.shade300,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                color: Color(0xFF00804C),
                                width: 1.5,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),

                        // label & kolom ketik password + tombol intip mata
                        const Text(
                          'Kata sandi',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF001F3F),
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          decoration: InputDecoration(
                            hintText: 'Minimal 8 karakter',
                            hintStyle: const TextStyle(
                              fontSize: 14,
                              color: Colors.grey,
                            ),
                            filled: true,
                            fillColor: Colors.white,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 15,
                            ),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                color: Colors.grey,
                              ),
                              onPressed: () {
                                // klik buat buka/tutup sensor password
                                setState(() {
                                  _obscurePassword = !_obscurePassword;
                                });
                              },
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(
                                color: Colors.grey.shade300,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                color: Color(0xFF00804C),
                                width: 1.5,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 28),

                        // tombol masuk hijau
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF00804C),
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(30),
                              ),
                            ),
                            onPressed: () async {
                              String username = _usernameController.text.trim();
                              String password = _passwordController.text;

                              // cek dulu biar username & password ga kosong
                              if (username.isEmpty || password.isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Username dan kata sandi wajib diisi!',
                                    ),
                                    backgroundColor: Colors.red,
                                  ),
                                );
                                return;
                              }

                              try {
                                // Ambil token CSRF jika endpoint tersedia di server
                                try {
                                  final csrfResponse = await request.get(
                                    ApiConfig.url('/auth/csrf/'),
                                  );
                                  final csrfToken = csrfResponse['csrfToken'];
                                  if (csrfToken != null) {
                                    request.headers['X-CSRFToken'] = csrfToken;
                                  }
                                } catch (_) {
                                  // lanjut login langsung jika endpoint csrf belum ada di server
                                }

                                // kirim data login ke backend django
                                final response = await request.login(
                                  ApiConfig.url('/auth/login/'),
                                  {'username': username, 'password': password},
                                );

                                // kalau berhasil login
                                if (request.loggedIn) {
                                  String message =
                                      response['message'] ??
                                      "Selamat datang kembali!";
                                  String uname =
                                      response['username'] ?? username;
                                  LoginPage.currentUsername = uname;
                                  await request.local.setString(
                                    'ecoswap_username',
                                    uname,
                                  );
                                  await request.local.setString(
                                    'cookies',
                                    jsonEncode(request.cookies),
                                  );

                                  // Minta token khusus untuk mengakses API chat
                                  String pesanChat = '';

                                  try {
                                    await ChatService.ambilToken(
                                      username,
                                      password,
                                    );
                                    debugPrint('TOKEN CHAT BERHASIL DIPEROLEH');
                                  } catch (e) {
                                    // Login utama tetap berhasil meskipun token chat gagal diperoleh
                                    debugPrint('GAGAL MENGAMBIL TOKEN CHAT');
                                    pesanChat =
                                        ' Namun, fitur chat sementara belum dapat digunakan. $e';
                                  }

                                  if (context.mounted) {
                                    // langsung pindah ke halaman beranda utama
                                    Navigator.pushReplacement(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => const MainShell(),
                                      ),
                                    );
                                    // munculin notifikasi di bawah layar
                                    ScaffoldMessenger.of(context)
                                      ..hideCurrentSnackBar()
                                      ..showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            "$message Selamat datang, $uname.$pesanChat",
                                          ),
                                        ),
                                      );
                                  }
                                } else {
                                  // kalau password salah, munculin popup gagal
                                  if (context.mounted) {
                                    showDialog(
                                      context: context,
                                      builder: (context) => AlertDialog(
                                        title: const Text('Gagal Masuk'),
                                        content: Text(
                                          response['message'] ??
                                              'Username atau password salah!',
                                        ),
                                        actions: [
                                          TextButton(
                                            child: const Text('OK'),
                                            onPressed: () =>
                                                Navigator.pop(context),
                                          ),
                                        ],
                                      ),
                                    );
                                  }
                                }
                              } catch (e) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context)
                                    ..hideCurrentSnackBar()
                                    ..showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Login gagal: ${e.toString().replaceFirst('Exception: ', '')}',
                                        ),
                                        backgroundColor: Colors.red,
                                      ),
                                    );
                                }
                              }
                            },
                            child: const Text(
                              'Masuk',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),

                        // klik ini kalau belum punya akun (pindah ke register)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text(
                              'Belum punya akun? ',
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.black54,
                              ),
                            ),
                            GestureDetector(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => const RegisterPage(),
                                  ),
                                );
                              },
                              child: const Text(
                                'Daftar',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Color(0xFF00804C),
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),

                    Padding(
                      padding: const EdgeInsets.only(top: 28, bottom: 8),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE7F0DC),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Row(
                          children: [
                            Icon(
                              Icons.eco_rounded,
                              color: Color(0xFF00804C),
                              size: 22,
                            ),
                            SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Berbagi, donasi, dan jual-beli barang bekas kampus dengan mudah.',
                                style: TextStyle(
                                  fontSize: 12,
                                  height: 1.4,
                                  color: Color(0xFF001F3F),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
