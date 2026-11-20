import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../tokens/liquid_glass_tokens.dart';

/// Input field dengan styling Liquid Glass (translucent background,
/// specular border 1px, focused primary blue glow, dan label teks tajam).
class GlassTextFormField extends StatelessWidget {
  const GlassTextFormField({
    super.key,
    this.controller,
    this.initialValue,
    this.focusNode,
    this.decoration = const InputDecoration(),
    this.keyboardType,
    this.textCapitalization = TextCapitalization.none,
    this.textInputAction,
    this.style,
    this.strutStyle,
    this.textDirection,
    this.textAlign = TextAlign.start,
    this.textAlignVertical,
    this.autofocus = false,
    this.readOnly = false,
    this.showCursor,
    this.obscuringCharacter = '•',
    this.obscureText = false,
    this.autocorrect = true,
    this.smartDashesType,
    this.smartQuotesType,
    this.enableSuggestions = true,
    this.maxLengthEnforcement,
    this.maxLines = 1,
    this.minLines,
    this.expands = false,
    this.maxLength,
    this.onChanged,
    this.onTap,
    this.onTapOutside,
    this.onEditingComplete,
    this.onFieldSubmitted,
    this.onSaved,
    this.validator,
    this.inputFormatters,
    this.enabled,
    this.cursorWidth = 2.0,
    this.cursorHeight,
    this.cursorRadius,
    this.cursorColor,
    this.keyboardAppearance,
    this.scrollPadding = const EdgeInsets.all(20.0),
    this.enableInteractiveSelection,
    this.selectionControls,
    this.buildCounter,
    this.scrollPhysics,
    this.autofillHints,
    this.autovalidateMode,
  });

  final TextEditingController? controller;
  final String? initialValue;
  final FocusNode? focusNode;
  final InputDecoration decoration;
  final TextInputType? keyboardType;
  final TextCapitalization textCapitalization;
  final TextInputAction? textInputAction;
  final TextStyle? style;
  final StrutStyle? strutStyle;
  final TextDirection? textDirection;
  final TextAlign textAlign;
  final TextAlignVertical? textAlignVertical;
  final bool autofocus;
  final bool readOnly;
  final bool? showCursor;
  final String obscuringCharacter;
  final bool obscureText;
  final bool autocorrect;
  final SmartDashesType? smartDashesType;
  final SmartQuotesType? smartQuotesType;
  final bool enableSuggestions;
  final MaxLengthEnforcement? maxLengthEnforcement;
  final int? maxLines;
  final int? minLines;
  final bool expands;
  final int? maxLength;
  final ValueChanged<String>? onChanged;
  final GestureTapCallback? onTap;
  final TapRegionCallback? onTapOutside;
  final VoidCallback? onEditingComplete;
  final ValueChanged<String>? onFieldSubmitted;
  final FormFieldSetter<String>? onSaved;
  final FormFieldValidator<String>? validator;
  final List<dynamic>? inputFormatters;
  final bool? enabled;
  final double cursorWidth;
  final double? cursorHeight;
  final Radius? cursorRadius;
  final Color? cursorColor;
  final Brightness? keyboardAppearance;
  final EdgeInsets scrollPadding;
  final bool? enableInteractiveSelection;
  final TextSelectionControls? selectionControls;
  final InputCounterWidgetBuilder? buildCounter;
  final ScrollPhysics? scrollPhysics;
  final Iterable<String>? autofillHints;
  final AutovalidateMode? autovalidateMode;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bool highContrast =
        MediaQuery.maybeOf(context)?.highContrast ?? false;

    final baseBorder = OutlineInputBorder(
      borderRadius: LiquidGlassTokens.borderRadiusMd,
      borderSide: BorderSide(
        color: highContrast
            ? (isDark ? Colors.white : LiquidGlassTokens.textPrimaryLight)
            : (isDark ? Colors.white : const Color(0xFF64748B))
                .withValues(alpha: isDark ? 0.22 : 0.30),
        width: highContrast ? 1.5 : 1.0,
      ),
    );

    final focusedBorder = OutlineInputBorder(
      borderRadius: LiquidGlassTokens.borderRadiusMd,
      borderSide: BorderSide(
        color: LiquidGlassTokens.primaryAccent(context),
        width: highContrast ? 2.0 : 1.5,
      ),
    );

    final errorBorder = OutlineInputBorder(
      borderRadius: LiquidGlassTokens.borderRadiusMd,
      borderSide: BorderSide(
        color: LiquidGlassTokens.accentRed,
        width: highContrast ? 1.5 : 1.0,
      ),
    );

    final Color effectiveFill = highContrast
        ? (isDark
            ? LiquidGlassTokens.surfaceSolidDark
            : LiquidGlassTokens.surfaceSolidLight)
        : (isDark
            ? const Color(0xFF131A29).withValues(alpha: 0.78)
            : Colors.white.withValues(alpha: 0.90));

    final effectiveDecoration = decoration.copyWith(
      filled: true,
      fillColor: effectiveFill,
      border: decoration.border ?? baseBorder,
      enabledBorder: decoration.enabledBorder ?? baseBorder,
      focusedBorder: decoration.focusedBorder ?? focusedBorder,
      errorBorder: decoration.errorBorder ?? errorBorder,
      contentPadding: decoration.contentPadding ??
          const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    );

    return TextFormField(
      key: key,
      controller: controller,
      initialValue: initialValue,
      focusNode: focusNode,
      decoration: effectiveDecoration,
      keyboardType: keyboardType,
      textCapitalization: textCapitalization,
      textInputAction: textInputAction,
      style: style ??
          TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: isDark ? Colors.white : const Color(0xFF0F172A),
          ),
      strutStyle: strutStyle,
      textDirection: textDirection,
      textAlign: textAlign,
      textAlignVertical: textAlignVertical,
      autofocus: autofocus,
      readOnly: readOnly,
      showCursor: showCursor,
      obscuringCharacter: obscuringCharacter,
      obscureText: obscureText,
      autocorrect: autocorrect,
      smartDashesType: smartDashesType,
      smartQuotesType: smartQuotesType,
      enableSuggestions: enableSuggestions,
      maxLengthEnforcement: maxLengthEnforcement,
      maxLines: maxLines,
      minLines: minLines,
      expands: expands,
      maxLength: maxLength,
      onChanged: onChanged,
      onTap: onTap,
      onTapOutside: onTapOutside,
      onEditingComplete: onEditingComplete,
      onFieldSubmitted: onFieldSubmitted,
      onSaved: onSaved,
      validator: validator,
      inputFormatters: inputFormatters?.cast(),
      enabled: enabled,
      cursorWidth: cursorWidth,
      cursorHeight: cursorHeight,
      cursorRadius: cursorRadius,
      cursorColor: cursorColor ??
          (isDark
              ? LiquidGlassTokens.primaryBlueDark
              : LiquidGlassTokens.primaryBlue),
      keyboardAppearance: keyboardAppearance,
      scrollPadding: scrollPadding,
      enableInteractiveSelection: enableInteractiveSelection,
      selectionControls: selectionControls,
      buildCounter: buildCounter,
      scrollPhysics: scrollPhysics,
      autofillHints: autofillHints,
      autovalidateMode: autovalidateMode,
    );
  }
}
