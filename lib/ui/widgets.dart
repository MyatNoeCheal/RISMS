import 'package:flutter/material.dart';

import 'theme.dart';

/// Rounded filter / tab chip like the ones in the mockups (dark when selected).
class PillChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const PillChip({super.key, required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      onSelected: (_) => onTap(),
      selectedColor: AppColors.navy,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      labelStyle: TextStyle(
        color: selected ? Colors.white : AppColors.navy,
        fontWeight: FontWeight.w700,
        fontSize: 15,
      ),
    );
  }
}

/// A row of chips / buttons. On a wide screen they wrap onto several lines; on a phone they
/// stay on ONE line that scrolls sideways, so the controls do not push the content down.
class ChipBar extends StatelessWidget {
  final List<Widget> children;
  const ChipBar({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      if (c.maxWidth >= 900) {
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: children,
        );
      }
      return SizedBox(
        height: 54,
        child: ListView(
          scrollDirection: Axis.horizontal,
          children: [
            for (final w in children)
              Padding(padding: const EdgeInsets.only(right: 8), child: Center(child: w)),
          ],
        ),
      );
    });
  }
}