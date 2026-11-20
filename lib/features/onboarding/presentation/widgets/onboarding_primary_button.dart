import 'dart:async';

import 'package:appcotasiptv/features/onboarding/domain/onboarding_constants.dart';
import 'package:flutter/material.dart';

class OnboardingPrimaryButton extends StatelessWidget {
  const OnboardingPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.showArrow = true,
  });

  final String label;
  /// Acepta sync o async (p. ej. `finishOnboarding`) sin descartar el Future a ciegas.
  final FutureOr<void> Function()? onPressed;
  final bool loading;
  final bool showArrow;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: FilledButton(
        onPressed: loading || onPressed == null
            ? null
            : () {
                final result = onPressed!();
                if (result is Future) {
                  // Evita unhandled async gap; el controlador gestiona `loading`.
                  result.onError((_, _) {});
                }
              },
        style: FilledButton.styleFrom(
          backgroundColor: OnboardingColors.electric,
          foregroundColor: Colors.white,
          disabledBackgroundColor: OnboardingColors.electric.withValues(
            alpha: 0.45,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        child: loading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: Colors.white,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(label),
                  if (showArrow) ...[
                    const SizedBox(width: 8),
                    const Icon(Icons.arrow_forward, size: 20),
                  ],
                ],
              ),
      ),
    );
  }
}
