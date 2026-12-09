import 'package:flutter/material.dart';
import 'package:ecoswap_mobile/config/eco_colors.dart';
import 'package:ecoswap_mobile/screens/main_shell.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller =
        AnimationController(
            vsync: this,
            duration: const Duration(milliseconds: 2400),
          )
          ..forward().then((_) {
            if (!mounted) return;
            Navigator.of(context).pushReplacement(
              PageRouteBuilder<void>(
                transitionDuration: const Duration(milliseconds: 400),
                pageBuilder: (_, _, _) => const MainShell(),
                transitionsBuilder: (_, animation, _, child) =>
                    FadeTransition(opacity: animation, child: child),
              ),
            );
          });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: EcoColors.cream,
      body: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final value = _controller.value;
          final logoProgress = const Interval(
            0,
            0.42,
            curve: Curves.easeOutBack,
          ).transform(value);
          final logoOpacity = const Interval(
            0,
            0.24,
            curve: Curves.easeOut,
          ).transform(value);
          final taglineProgress = const Interval(
            0.32,
            0.62,
            curve: Curves.easeOutCubic,
          ).transform(value);
          final loaderProgress = const Interval(
            0.42,
            0.94,
            curve: Curves.easeInOut,
          ).transform(value);
          final contentOpacity =
              1 -
              const Interval(0.92, 1, curve: Curves.easeIn).transform(value);

          return Opacity(
            opacity: contentOpacity,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Opacity(
                    opacity: logoOpacity,
                    child: Transform.scale(
                      scale: 0.72 + logoProgress * 0.28,
                      child: Image.asset(
                        'assets/logo-ecoswap.png',
                        height: 82,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Opacity(
                    opacity: taglineProgress,
                    child: Transform.translate(
                      offset: Offset(0, (1 - taglineProgress) * 8),
                      child: const Text(
                        'Barang lama, cerita baru.',
                        style: TextStyle(color: EcoColors.navy, fontSize: 15),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    width: 24 + loaderProgress * 30,
                    height: 4,
                    decoration: BoxDecoration(
                      color: EcoColors.lime,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
