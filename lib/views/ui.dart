// Shared colors and small widgets.
import 'package:flutter/material.dart';

import '../models/graph.dart';

class C {
  static const ink = Color(0xFF17202E);
  static const primary = Color(0xFF1E4DB7); // brand blue
  static const blue2 = Color(0xFF5B7FD0); // second shade
  static const blue3 = Color(0xFFDCE5F7); // light shade
  static const navy = Color(0xFF10275A); // header band
  static const bg = Colors.white;
  static const field = Color(0xFFF2F5FA);
  static const border = Color(0xFFE4E8F0);
  static const muted = Color(0xFF667085);
  static const ok = Color(0xFF1E7B4F);
  static const warn = Color(0xFF9A6100);
  static const danger = Color(0xFFB3261E);
  static const private = Color(0xFF6B3FA0);
}

/// The FINDTHEM.PH wordmark.
class Wordmark extends StatelessWidget {
  final double size;
  final Color color;
  const Wordmark({super.key, this.size = 26, this.color = C.primary});
  @override
  Widget build(BuildContext context) => Text('FINDTHEM.PH',
      style: TextStyle(fontFamily: 'Anton', fontSize: size, color: color, letterSpacing: 0.6, height: 1.1));
}

/// Navy top band with the white wordmark, used on every screen.
PreferredSizeWidget brandBar({List<Widget> actions = const []}) => AppBar(
      toolbarHeight: 62,
      titleSpacing: 16,
      backgroundColor: C.navy,
      foregroundColor: Colors.white,
      iconTheme: const IconThemeData(color: Colors.white),
      title: const Wordmark(color: Colors.white),
      actions: [
        Theme(
          data: ThemeData(
            fontFamily: 'Inter',
            textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: Colors.white)),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: actions),
        ),
        const SizedBox(width: 8),
      ],
    );

/// A small label for the navy band.
class BandPill extends StatelessWidget {
  final String text;
  final IconData icon;
  const BandPill(this.text, this.icon, {super.key});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(20)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 14, color: Colors.white),
          const SizedBox(width: 5),
          Text(text, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.white)),
        ]),
      );
}

/// Big page title under the bar, like "Report a missing person".
class PageTitle extends StatelessWidget {
  final String title;
  final String? sub;
  const PageTitle(this.title, {super.key, this.sub});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(2, 6, 2, 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontSize: 28, height: 1.15, fontWeight: FontWeight.w700, color: C.ink, letterSpacing: -0.4)),
          if (sub != null) ...[
            const SizedBox(height: 4),
            Text(sub!, style: const TextStyle(fontSize: 15, color: C.muted)),
          ],
        ]),
      );
}

Color nodeColor(NodeType t) => switch (t) {
      NodeType.person => const Color(0xFF0E7C86),
      NodeType.kase => C.primary,
      NodeType.description => const Color(0xFF8D6E63),
      NodeType.sighting => const Color(0xFFE07A1F),
      NodeType.barangay => C.ok,
      NodeType.reporter => C.private,
      NodeType.trait => const Color(0xFF607D8B),
      NodeType.station => C.danger,
    };

ThemeData appTheme() {
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: 'Inter',
    colorScheme: ColorScheme.fromSeed(seedColor: C.primary, primary: C.primary, surface: Colors.white),
    scaffoldBackgroundColor: C.bg,
  );
  OutlineInputBorder box(Color c, [double w = 1]) =>
      OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: c, width: w));
  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: C.ink, displayColor: C.ink),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: C.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: TextStyle(fontFamily: 'Inter', fontSize: 18, fontWeight: FontWeight.w700, color: C.ink),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: C.field,
      floatingLabelBehavior: FloatingLabelBehavior.always,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      labelStyle: const TextStyle(fontSize: 14, color: C.ink, fontWeight: FontWeight.w600),
      hintStyle: const TextStyle(fontSize: 14, color: Color(0xFF9097A3)),
      errorStyle: const TextStyle(fontSize: 12.5, color: C.danger, fontWeight: FontWeight.w600),
      border: box(Colors.transparent),
      enabledBorder: box(Colors.transparent),
      focusedBorder: box(C.primary, 2),
      errorBorder: box(C.danger, 1.6),
      focusedErrorBorder: box(C.danger, 2),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(54),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontFamily: 'Inter', fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        foregroundColor: C.primary,
        side: const BorderSide(color: C.primary, width: 1.4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontFamily: 'Inter', fontSize: 15, fontWeight: FontWeight.w700),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: const Color(0xFFDCE5F5),
      height: 68,
      labelTextStyle: WidgetStateProperty.all(const TextStyle(fontFamily: 'Inter', fontSize: 12.5, fontWeight: FontWeight.w600)),
    ),
  );
}

