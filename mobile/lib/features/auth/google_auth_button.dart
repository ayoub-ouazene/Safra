import 'package:flutter/material.dart';

import '../../l10n/localized_text.dart';

class GoogleAuthButton extends StatelessWidget {
  const GoogleAuthButton({
    super.key,
    required this.onPressed,
    this.loading = false,
  });

  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    const border = Color(0xFF747775);
    const foreground = Color(0xFF1F1F1F);
    return OutlinedButton(
      onPressed: loading ? null : onPressed,
      style: OutlinedButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: foreground,
        disabledForegroundColor: foreground.withValues(alpha: 0.45),
        side: const BorderSide(color: border),
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(horizontal: 12),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (loading)
            const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else ...[
            const Align(
              alignment: AlignmentDirectional.centerStart,
              child: Image(
                image: AssetImage('assets/branding/google_g.png'),
                width: 20,
                height: 20,
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 28),
              child: LocalizedText(
                'Continue with Google',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  height: 20 / 14,
                  fontWeight: FontWeight.w500,
                  color: foreground,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
