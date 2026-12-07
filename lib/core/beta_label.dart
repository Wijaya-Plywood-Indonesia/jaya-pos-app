import 'package:flutter/material.dart';

import 'theme.dart';

/// Penanda versi uji coba, tampil di bagian bawah layar aktivasi dan login.
class BetaLabel extends StatelessWidget {
  const BetaLabel({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFFD7263D),
                borderRadius: BorderRadius.circular(999),
              ),
              child: const Text(
                'BETA',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'Versi uji coba (Beta Test)',
              style: TextStyle(color: AppColors.muted(context), fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
