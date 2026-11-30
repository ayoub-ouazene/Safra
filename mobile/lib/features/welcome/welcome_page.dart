import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_typography.dart';

class WelcomePage extends StatefulWidget {
  const WelcomePage({super.key});

  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<AlignmentGeometry> _logoAlignment;
  bool _showWelcomeContent = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _logoAlignment =
        Tween<AlignmentGeometry>(
          begin: Alignment.center,
          end: Alignment.topLeft,
        ).animate(
          CurvedAnimation(parent: _controller, curve: Curves.easeInOutCubic),
        );

    Future<void>.delayed(const Duration(seconds: 1), () {
      if (!mounted) return;
      setState(() => _showWelcomeContent = true);
      _controller.forward();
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
      body: Stack(
        children: [
          Positioned.fill(
            child: Align(
              alignment: const Alignment(0, -0.15),
              child: Opacity(
                opacity: 0.08,
                child: ColorFiltered(
                  colorFilter: const ColorFilter.matrix([
                    0.40945,
                    0.5364,
                    0.05415,
                    0,
                    0,
                    0.15945,
                    0.7864,
                    0.05415,
                    0,
                    0,
                    0.15945,
                    0.5364,
                    0.30415,
                    0,
                    0,
                    0,
                    0,
                    0,
                    1,
                    0,
                  ]),
                  child: Image.asset(
                    'assets/branding/centered_brand.png',
                    width: 360,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
          ),
          AnimatedBuilder(
            animation: _logoAlignment,
            builder: (context, child) {
              return Align(
                alignment: _logoAlignment.value,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: Image.asset(
                      'assets/branding/centered_brand.png',
                      key: ValueKey(_showWelcomeContent),
                      height: _showWelcomeContent ? 38 : 118,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              );
            },
          ),
          AnimatedOpacity(
            opacity: _showWelcomeContent ? 1 : 0,
            duration: const Duration(milliseconds: 450),
            child: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 88, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'ALGERIAN DOMESTIC TRAVEL',
                      style: TextStyle(
                        color: SafraColors.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 48),
                    const Text(
                      'Safra · سفرة',
                      style: SafraTypography.pageTitle,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Discover Algeria with trusted local agencies.',
                      style: TextStyle(
                        color: SafraColors.primary,
                        fontSize: 18,
                        height: 1.25,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'The free platform connecting travelers with verified domestic trip organizers across all 58 wilayas.',
                      style: SafraTypography.body,
                    ),
                    const SizedBox(height: 24),
                    const _WelcomeBullet(
                      'Organized excursions, treks & Sahara camping',
                    ),
                    const SizedBox(height: 8),
                    const _WelcomeBullet(
                      'Direct registration requests & clear approvals',
                    ),
                    const SizedBox(height: 8),
                    const _WelcomeBullet(
                      'No payment gateway required on platform',
                    ),
                    const SizedBox(height: 32),
                    ElevatedButton(
                      onPressed: () => context.push('/auth/login/traveler'),
                      child: const Text('Get Started as Traveler'),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: () => context.push('/auth/login/agency'),
                      child: const Text('Register as Travel Agency'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WelcomeBullet extends StatelessWidget {
  const _WelcomeBullet(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('✓  ', style: TextStyle(fontWeight: FontWeight.w700)),
        Expanded(child: Text(text, style: SafraTypography.secondary)),
      ],
    );
  }
}
