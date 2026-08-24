import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_colors.dart';

class PinPad extends StatefulWidget {
  const PinPad({
    super.key,
    required this.length,
    required this.value,
    required this.onChanged,
    this.masked = true,
    this.autoFocus = false,
    this.error = false,
  });

  final int length;
  final String value;
  final ValueChanged<String> onChanged;
  final bool masked;
  final bool autoFocus;
  final bool error;

  @override
  State<PinPad> createState() => _PinPadState();
}

class _PinPadState extends State<PinPad> {
  late List<TextEditingController> _controllers;
  late List<FocusNode> _focusNodes;

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(
      widget.length,
      (i) => TextEditingController(text: i < widget.value.length ? widget.value[i] : ''),
    );
    _focusNodes = List.generate(widget.length, (_) => FocusNode());
  }

  @override
  void didUpdateWidget(covariant PinPad oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value.isEmpty && oldWidget.value.isNotEmpty) {
      for (final c in _controllers) {
        c.clear();
      }
    }
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  void _handleChange(int index, String digit) {
    final chars = widget.value.padRight(widget.length).split('');
    if (digit.isEmpty) {
      chars[index] = ' ';
      widget.onChanged(chars.join().trim());
      return;
    }
    chars[index] = digit.characters.last;
    final next = chars.join().trimRight();
    widget.onChanged(next);
    if (index < widget.length - 1) {
      _focusNodes[index + 1].requestFocus();
    } else {
      _focusNodes[index].unfocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(widget.length, (i) {
        return Padding(
          padding: EdgeInsets.only(right: i == widget.length - 1 ? 0 : 10),
          child: SizedBox(
            width: 46,
            height: 54,
            child: TextField(
              controller: _controllers[i],
              focusNode: _focusNodes[i],
              autofocus: widget.autoFocus && i == 0,
              textAlign: TextAlign.center,
              keyboardType: TextInputType.number,
              obscureText: widget.masked,
              obscuringCharacter: '•',
              maxLength: 1,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.slate900),
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                counterText: '',
                contentPadding: EdgeInsets.zero,
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: widget.error ? AppColors.rose500 : AppColors.slate200),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: widget.error ? AppColors.rose500 : AppColors.brand500, width: 1.6),
                ),
              ),
              onChanged: (v) => _handleChange(i, v),
              onTap: () {
                _controllers[i].selection = TextSelection(baseOffset: 0, extentOffset: _controllers[i].text.length);
              },
            ),
          ),
        );
      }),
    );
  }
}
