import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:bus_app/core/constants/app_constants.dart';
import 'package:bus_app/core/theme/app_theme.dart';
import 'package:bus_app/core/theme/app_typography.dart';
import 'package:bus_app/core/theme/safar_theme_extension.dart';

/// 6 single-digit OTP input row with auto-advance, paste-fill, backspace
/// navigation, shake animation on error, and auto-submit when complete.
class OtpPinInput extends StatefulWidget {
  const OtpPinInput({
    super.key,
    required this.onChanged,
    required this.onCompleted,
    this.enabled = true,
    this.hasError = false,
    this.shakeNonce = 0,
    this.length = AppConstants.otpLength,
  });

  final ValueChanged<String> onChanged;
  final ValueChanged<String> onCompleted;
  final bool enabled;
  final bool hasError;
  final int shakeNonce;
  final int length;

  @override
  State<OtpPinInput> createState() => OtpPinInputState();
}

class OtpPinInputState extends State<OtpPinInput>
    with SingleTickerProviderStateMixin {
  late final List<TextEditingController> _controllers;
  late final List<FocusNode> _focusNodes;
  late final AnimationController _shakeController;

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(widget.length, (_) => TextEditingController());
    _focusNodes = List.generate(widget.length, (index) {
      return FocusNode(
        onKeyEvent: (node, event) {
          if (event is KeyDownEvent &&
              event.logicalKey == LogicalKeyboardKey.backspace &&
              _controllers[index].text.isEmpty &&
              index > 0) {
            _controllers[index - 1].clear();
            _focusNodes[index - 1].requestFocus();
            _notifyChanged();
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
      );
    });
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    );
  }

  @override
  void didUpdateWidget(covariant OtpPinInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.shakeNonce != oldWidget.shakeNonce && widget.shakeNonce > 0) {
      _shakeController.forward(from: 0);
    }
  }

  /// Clears all boxes and focuses the first digit.
  void clear({bool requestFocus = true}) {
    for (final c in _controllers) {
      c.clear();
    }
    _notifyChanged();
    if (requestFocus && mounted) {
      _focusNodes.first.requestFocus();
    }
  }

  String get currentCode => _controllers.map((c) => c.text).join();

  void _notifyChanged() {
    final code = currentCode;
    widget.onChanged(code);
    if (code.length == widget.length && RegExp(r'^\d+$').hasMatch(code)) {
      widget.onCompleted(code);
    }
  }

  void _handleInput(int index, String value) {
    final digits = value.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) {
      _controllers[index].clear();
      _notifyChanged();
      return;
    }

    // Handle paste of full/multiple digits cleanly.
    if (digits.length > 1) {
      final start = digits.length >= widget.length ? 0 : index;
      var cursor = start;
      for (var i = 0; i < digits.length && cursor < widget.length; i++) {
        _controllers[cursor].text = digits[i];
        cursor++;
      }
      if (cursor < widget.length) {
        _focusNodes[cursor].requestFocus();
      } else {
        _focusNodes.last.unfocus();
      }
      _notifyChanged();
      return;
    }

    _controllers[index].text = digits;
    _controllers[index].selection = const TextSelection.collapsed(offset: 1);

    if (index + 1 < widget.length) {
      _focusNodes[index + 1].requestFocus();
    } else {
      _focusNodes[index].unfocus();
    }
    _notifyChanged();
  }

  @override
  void dispose() {
    _shakeController.dispose();
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final safar = context.safarColors;

    return AnimatedBuilder(
      animation: _shakeController,
      builder: (context, child) {
        final offset = math.sin(_shakeController.value * math.pi * 4) *
            8 *
            (1 - _shakeController.value);
        return Transform.translate(
          offset: Offset(offset, 0),
          child: child,
        );
      },
      // Keep numeric OTP boxes left-to-right even in Urdu RTL mode.
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(widget.length, (index) {
            return Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: index == 0 || index == widget.length - 1 ? 2 : 4),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 48),
                  child: SizedBox(
                    height: 54,
                    child: TextField(
                controller: _controllers[index],
                focusNode: _focusNodes[index],
                enabled: widget.enabled,
                autofocus: index == 0,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                textInputAction: index == widget.length - 1
                    ? TextInputAction.done
                    : TextInputAction.next,
                style: AppTypography.mono(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurface,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                ],
                decoration: InputDecoration(
                  counterText: '',
                  contentPadding: EdgeInsets.zero,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: AppRadii.control,
                    borderSide: BorderSide(
                      color: widget.hasError ? safar.danger : safar.border,
                      width: widget.hasError ? 1.5 : 1,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: AppRadii.control,
                    borderSide: BorderSide(
                      color: widget.hasError
                          ? safar.danger
                          : theme.colorScheme.primary,
                      width: 1.8,
                    ),
                  ),
                ),
                onChanged: (val) => _handleInput(index, val),
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}
