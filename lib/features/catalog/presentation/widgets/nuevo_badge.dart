import 'package:appcotasiptv/features/onboarding/domain/onboarding_constants.dart';
import 'package:flutter/material.dart';

/// Cinta “NUEVO” en la esquina superior derecha del póster.
class NuevoBadge extends StatelessWidget {
  const NuevoBadge({super.key, this.size = 92});

  final double size;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: SizedBox(
        width: size,
        height: size,
        child: Image.asset(
          OnboardingAssets.nuevoBadge,
          fit: BoxFit.contain,
          alignment: Alignment.topRight,
          filterQuality: FilterQuality.medium,
        ),
      ),
    );
  }
}
