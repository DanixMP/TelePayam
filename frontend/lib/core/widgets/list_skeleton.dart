import 'package:flutter/material.dart';

/// Placeholder shapes shown while a list or a conversation loads.
class ListSkeleton extends StatelessWidget {
  const ListSkeleton({this.bubbles = false, super.key});

  final bool bubbles;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.surfaceContainerHighest;
    Widget block(double width, double height) => Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(height > 20 ? 18 : 6),
      ),
    );
    Widget row(int index) => bubbles
        ? Align(
            alignment: index.isEven
                ? Alignment.centerLeft
                : Alignment.centerRight,
            child: block(index % 3 == 0 ? 220 : 160, 40),
          )
        : Row(
            spacing: 12,
            children: [
              CircleAvatar(radius: 24, backgroundColor: color),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 10,
                children: [block(120, 12), block(index.isEven ? 180 : 140, 12)],
              ),
            ],
          );
    return ExcludeSemantics(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final count = constraints.hasBoundedHeight
              ? (constraints.maxHeight ~/ 72).clamp(0, 8)
              : 3;
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < count; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: row(i),
                ),
            ],
          );
        },
      ),
    );
  }
}
