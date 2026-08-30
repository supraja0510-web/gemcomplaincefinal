import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class ScoreGauge extends StatelessWidget {
  final int score; // 0-100
  final double size;

  const ScoreGauge({super.key, required this.score, this.size = 110});

  Color get _color {
    if (score >= 80) return AppColors.verified;
    if (score >= 50) return AppColors.review;
    return AppColors.invalid;
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: score / 100),
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) => SizedBox(
              width: size,
              height: size,
              child: CircularProgressIndicator(
                value: value,
                strokeWidth: 9,
                backgroundColor: Colors.black.withOpacity(0.06),
                valueColor: AlwaysStoppedAnimation(_color),
                strokeCap: StrokeCap.round,
              ),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$score',
                style: TextStyle(fontSize: size * 0.28, fontWeight: FontWeight.w800, color: _color),
              ),
              const Text('/ 100', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
            ],
          ),
        ],
      ),
    );
  }
}
