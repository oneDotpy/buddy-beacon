import 'package:flutter/material.dart';
import '../core/theme.dart';

// ── Read-only display ─────────────────────────────────────────────────────────
class StarDisplay extends StatelessWidget {
  final double rating;
  final double size;

  const StarDisplay({super.key, required this.rating, this.size = 14});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        return Icon(
          i < rating.round() ? Icons.star_rounded : Icons.star_outline_rounded,
          color: kYellow,
          size: size,
        );
      }),
    );
  }
}

// ── Interactive picker ────────────────────────────────────────────────────────
class StarPicker extends StatefulWidget {
  final int initial;
  final ValueChanged<int> onChanged;

  const StarPicker({super.key, required this.initial, required this.onChanged});

  @override
  State<StarPicker> createState() => _StarPickerState();
}

class _StarPickerState extends State<StarPicker> {
  late int _value;

  @override
  void initState() {
    super.initState();
    _value = widget.initial;
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        final filled = i < _value;
        return GestureDetector(
          onTap: () {
            setState(() => _value = i + 1);
            widget.onChanged(i + 1);
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Icon(
              filled ? Icons.star_rounded : Icons.star_outline_rounded,
              color: kYellow,
              size: 32,
            ),
          ),
        );
      }),
    );
  }
}
