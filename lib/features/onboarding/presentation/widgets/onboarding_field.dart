import 'package:appcotasiptv/features/onboarding/domain/onboarding_constants.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class OnboardingField extends StatelessWidget {
  const OnboardingField({
    super.key,
    required this.label,
    required this.hint,
    required this.icon,
    required this.controller,
    this.errorText,
    this.obscureText = false,
    this.onToggleObscure,
    this.keyboardType,
    this.textInputAction,
    this.prefixText,
    this.enabled = true,
    this.onChanged,
    this.inputFormatters,
    this.autofillHints,
  });

  final String label;
  final String hint;
  final IconData icon;
  final TextEditingController controller;
  final String? errorText;
  final bool obscureText;
  final VoidCallback? onToggleObscure;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final String? prefixText;
  final bool enabled;
  final ValueChanged<String>? onChanged;
  final List<TextInputFormatter>? inputFormatters;
  final Iterable<String>? autofillHints;

  @override
  Widget build(BuildContext context) {
    final focusedBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(
        color: OnboardingColors.electric,
        width: 1.5,
      ),
    );
    final idleBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(
        color: errorText != null
            ? OnboardingColors.error
            : OnboardingColors.border,
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: OnboardingColors.textSecondary,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          enabled: enabled,
          obscureText: obscureText,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          onChanged: onChanged,
          inputFormatters: inputFormatters,
          autofillHints: autofillHints,
          style: const TextStyle(
            color: OnboardingColors.textPrimary,
            fontSize: 15,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: OnboardingColors.textSecondary),
            filled: true,
            fillColor: OnboardingColors.field,
            prefixIcon: Icon(
              icon,
              size: 21,
              color: OnboardingColors.textSecondary,
            ),
            prefixText: prefixText,
            prefixStyle: const TextStyle(
              color: OnboardingColors.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
            suffixIcon: onToggleObscure == null
                ? null
                : IconButton(
                    onPressed: onToggleObscure,
                    tooltip: obscureText
                        ? 'Mostrar contraseña'
                        : 'Ocultar contraseña',
                    icon: Icon(
                      obscureText
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      color: OnboardingColors.textSecondary,
                    ),
                  ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 16,
            ),
            enabledBorder: idleBorder,
            disabledBorder: idleBorder,
            focusedBorder: focusedBorder,
            errorBorder: idleBorder,
            focusedErrorBorder: focusedBorder,
          ),
        ),
        if (errorText != null) ...[
          const SizedBox(height: 6),
          Text(
            errorText!,
            style: const TextStyle(color: OnboardingColors.error, fontSize: 12),
          ),
        ],
      ],
    );
  }
}
