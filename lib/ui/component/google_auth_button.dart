import 'package:flutter/material.dart';
import 'package:Thinkpay/core/constant/app_colors.dart';

class GoogleAuthButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isPrimary;
  final VoidCallback onPressed;

  const GoogleAuthButton({
    super.key,
    required this.label,
    this.icon = Icons.g_mobiledata_rounded,
    this.isPrimary = false,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final tc = ThemeColors.of(context);
    return SizedBox(
      width: double.infinity,
      height: 60,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: isPrimary ? tc.intelligenceAccent : tc.surface,
          foregroundColor: isPrimary ? Colors.white : tc.text100,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: isPrimary ? BorderSide.none : BorderSide(color: tc.border),
          ),
          elevation: 0,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 26, color: isPrimary ? Colors.white : tc.text100),
            const SizedBox(width: 12),
            Text(
              label,
              style: AppTypography.bodyMd.copyWith(
                fontWeight: FontWeight.w700,
                color: isPrimary ? Colors.white : tc.text100,
                letterSpacing: 0.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