/// Red strip shown where people might be in a real emergency.
class EmergencyNote extends StatelessWidget {
  const EmergencyNote({super.key});
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFFCEEEE),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFF0C9C6)),
        ),
        child: const Row(children: [
          Icon(Icons.phone_in_talk_outlined, size: 20, color: C.danger),
          SizedBox(width: 10),
          Expanded(
            child: Text.rich(TextSpan(children: [
              TextSpan(text: 'In danger right now? ', style: TextStyle(fontWeight: FontWeight.w700)),
              TextSpan(text: 'Call 911 first. This site does not replace the police.'),
            ]), style: TextStyle(fontSize: 13.5, color: C.danger, height: 1.35)),
          ),
        ]),
      );
}

/// Numbered form section: "1  About the person".
class StepHeader extends StatelessWidget {
  final int n;
  final String title;
  final String? help;
  const StepHeader(this.n, this.title, {super.key, this.help});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(0, 22, 0, 10),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: C.primary, shape: BoxShape.circle),
            child: Text('$n', style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: C.ink)),
              if (help != null) Text(help!, style: const TextStyle(fontSize: 13, color: C.muted, height: 1.3)),
            ]),
          ),
        ]),
      );
}

class Section extends StatelessWidget {
  final String title;
  final Widget? trailing;
  const Section(this.title, {super.key, this.trailing});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(2, 16, 2, 8),
        child: Row(children: [
          Expanded(
            child: Text(title.toUpperCase(),
                style: const TextStyle(fontSize: 12, letterSpacing: 0.6, fontWeight: FontWeight.w700, color: C.muted)),
          ),
          if (trailing != null) trailing!,
        ]),
      );
}

class CardBox extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final Color? color;
  final Color? borderColor;
  const CardBox({super.key, required this.child, this.padding = const EdgeInsets.all(14), this.color, this.borderColor});
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: padding,
        decoration: BoxDecoration(
          color: color ?? Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: borderColor ?? C.border),
        ),
        child: child,
      );
}

class Pill extends StatelessWidget {
  final String text;
  final Color color;
  final IconData? icon;
  const Pill(this.text, {super.key, this.color = C.primary, this.icon});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(20)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 12, color: color), const SizedBox(width: 4)],
          Text(text, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color)),
        ]),
      );
}

/// One edge drawn as "FROM  —TYPE→  TO".
class EdgeRow extends StatelessWidget {
  final GraphEdge edge;
  final String fromLabel, toLabel;
  final bool isNew;
  const EdgeRow({super.key, required this.edge, required this.fromLabel, required this.toLabel, this.isNew = false});
  @override
  Widget build(BuildContext context) {
    final private = edge.type.isPrivate;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: (private ? C.private : C.ink).withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(5),
          ),
          child: Text(edge.type.label,
              style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: private ? C.private : C.ink, letterSpacing: 0.2)),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text('$fromLabel  →  $toLabel${edge.score != null ? '  (${(edge.score! * 100).round()}%)' : ''}',
              style: const TextStyle(fontSize: 12.5, color: C.ink)),
        ),
        if (isNew) const Pill('new', color: C.ok),
      ]),
    );
  }
}

String ago(DateTime t, DateTime now) {
  final d = now.difference(t);
  if (d.inMinutes < 60) return '${d.inMinutes} min ago';
  if (d.inHours < 24) return '${d.inHours} h ago';
  return '${d.inDays} d ago';
}

String fmtDate(DateTime t) {
  const m = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final mm = t.minute.toString().padLeft(2, '0');
  return '${m[t.month - 1]} ${t.day}, ${t.year} · $h:$mm ${t.hour < 12 ? 'AM' : 'PM'}';
}
