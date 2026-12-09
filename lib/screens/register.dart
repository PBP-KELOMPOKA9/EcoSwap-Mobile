import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:ecoswap_mobile/config/api_config.dart';
import 'package:ecoswap_mobile/config/eco_colors.dart';
import 'package:ecoswap_mobile/screens/login.dart';

// halaman daftar akun, tersambung ke endpoint /auth/register/ di django
class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _konfirmasi = TextEditingController();
  bool _sembunyi = true;
  bool _mengirim = false;

  @override
  void dispose() {
    _username.dispose();
    _email.dispose();
    _password.dispose();
    _konfirmasi.dispose();
    super.dispose();
  }

  void _keLogin() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
    );
  }

  Future<void> _daftar() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _mengirim = true);
    final request = context.read<CookieRequest>();
    try {
      final res = await request.postJson(
        ApiConfig.url('/auth/register/'),
        jsonEncode({
          'username': _username.text.trim(),
          'email': _email.text.trim(),
          'password': _password.text,
          'password_confirm': _konfirmasi.text,
        }),
      );
      if (!mounted) return;
      if (res['status'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(res['message'] ?? 'Akun berhasil dibuat! Silakan masuk.'),
          backgroundColor: EcoColors.green,
        ));
        _keLogin();
      } else {
        _gagal(res['message'] ?? 'Pendaftaran gagal');
      }
    } catch (e) {
      _gagal('Tidak bisa terhubung ke server. Coba lagi sebentar.');
    } finally {
      if (mounted) setState(() => _mengirim = false);
    }
  }

  void _gagal(String pesan) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(pesan), backgroundColor: Colors.red));
  }

  InputDecoration _dekor(String hint, {Widget? suffix}) => InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(fontSize: 14, color: Colors.grey),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        suffixIcon: suffix,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: EcoColors.green, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Colors.red),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Colors.red, width: 1.5),
        ),
      );

  Widget _label(String teks) => Padding(
        padding: const EdgeInsets.only(bottom: 8, top: 16),
        child: Text(teks,
            style: const TextStyle(
                fontSize: 13, fontWeight: FontWeight.bold, color: EcoColors.navy)),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: EcoColors.cream,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconButton(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  icon: const Icon(Icons.arrow_back_ios_new_rounded,
                      size: 20, color: EcoColors.navy),
                  onPressed: () => Navigator.maybePop(context),
                ),
                const SizedBox(height: 20),
                Image.asset('assets/logo-ecoswap.png', height: 44, fit: BoxFit.contain),
                const SizedBox(height: 24),
                const Text('GABUNG KOMUNITAS',
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.0,
                        color: EcoColors.green)),
                const SizedBox(height: 6),
                const Text('Buat akun EcoSwap.',
                    style: TextStyle(
                        fontSize: 28, fontWeight: FontWeight.w900, color: EcoColors.navy)),
                const SizedBox(height: 6),
                const Text('Mulai berbagi barang dengan teman di sekitarmu.',
                    style: TextStyle(fontSize: 14, color: Colors.black54)),
                const SizedBox(height: 8),

                _label('Username'),
                TextFormField(
                  controller: _username,
                  decoration: _dekor('Contoh: najwa_s'),
                  validator: (v) {
                    final t = (v ?? '').trim();
                    if (t.isEmpty) return 'Username wajib diisi';
                    if (!RegExp(r'^[\w.@+-]+$').hasMatch(t)) {
                      return 'Hanya huruf, angka, dan . _ - tanpa spasi';
                    }
                    return null;
                  },
                ),

                _label('Email'),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: _dekor('nama@ui.ac.id'),
                  validator: (v) {
                    final t = (v ?? '').trim();
                    if (t.isEmpty) return 'Email wajib diisi';
                    return t.contains('@') && t.contains('.') ? null : 'Format email tidak valid';
                  },
                ),

                _label('Kata sandi'),
                TextFormField(
                  controller: _password,
                  obscureText: _sembunyi,
                  decoration: _dekor(
                    'Minimal 8 karakter, campur huruf & angka',
                    suffix: IconButton(
                      icon: Icon(
                        _sembunyi ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                        color: Colors.grey,
                      ),
                      onPressed: () => setState(() => _sembunyi = !_sembunyi),
                    ),
                  ),
                  validator: (v) {
                    final t = v ?? '';
                    if (t.length < 8) return 'Minimal 8 karakter';
                    if (!RegExp(r'[A-Za-z]').hasMatch(t) || !RegExp(r'\d').hasMatch(t)) {
                      return 'Gunakan kombinasi huruf dan angka';
                    }
                    return null;
                  },
                ),

                _label('Konfirmasi kata sandi'),
                TextFormField(
                  controller: _konfirmasi,
                  obscureText: _sembunyi,
                  decoration: _dekor('Ketik ulang kata sandi'),
                  validator: (v) => v == _password.text ? null : 'Kata sandi tidak cocok',
                ),
                const SizedBox(height: 28),

                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: EcoColors.green,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: const StadiumBorder(),
                    ),
                    onPressed: _mengirim ? null : _daftar,
                    child: _mengirim
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                                strokeWidth: 2.5, color: Colors.white),
                          )
                        : const Text('Daftar Sekarang',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('Sudah punya akun? ', style: TextStyle(color: Colors.black54)),
                    GestureDetector(
                      onTap: _keLogin,
                      child: const Text('Masuk di sini',
                          style: TextStyle(
                              color: EcoColors.green, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}