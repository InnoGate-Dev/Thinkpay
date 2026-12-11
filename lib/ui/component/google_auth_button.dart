import 'package:flutter/material.dart';

class GoogleAuthButton extends StatelessWidget {
  final String label;
  final bool isPrimary;
  final VoidCallback onPressed;

  const GoogleAuthButton({
    super.key,
    required this.label,
    this.isPrimary = false,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 60,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: isPrimary ? const Color(0xFFE4631A) : Colors.white,
          foregroundColor: isPrimary ? Colors.white : const Color(0xFF16130F),
          shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(32),
            side: isPrimary
                ? BorderSide.none
                : const BorderSide(color: Color(0xFFE4E0D8)),
          ),
          elevation: 0,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset(
                    'lib/assets/images/Google_Favicon_2025.svg.webp',
                    width: 22,
                    height: 22,
                    semanticLabel: 'Google',
                    errorBuilder: (context, error, stackTrace) => const Icon(
                      Icons.account_circle_outlined,
                      size: 22,
                      color: Color(0xFF6E625A),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'FiraSans',
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: isPrimary
                            ? Colors.white
                            : const Color(0xFF16130F),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
