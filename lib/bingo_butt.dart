import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Design tokens for the Bingo Chess lobby.
/// Teal = primary/"go", lime = special (king), everything else neutral.
class BingoTheme {
  static const bg = Color(0xFF121212);
  static const surface = Color(0xFF1C1C1C);
  static const surfaceHover = Color(0xFF242424);
  static const border = Color(0xFF3A3A3A);
  static const teal = Color(0xFF14C8B4); // match your selector's teal
  static const lime = Color(0xFF8BD02A);
  static const gold = Color(0xFFFFC857);   // bonus-piece rewards (same gold as the hint badges)
  static const text = Color(0xFFE8E4DA); // warm off-white
  static const textDim = Color(0xFF9A978F);
  static const boardLight = Color(0xFFE8E4DA); // same warm off-white as text
  static const boardDark = Color(0xFF2E6B64);  // muted teal
  static const radius = 8.0;

  /// Slab-serif display face: use for button labels and the wordmark only.
  static TextStyle slab({double size = 18, Color color = text}) =>
      GoogleFonts.zillaSlab(
        fontSize: size,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.5,
        color: color,
      );
}

enum BingoButtonKind { primary, secondary }

class BingoButton extends StatefulWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final BingoButtonKind kind;
  final double width;
  final double height;

  const BingoButton(
      this.label, {
        super.key,
        this.icon,
        this.onTap,
        this.kind = BingoButtonKind.secondary,
        this.width = 220,
        this.height = 52,
      });

  @override
  State<BingoButton> createState() => _BingoButtonState();
}

class _BingoButtonState extends State<BingoButton> {
  bool hovering = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    final primary = widget.kind == BingoButtonKind.primary;
    final active = hovering && enabled;

    final fill = primary
        ? (active ? BingoTheme.teal.withValues(alpha: 0.9) : BingoTheme.teal)
        : (active ? BingoTheme.surfaceHover : BingoTheme.surface);
    final borderColor = primary
        ? BingoTheme.teal
        : (active ? BingoTheme.teal : BingoTheme.border);
    final fg = primary ? const Color(0xFF0B1F1C) : BingoTheme.text;

    return MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : MouseCursor.defer,
      onEnter: (_) => setState(() => hovering = true),
      onExit: (_) => setState(() => hovering = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Opacity(
          opacity: enabled ? 1 : 0.4,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            width: widget.width,
            height: widget.height,
            decoration: BoxDecoration(
              color: fill,
              border: Border.all(color: borderColor, width: active ? 1.5 : 1),
              borderRadius: BorderRadius.circular(BingoTheme.radius),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (widget.icon != null) ...[
                  Icon(widget.icon, size: 20, color: fg),
                  const SizedBox(width: 10),
                ],
                Text(widget.label.toUpperCase(),
                    style: BingoTheme.slab(color: fg)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
