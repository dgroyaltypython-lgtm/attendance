import 'dart:ui';

import 'package:material_ui/material_ui.dart';

const Color ink = Color(0xFF071D24);
const Color deepTeal = Color(0xFF0C333B);
const Color seaTeal = Color(0xFF1B7377);
const Color aqua = Color(0xFF83D6C8);
const Color champagne = Color(0xFFE2C18A);
const Color mist = Color(0xFFEAF4F1);

class ScreenBackground extends StatelessWidget {
  const ScreenBackground({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF09242C), Color(0xFF0D3F47), Color(0xFF08252E)],
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              top: -110,
              right: -90,
              child: _GlowOrb(size: 290, color: seaTeal.withValues(alpha: 0.28)),
            ),
            Positioned(
              bottom: -140,
              left: -100,
              child: _GlowOrb(size: 330, color: aqua.withValues(alpha: 0.10)),
            ),
            SafeArea(child: child),
          ],
        ),
      );
}

class _GlowOrb extends StatelessWidget {
  const _GlowOrb({required this.size, required this.color});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color,
          boxShadow: [BoxShadow(color: color, blurRadius: 85, spreadRadius: 25)],
        ),
      );
}

class GlassPanel extends StatelessWidget {
  const GlassPanel({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.radius = 22, this.margin});
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) => Container(
        margin: margin,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white.withValues(alpha: 0.13),
              Colors.white.withValues(alpha: 0.055),
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.14),
              blurRadius: 24,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: Padding(padding: padding, child: child),
          ),
        ),
      );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.trailing});
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.15,
              ),
            ),
          ),
          if (trailing != null) trailing!,
        ],
      );
}

class MetricCard extends StatelessWidget {
  const MetricCard({super.key, required this.label, required this.value, required this.icon, this.note});
  final String label;
  final String value;
  final IconData icon;
  final String? note;

  @override
  Widget build(BuildContext context) => GlassPanel(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: aqua.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(icon, size: 18, color: aqua),
                ),
                const Spacer(),
                if (note != null)
                  Text(note!, style: TextStyle(color: Colors.white.withValues(alpha: 0.52), fontSize: 10)),
              ],
            ),
            const SizedBox(height: 17),
            Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 24)),
            const SizedBox(height: 3),
            Text(label, style: TextStyle(color: Colors.white.withValues(alpha: 0.65), fontSize: 11.5)),
          ],
        ),
      );
}

class PrimaryActionButton extends StatelessWidget {
  const PrimaryActionButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.secondary = false,
    this.compact = false,
  });
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool secondary;
  final bool compact;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: compact ? 44 : 52,
        child: FilledButton.icon(
          onPressed: onPressed,
          icon: Icon(icon, size: compact ? 17 : 19),
          label: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
          style: FilledButton.styleFrom(
            backgroundColor: secondary ? Colors.white.withValues(alpha: 0.11) : champagne,
            foregroundColor: secondary ? Colors.white : ink,
            disabledBackgroundColor: Colors.white.withValues(alpha: 0.07),
            disabledForegroundColor: Colors.white38,
            padding: EdgeInsets.symmetric(horizontal: compact ? 13 : 18),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          ),
        ),
      );
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, required this.description});
  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) => GlassPanel(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 28),
        child: Column(
          children: [
            Icon(icon, color: aqua, size: 34),
            const SizedBox(height: 12),
            Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16)),
            const SizedBox(height: 5),
            Text(description, textAlign: TextAlign.center, style: TextStyle(color: Colors.white.withValues(alpha: 0.62), height: 1.4, fontSize: 12)),
          ],
        ),
      );
}

InputDecoration glassInput(String label, {String? hint, Widget? prefixIcon, Widget? suffixIcon}) => InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: Colors.white.withValues(alpha: 0.07),
      labelStyle: TextStyle(color: Colors.white.withValues(alpha: 0.68)),
      hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.35)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.12))),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.12))),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: const BorderSide(color: aqua, width: 1.3)),
      errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: const BorderSide(color: Colors.redAccent)),
    );

class SoftDivider extends StatelessWidget {
  const SoftDivider({super.key});
  @override
  Widget build(BuildContext context) => Divider(height: 22, color: Colors.white.withValues(alpha: 0.1));
}
