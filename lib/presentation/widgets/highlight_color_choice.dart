import 'package:flutter/material.dart';

class HighlightColorChoice extends StatelessWidget {
  const HighlightColorChoice({
    super.key,
    required this.name,
    required this.hex,
    required this.color,
    this.rare = false,
  });

  final String name, hex;
  final Color color;
  final bool rare;

  @override
  Widget build(BuildContext context) {
    final foreground = Theme.of(context).colorScheme.onSurface;
    return Semantics(
      button: true,
      label: 'Highlight with $name${rare ? ', rare' : ''}',
      child: InkWell(
        onTap: () => Navigator.pop(context, hex),
        borderRadius: BorderRadius.circular(15),
        child: Container(
          width: 102,
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 10),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: rare
                  ? color.withValues(alpha: .68)
                  : color.withValues(alpha: .28),
              width: rare ? 1.3 : 1,
            ),
          ),
          child: Column(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: color.withValues(alpha: .3),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: rare
                    ? const Icon(
                        Icons.auto_awesome_rounded,
                        size: 15,
                        color: Colors.white,
                      )
                    : null,
              ),
              const SizedBox(height: 6),
              Text(
                name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: foreground,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (rare)
                Text(
                  'RARE',
                  style: TextStyle(
                    color: color,
                    fontSize: 8,
                    fontWeight: FontWeight.w900,
                    letterSpacing: .8,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
