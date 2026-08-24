import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class StepHeader extends StatelessWidget {
  const StepHeader({super.key, required this.steps, required this.current});

  final List<String> steps;
  final int current; // 1-based

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: List.generate(steps.length, (i) {
        final index = i + 1;
        final isDone = index < current;
        final isActive = index == current;
        final circleColor = isDone ? AppColors.emerald600 : (isActive ? AppColors.brand600 : AppColors.slate100);

        return Expanded(
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 26,
                    height: 26,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: circleColor, shape: BoxShape.circle),
                    child: isDone
                        ? const Icon(Icons.check, color: Colors.white, size: 15)
                        : Text(
                            '$index',
                            style: TextStyle(
                              color: isActive ? Colors.white : AppColors.slate400,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
                  if (i < steps.length - 1)
                    Expanded(
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        height: 2,
                        color: isDone ? AppColors.emerald600 : AppColors.slate100,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 5),
              Text(
                steps[i],
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: isActive ? AppColors.slate900 : AppColors.slate400,
                ),
              ),
            ],
          ),
        );
      }),
    );
  }
}
