import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

/// Prominent "Make my CV best" card shown as soon as a CV is uploaded or
/// analysed. One tap rebuilds the existing CV in ATS format, fixes what
/// is safe to fix automatically, and lists what still needs the user.
class MakeBestCard extends StatelessWidget {
  const MakeBestCard({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final dark = AppTheme.isDark(context);
    return Card(
      color: dark ? const Color(0xFF0C3333) : const Color(0xFFE0F2F1),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: dark ? AppTheme.tealBright : AppTheme.teal,
          width: 1.6,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Icons.auto_fix_high,
                  size: 22,
                  color: dark ? AppTheme.tealBright : AppTheme.teal,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Want the best version of this CV?',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Rebuilds your CV in ATS format, fixes what it safely can '
              '(headings, summary, skills, bullets), and shows what still '
              'needs you. Nothing is invented.',
              style: TextStyle(color: AppTheme.secondaryOf(context)),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: onPressed,
              icon: const Icon(Icons.auto_fix_high, size: 18),
              label: const Text('Make my CV best'),
            ),
          ],
        ),
      ),
    );
  }
}
