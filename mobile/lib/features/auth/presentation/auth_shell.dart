import 'package:flutter/material.dart';

import '../../../core/theme/safra_colors.dart';

class AuthShell extends StatelessWidget {
  const AuthShell({
    required this.child,
    this.title,
    this.padding = 20,
    super.key,
  });

  final Widget child;
  final String? title;
  final double padding;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: SafraColors.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        toolbarHeight: 64,
        leading: BackButton(color: SafraColors.ink),
        title: title == null
            ? null
            : Text(
                title!,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: SafraColors.ink,
                  fontWeight: FontWeight.w600,
                  fontSize: 20,
                ),
              ),
        centerTitle: true,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 20),
            child: Image.asset(
              'assets/branding/centered_brand.png',
              width: 44,
              height: 32,
              fit: BoxFit.contain,
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(padding, 12, padding, 32),
          child: child,
        ),
      ),
    );
  }
}

class AuthFieldLabel extends StatelessWidget {
  const AuthFieldLabel({required this.label, required this.child, super.key});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        child,
      ],
    );
  }
}
