/// Own-drawn lesson diagrams (Smith, 2026-12-25: "lesson မာ လိုအပ်ရင်
/// Diagram တွေ Svg တေထည့်ပါ").
///
/// No flutter_svg dependency: each diagram is a vector-style
/// [CustomPainter] drawing, so it stays crisp at any size, works fully
/// offline, and follows the app's light/dark theme colours. A lesson opts
/// in with a `"diagram": "<type>"` field in its JSON (see
/// `content/tag_lesson_diagrams.py`); unknown types render nothing.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Diagram types a lesson JSON may name in its `diagram` field.
const lessonDiagramTypes = <String>{
  'triangle',
  'circle',
  'coordinate-graph',
  'bar-chart',
  'fraction-bar',
  'number-line',
  'cell',
  'atom',
  'circuit',
  'water-cycle',
  'supply-demand',
  'compass',
  'wave',
  'timeline',
  'food-chain',
  'essay-structure',
  'sentence-tree',
  'paragraph-structure',
  'grammar-timeline',
  'venn',
  'flowchart',
  'pie-chart',
};

/// Caption (diagram title) per type, Burmese / English.
const _captions = <String, (String, String)>{
  'triangle': ('ထောင့်မှန် တြိဂံ', 'Right-angled triangle'),
  'circle': ('စက်ဝိုင်း', 'Circle'),
  'coordinate-graph': ('ကိုဩဒိနိတ် ဂရပ်', 'Coordinate graph'),
  'bar-chart': ('ဘားချာတ်', 'Bar chart'),
  'fraction-bar': ('အပိုင်းကိန်း ဘား', 'Fraction bar'),
  'number-line': ('ကိန်းတန်း', 'Number line'),
  'cell': ('ဆဲလ်', 'Cell'),
  'atom': ('အက်တမ်', 'Atom'),
  'circuit': ('လျှပ်စစ် ပတ်လမ်း', 'Electric circuit'),
  'water-cycle': ('ရေသံသရာ', 'Water cycle'),
  'supply-demand': ('ဝယ်လိုအား နှင့် ရောင်းလိုအား', 'Supply and demand'),
  'compass': ('အရပ်မျက်နှာ', 'Compass directions'),
  'wave': ('လှိုင်း', 'Wave'),
  'timeline': ('အချိန်မျဉ်း', 'Timeline'),
  'food-chain': ('အစားအစာ ကွင်းဆက်', 'Food chain'),
  'essay-structure': ('စာစီစာကုံး ဖွဲ့စည်းပုံ', 'Essay structure'),
  'sentence-tree': ('ဝါကျ ဖွဲ့စည်းပုံ', 'Sentence structure (S–V–O)'),
  'paragraph-structure': ('စာပိုဒ် ဖွဲ့စည်းပုံ', 'Paragraph structure'),
  'grammar-timeline': ('ကာလ အချိန်မျဉ်း', 'Tense timeline'),
  'venn': ('နှစ်ဝိုင်း နှိုင်းယှဉ်ပုံ', 'Venn diagram'),
  'flowchart': ('လုပ်ငန်းစဉ် ပုံ', 'Flowchart'),
  'pie-chart': ('အဝိုင်းချာတ်', 'Pie chart'),
};

/// A themed diagram card for the lesson reader. Renders nothing for an
/// unknown [type] so a bad tag can never break a lesson.
class LessonDiagram extends StatelessWidget {
  final String type;
  final bool mm;
  const LessonDiagram({super.key, required this.type, required this.mm});

  @override
  Widget build(BuildContext context) {
    if (!lessonDiagramTypes.contains(type)) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final caption = _captions[type]!;
    return Semantics(
      label: mm ? caption.$1 : caption.$2,
      child: Card(
        margin: EdgeInsets.zero,
        color: theme.colorScheme.surfaceContainerHighest.withValues(
          alpha: 0.55,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.schema_outlined,
                    size: 18,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      mm ? caption.$1 : caption.$2,
                      style: theme.textTheme.titleSmall,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              SizedBox(
                height: 190,
                width: double.infinity,
                child: CustomPaint(
                  painter: _DiagramPainter(
                    type: type,
                    mm: mm,
                    primary: theme.colorScheme.primary,
                    secondary: theme.colorScheme.secondary,
                    tertiary: theme.colorScheme.tertiary,
                    ink: theme.colorScheme.onSurface,
                    faint: theme.colorScheme.onSurface.withValues(alpha: 0.45),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DiagramPainter extends CustomPainter {
  final String type;
  final bool mm;
  final Color primary, secondary, tertiary, ink, faint;
  const _DiagramPainter({
    required this.type,
    required this.mm,
    required this.primary,
    required this.secondary,
    required this.tertiary,
    required this.ink,
    required this.faint,
  });

  String t(String burmese, String english) => mm ? burmese : english;

  Paint stroke(Color c, [double w = 2.4]) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  Paint fill(Color c) => Paint()
    ..color = c
    ..style = PaintingStyle.fill;

  void label(
    Canvas c,
    String text,
    Offset at, {
    double size = 12,
    Color? color,
    bool center = true,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color ?? ink,
          fontSize: size,
          fontFamily: 'NotoSansMyanmar',
          fontFamilyFallback: const ['Roboto', 'sans-serif'],
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    )..layout(maxWidth: 150);
    tp.paint(c, center ? at - Offset(tp.width / 2, tp.height / 2) : at);
  }

  void arrow(Canvas c, Offset from, Offset to, Color color, [double w = 2.4]) {
    c.drawLine(from, to, stroke(color, w));
    final a = math.atan2(to.dy - from.dy, to.dx - from.dx);
    for (final da in [2.65, -2.65]) {
      c.drawLine(
        to,
        to + Offset(math.cos(a + da) * 10, math.sin(a + da) * 10),
        stroke(color, w),
      );
    }
  }

  /// Rounded, tinted box with a centred label (may contain '\n').
  void box(Canvas c, Rect r, Color color, String text, {double size = 12}) {
    final rr = RRect.fromRectAndRadius(r, const Radius.circular(10));
    c.drawRRect(rr, fill(color.withValues(alpha: 0.22)));
    c.drawRRect(rr, stroke(color, 2.4));
    label(c, text, r.center, size: size);
  }

  void axes(Canvas c, Rect r, String xLabel, String yLabel) {
    arrow(c, Offset(r.left, r.bottom), Offset(r.left, r.top), faint, 2);
    arrow(c, Offset(r.left, r.bottom), Offset(r.right, r.bottom), faint, 2);
    label(c, yLabel, Offset(r.left - 2, r.top - 8), size: 12);
    label(c, xLabel, Offset(r.right + 4, r.bottom + 10), size: 12);
  }

  @override
  void paint(Canvas c, Size size) {
    final w = size.width, h = size.height;
    switch (type) {
      case 'triangle':
        final a = Offset(w * 0.22, h * 0.82);
        final b = Offset(w * 0.78, h * 0.82);
        final top = Offset(w * 0.22, h * 0.18);
        final path = Path()
          ..moveTo(a.dx, a.dy)
          ..lineTo(b.dx, b.dy)
          ..lineTo(top.dx, top.dy)
          ..close();
        c.drawPath(path, fill(primary.withValues(alpha: 0.16)));
        c.drawPath(path, stroke(primary, 3));
        // Right-angle marker at a.
        c.drawRect(Rect.fromLTWH(a.dx, a.dy - 18, 18, 18), stroke(ink, 1.8));
        label(c, 'a', Offset(a.dx - 16, (a.dy + top.dy) / 2), size: 15);
        label(c, 'b', Offset((a.dx + b.dx) / 2, a.dy + 16), size: 15);
        label(
          c,
          'c',
          Offset((b.dx + top.dx) / 2 + 14, (b.dy + top.dy) / 2),
          size: 15,
        );
        label(
          c,
          'a² + b² = c²',
          Offset(w * 0.62, h * 0.16),
          size: 15,
          color: secondary,
        );
      case 'circle':
        final centre = Offset(w / 2, h / 2);
        final r = math.min(w, h) * 0.38;
        c.drawCircle(centre, r, fill(primary.withValues(alpha: 0.14)));
        c.drawCircle(centre, r, stroke(primary, 3));
        c.drawLine(centre, centre + Offset(r, 0), stroke(secondary, 2.6));
        c.drawLine(
          centre + Offset(-r * 0.7, r * 0.7),
          centre + Offset(r * 0.7, -r * 0.7),
          stroke(tertiary, 2.2),
        );
        c.drawCircle(centre, 3.5, fill(ink));
        label(c, 'r', centre + Offset(r / 2, -14), size: 15, color: secondary);
        label(
          c,
          'd = 2r',
          centre + Offset(-r * 0.45, r * 0.62),
          size: 13,
          color: tertiary,
        );
        label(
          c,
          'C = 2πr',
          Offset(w * 0.82, h * 0.14),
          size: 15,
          color: primary,
        );
        label(c, t('ဗဟို', 'centre'), centre + const Offset(0, 16), size: 11);
      case 'coordinate-graph':
        final r = Rect.fromLTWH(w * 0.16, h * 0.12, w * 0.68, h * 0.72);
        for (var i = 1; i < 4; i++) {
          final x = r.left + r.width * i / 4;
          final y = r.top + r.height * i / 4;
          c.drawLine(
            Offset(x, r.top),
            Offset(x, r.bottom),
            stroke(faint.withValues(alpha: 0.35), 1),
          );
          c.drawLine(
            Offset(r.left, y),
            Offset(r.right, y),
            stroke(faint.withValues(alpha: 0.35), 1),
          );
        }
        axes(c, r, 'x', 'y');
        arrow(
          c,
          Offset(r.left + 8, r.bottom - 12),
          Offset(r.right - 14, r.top + 16),
          primary,
          3.2,
        );
        label(
          c,
          'y = mx + c',
          Offset(w * 0.68, h * 0.2),
          size: 14,
          color: primary,
        );
        label(
          c,
          t('လျှောစောက် m', 'slope m'),
          Offset(w * 0.42, h * 0.78),
          size: 12,
          color: secondary,
        );
      case 'bar-chart':
        final r = Rect.fromLTWH(w * 0.14, h * 0.14, w * 0.72, h * 0.68);
        axes(c, r, t('အမျိုးအစား', 'category'), t('တန်ဖိုး', 'value'));
        const values = [0.45, 0.8, 0.6, 0.95];
        final colors = [primary, secondary, tertiary, primary];
        final bw = r.width / (values.length * 1.7);
        for (var i = 0; i < values.length; i++) {
          final x = r.left + bw * (0.55 + i * 1.7);
          final bh = r.height * values[i];
          c.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(x, r.bottom - bh, bw, bh),
              const Radius.circular(5),
            ),
            fill(colors[i].withValues(alpha: 0.8)),
          );
          label(
            c,
            '${(values[i] * 20).round()}',
            Offset(x + bw / 2, r.bottom - bh - 12),
            size: 12,
          );
          label(c, 'ABCD'[i], Offset(x + bw / 2, r.bottom + 14), size: 12);
        }
      case 'fraction-bar':
        final left = w * 0.1, width = w * 0.8, top = h * 0.3, bh = h * 0.3;
        for (var i = 0; i < 4; i++) {
          final rect = Rect.fromLTWH(left + width * i / 4, top, width / 4, bh);
          c.drawRect(
            rect,
            fill(
              i < 3
                  ? primary.withValues(alpha: 0.75)
                  : faint.withValues(alpha: 0.18),
            ),
          );
          c.drawRect(rect, stroke(ink, 2));
          label(
            c,
            '1/4',
            rect.center,
            size: 13,
            color: i < 3 ? Colors.white : ink,
          );
        }
        label(c, '3/4', Offset(w / 2, top - 24), size: 20, color: primary);
        label(
          c,
          t('အပိုင်း ၄ ပိုင်းထဲမှ ၃ ပိုင်း', '3 of 4 equal parts'),
          Offset(w / 2, top + bh + 26),
          size: 13,
        );
      case 'number-line':
        final y = h * 0.52;
        arrow(c, Offset(w * 0.06, y), Offset(w * 0.94, y), ink, 2.6);
        for (var i = -3; i <= 3; i++) {
          final x = w * (0.5 + i * 0.13);
          c.drawLine(Offset(x, y - 9), Offset(x, y + 9), stroke(ink, 2.2));
          label(
            c,
            '$i',
            Offset(x, y + 26),
            size: 14,
            color: i == 0 ? secondary : ink,
          );
        }
        final px = w * (0.5 + 2 * 0.13);
        c.drawCircle(Offset(px, y), 8, fill(primary));
        label(
          c,
          t('အမှတ် = 2', 'point = 2'),
          Offset(px, y - 30),
          size: 13,
          color: primary,
        );
        label(
          c,
          t('အနုတ်', 'negative'),
          Offset(w * 0.18, y - 30),
          size: 12,
          color: faint,
        );
        label(
          c,
          t('အပေါင်း', 'positive'),
          Offset(w * 0.82, y - 30),
          size: 12,
          color: faint,
        );
      case 'cell':
        final centre = Offset(w / 2, h / 2);
        final outer = Rect.fromCenter(
          center: centre,
          width: w * 0.62,
          height: h * 0.78,
        );
        c.drawOval(outer, fill(tertiary.withValues(alpha: 0.16)));
        c.drawOval(outer, stroke(tertiary, 3));
        c.drawCircle(
          centre + Offset(-w * 0.08, 0),
          h * 0.19,
          fill(primary.withValues(alpha: 0.35)),
        );
        c.drawCircle(
          centre + Offset(-w * 0.08, 0),
          h * 0.19,
          stroke(primary, 2.6),
        );
        // Mitochondria-like ovals.
        for (final d in [
          Offset(w * 0.16, -h * 0.2),
          Offset(w * 0.18, h * 0.18),
          Offset(-w * 0.22, h * 0.24),
        ]) {
          final r = Rect.fromCenter(center: centre + d, width: 44, height: 20);
          c.drawOval(r, fill(secondary.withValues(alpha: 0.5)));
          c.drawOval(r, stroke(secondary, 2));
        }
        label(
          c,
          t('နျူကလိယ', 'nucleus'),
          centre + Offset(-w * 0.08, 0),
          size: 11,
        );
        label(
          c,
          t('ဆဲလ်မြှေး', 'cell membrane'),
          Offset(w * 0.5, h * 0.05),
          size: 12,
          color: tertiary,
        );
        label(
          c,
          t('မိုက်တိုကွန်ဒရီးယား', 'mitochondria'),
          Offset(w * 0.72, h * 0.94),
          size: 11,
          color: secondary,
        );
      case 'atom':
        final centre = Offset(w / 2, h / 2);
        for (final (rx, ry, rot) in [
          (0.4, 0.16, 0.0),
          (0.4, 0.16, 1.05),
          (0.4, 0.16, 2.1),
        ]) {
          c.save();
          c.translate(centre.dx, centre.dy);
          c.rotate(rot);
          c.drawOval(
            Rect.fromCenter(
              center: Offset.zero,
              width: w * rx * 2,
              height: h * ry * 2,
            ),
            stroke(faint, 1.8),
          );
          c.restore();
        }
        c.drawCircle(centre, 17, fill(primary.withValues(alpha: 0.85)));
        label(c, 'p+ n0', centre, size: 11, color: Colors.white);
        for (final a in [0.4, 2.2, 4.0, 5.5]) {
          final p =
              centre + Offset(math.cos(a) * w * 0.34, math.sin(a) * h * 0.34);
          c.drawCircle(p, 8, fill(secondary));
          label(c, 'e-', p, size: 10, color: Colors.white);
        }
        label(
          c,
          t('နျူကလိယ', 'nucleus'),
          centre + const Offset(0, 38),
          size: 12,
          color: primary,
        );
        label(
          c,
          t('အီလက်ထရွန်', 'electron'),
          Offset(w * 0.8, h * 0.1),
          size: 12,
          color: secondary,
        );
      case 'circuit':
        final r = Rect.fromLTWH(w * 0.16, h * 0.2, w * 0.68, h * 0.58);
        c.drawRect(r, stroke(ink, 2.8));
        // Battery on the left side.
        final midY = r.center.dy;
        c.drawRect(Rect.fromLTWH(r.left - 7, midY - 26, 14, 52), fill(primary));
        label(c, '+', Offset(r.left - 18, midY - 22), size: 16, color: primary);
        label(c, '−', Offset(r.left - 18, midY + 22), size: 16, color: primary);
        label(
          c,
          t('ဘက်ထရီ', 'battery'),
          Offset(r.left + 4, r.bottom + 24),
          size: 12,
          color: primary,
        );
        // Lamp on the top side.
        final lamp = Offset(r.center.dx, r.top);
        c.drawCircle(lamp, 20, fill(Colors.amber.withValues(alpha: 0.55)));
        c.drawCircle(lamp, 20, stroke(secondary, 2.8));
        c.drawLine(
          lamp + const Offset(-13, -13),
          lamp + const Offset(13, 13),
          stroke(secondary, 2.2),
        );
        c.drawLine(
          lamp + const Offset(13, -13),
          lamp + const Offset(-13, 13),
          stroke(secondary, 2.2),
        );
        label(
          c,
          t('မီးလုံး', 'lamp'),
          lamp + const Offset(0, -34),
          size: 12,
          color: secondary,
        );
        // Switch on the bottom side.
        final sw = Offset(r.center.dx, r.bottom);
        c.drawCircle(sw + const Offset(-24, 0), 4, fill(ink));
        c.drawCircle(sw + const Offset(24, 0), 4, fill(ink));
        c.drawLine(
          sw + const Offset(-24, 0),
          sw + const Offset(18, -20),
          stroke(tertiary, 3),
        );
        label(
          c,
          t('ခလုတ်', 'switch'),
          sw + const Offset(0, 26),
          size: 12,
          color: tertiary,
        );
        label(
          c,
          'V = IR',
          Offset(w * 0.84, h * 0.12),
          size: 15,
          color: primary,
        );
      case 'water-cycle':
        // Sun, cloud, mountain/ground, sea.
        c.drawCircle(Offset(w * 0.13, h * 0.16), 17, fill(Colors.amber));
        for (var i = 0; i < 8; i++) {
          final a = i * math.pi / 4;
          c.drawLine(
            Offset(w * 0.13 + math.cos(a) * 22, h * 0.16 + math.sin(a) * 22),
            Offset(w * 0.13 + math.cos(a) * 30, h * 0.16 + math.sin(a) * 30),
            stroke(Colors.amber, 2.6),
          );
        }
        final cloud = Offset(w * 0.62, h * 0.18);
        for (final d in [
          const Offset(-30, 6),
          const Offset(0, -8),
          const Offset(30, 6),
        ]) {
          c.drawCircle(cloud + d, 21, fill(faint.withValues(alpha: 0.5)));
        }
        label(c, t('တိမ်', 'cloud'), cloud + const Offset(0, 2), size: 12);
        final ground = Path()
          ..moveTo(w * 0.05, h * 0.88)
          ..lineTo(w * 0.38, h * 0.55)
          ..lineTo(w * 0.58, h * 0.88)
          ..close();
        c.drawPath(ground, fill(tertiary.withValues(alpha: 0.35)));
        c.drawPath(ground, stroke(tertiary, 2.6));
        c.drawRect(
          Rect.fromLTWH(w * 0.58, h * 0.8, w * 0.38, h * 0.12),
          fill(primary.withValues(alpha: 0.5)),
        );
        label(
          c,
          t('ရေ', 'water'),
          Offset(w * 0.77, h * 0.86),
          size: 12,
          color: Colors.white,
        );
        arrow(
          c,
          Offset(w * 0.8, h * 0.76),
          Offset(w * 0.72, h * 0.34),
          primary,
          2.8,
        );
        label(
          c,
          t('အငွေ့ပျံ', 'evaporation'),
          Offset(w * 0.88, h * 0.52),
          size: 11,
          color: primary,
        );
        for (var i = 0; i < 4; i++) {
          final x = w * (0.5 + i * 0.07);
          c.drawLine(
            Offset(x, h * 0.34),
            Offset(x - 6, h * 0.48),
            stroke(secondary, 2.4),
          );
        }
        label(
          c,
          t('မိုးရွာ', 'rain'),
          Offset(w * 0.42, h * 0.42),
          size: 12,
          color: secondary,
        );
      case 'supply-demand':
        final r = Rect.fromLTWH(w * 0.16, h * 0.12, w * 0.66, h * 0.7);
        axes(c, r, 'Q', 'P');
        final dFrom = Offset(r.left + 14, r.top + 18);
        final dTo = Offset(r.right - 16, r.bottom - 14);
        final sFrom = Offset(r.left + 14, r.bottom - 14);
        final sTo = Offset(r.right - 16, r.top + 18);
        arrow(c, dFrom, dTo, primary, 3);
        arrow(c, sFrom, sTo, secondary, 3);
        final e = Offset((dFrom.dx + dTo.dx) / 2, (dFrom.dy + dTo.dy) / 2);
        c.drawCircle(e, 6, fill(tertiary));
        c.drawLine(e, Offset(r.left, e.dy), stroke(faint, 1.6));
        c.drawLine(e, Offset(e.dx, r.bottom), stroke(faint, 1.6));
        label(c, 'E', e + const Offset(14, -12), size: 14, color: tertiary);
        label(
          c,
          t('ဝယ်လိုအား D', 'demand D'),
          dTo + const Offset(-34, 16),
          size: 12,
          color: primary,
        );
        label(
          c,
          t('ရောင်းလိုအား S', 'supply S'),
          sTo + const Offset(-34, -14),
          size: 12,
          color: secondary,
        );
        label(
          c,
          t('ဈေးနှုန်း', 'price'),
          Offset(r.left + 26, r.top - 14),
          size: 11,
        );
        label(
          c,
          t('ပမာဏ', 'quantity'),
          Offset(r.right - 10, r.bottom + 16),
          size: 11,
        );
      case 'compass':
        final centre = Offset(w / 2, h / 2);
        final r = math.min(w, h) * 0.36;
        c.drawCircle(centre, r, fill(primary.withValues(alpha: 0.1)));
        c.drawCircle(centre, r, stroke(faint, 2));
        final star = Path()
          ..moveTo(centre.dx, centre.dy - r)
          ..lineTo(centre.dx + r * 0.18, centre.dy)
          ..lineTo(centre.dx + r, centre.dy)
          ..lineTo(centre.dx, centre.dy + r * 0.18)
          ..lineTo(centre.dx, centre.dy + r)
          ..lineTo(centre.dx - r * 0.18, centre.dy)
          ..lineTo(centre.dx - r, centre.dy)
          ..lineTo(centre.dx, centre.dy - r * 0.18)
          ..close();
        c.drawPath(star, fill(primary.withValues(alpha: 0.55)));
        c.drawPath(star, stroke(primary, 2.2));
        label(
          c,
          t('မြောက် N', 'North N'),
          centre + Offset(0, -r - 16),
          size: 13,
          color: primary,
        );
        label(c, t('တောင် S', 'South S'), centre + Offset(0, r + 16), size: 13);
        label(c, t('အရှေ့ E', 'East E'), centre + Offset(r + 34, 0), size: 13);
        label(
          c,
          t('အနောက် W', 'West W'),
          centre + Offset(-r - 38, 0),
          size: 13,
        );
      case 'wave':
        final midY = h * 0.52, amp = h * 0.26;
        c.drawLine(
          Offset(w * 0.06, midY),
          Offset(w * 0.94, midY),
          stroke(faint, 1.8),
        );
        final path = Path();
        for (var i = 0; i <= 120; i++) {
          final x = w * (0.08 + 0.84 * i / 120);
          final y = midY - math.sin(i / 120 * math.pi * 4) * amp;
          i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
        }
        c.drawPath(path, stroke(primary, 3.2));
        // Wavelength bracket between first two crests.
        final x1 = w * (0.08 + 0.84 / 8), x2 = w * (0.08 + 0.84 * 5 / 8);
        final by = midY - amp - 22;
        c.drawLine(Offset(x1, by), Offset(x2, by), stroke(secondary, 2.2));
        c.drawLine(
          Offset(x1, by - 6),
          Offset(x1, by + 6),
          stroke(secondary, 2.2),
        );
        c.drawLine(
          Offset(x2, by - 6),
          Offset(x2, by + 6),
          stroke(secondary, 2.2),
        );
        label(
          c,
          t('လှိုင်းအလျား λ', 'wavelength λ'),
          Offset((x1 + x2) / 2, by - 16),
          size: 12,
          color: secondary,
        );
        arrow(
          c,
          Offset(w * 0.9, midY),
          Offset(w * 0.9, midY - amp),
          tertiary,
          2.4,
        );
        label(
          c,
          t('အမြင့်', 'amplitude'),
          Offset(w * 0.9, midY + 26),
          size: 11,
          color: tertiary,
        );
      case 'timeline':
        final y = h * 0.55;
        arrow(c, Offset(w * 0.06, y), Offset(w * 0.94, y), primary, 3);
        final events = [
          (0.16, t('အစ', 'start')),
          (0.38, t('ဖြစ်ရပ် ၁', 'event 1')),
          (0.6, t('ဖြစ်ရပ် ၂', 'event 2')),
          (0.82, t('ယခု', 'now')),
        ];
        for (var i = 0; i < events.length; i++) {
          final x = w * events[i].$1;
          c.drawCircle(
            Offset(x, y),
            8,
            fill(i == events.length - 1 ? secondary : primary),
          );
          c.drawLine(Offset(x, y), Offset(x, y - 34), stroke(faint, 1.8));
          label(c, events[i].$2, Offset(x, y - 50), size: 12);
          label(c, '${i + 1}', Offset(x, y + 26), size: 12, color: faint);
        }
        label(
          c,
          t('အတိတ် → အနာဂတ်', 'past → future'),
          Offset(w / 2, h * 0.92),
          size: 12,
          color: secondary,
        );
      case 'food-chain':
        final items = [
          (t('နေရောင်', 'sun'), Colors.amber),
          (t('အပင်', 'plant'), tertiary),
          (t('မြက်စားသူ', 'herbivore'), primary),
          (t('အသားစားသူ', 'carnivore'), secondary),
        ];
        final bw = w * 0.19, bh = h * 0.34, top = h * 0.32;
        for (var i = 0; i < items.length; i++) {
          final x = w * 0.04 + i * (bw + w * 0.055);
          final rect = RRect.fromRectAndRadius(
            Rect.fromLTWH(x, top, bw, bh),
            const Radius.circular(12),
          );
          c.drawRRect(rect, fill(items[i].$2.withValues(alpha: 0.3)));
          c.drawRRect(rect, stroke(items[i].$2, 2.6));
          label(c, items[i].$1, Offset(x + bw / 2, top + bh / 2), size: 12);
          if (i < items.length - 1) {
            arrow(
              c,
              Offset(x + bw + 3, top + bh / 2),
              Offset(x + bw + w * 0.055 - 3, top + bh / 2),
              ink,
              2.6,
            );
          }
        }
        label(
          c,
          t('စွမ်းအင် စီးဆင်းမှု →', 'energy flow →'),
          Offset(w / 2, h * 0.16),
          size: 13,
          color: secondary,
        );
        label(
          c,
          t('ထုတ်လုပ်သူ → စားသုံးသူ', 'producer → consumer'),
          Offset(w / 2, h * 0.86),
          size: 12,
          color: faint,
        );
      case 'essay-structure':
        // Centred blocks, widest in the middle: the body carries the essay.
        final rows = [
          (
            0.56,
            primary,
            t('နိဒါန်း', 'Introduction'),
            t('အဓိကအချက်', 'thesis'),
            '10–15%',
          ),
          (
            0.88,
            secondary,
            t('ကိုယ်ထည်', 'Body'),
            t('အကြောင်းပြချက် + ဥပမာ', 'points + examples'),
            '70–80%',
          ),
          (
            0.68,
            tertiary,
            t('နိဂုံး', 'Conclusion'),
            t('ပြန်လည်ချုပ်ဆိုချက်', 'restate'),
            '10–15%',
          ),
        ];
        for (var i = 0; i < rows.length; i++) {
          final (frac, color, title, sub, share) = rows[i];
          final bw = w * frac;
          final rect = Rect.fromLTWH(
            (w - bw) / 2,
            h * (0.06 + i * 0.32),
            bw,
            h * 0.26,
          );
          box(c, rect, color, '$title · $share\n$sub', size: 12);
          if (i < rows.length - 1) {
            arrow(
              c,
              Offset(w / 2, rect.bottom + 1),
              Offset(w / 2, rect.bottom + h * 0.055),
              faint,
              2,
            );
          }
        }
      case 'sentence-tree':
        final root = Offset(w / 2, h * 0.14);
        box(
          c,
          Rect.fromCenter(center: root, width: w * 0.34, height: h * 0.2),
          primary,
          t('ဝါကျ', 'Sentence'),
          size: 13,
        );
        final parts = [
          (t('S\nကတ္တား', 'S\nSubject'), 'She', primary),
          (t('V\nကြိယာ', 'V\nVerb'), 'reads', secondary),
          (t('O\nကံ', 'O\nObject'), 'a book', tertiary),
        ];
        final bw = w * 0.28;
        for (var i = 0; i < parts.length; i++) {
          final x = w * 0.04 + i * (bw + w * 0.04);
          final rect = Rect.fromLTWH(x, h * 0.46, bw, h * 0.3);
          c.drawLine(
            Offset(root.dx, root.dy + h * 0.1),
            Offset(rect.center.dx, rect.top),
            stroke(faint, 2),
          );
          box(c, rect, parts[i].$3, parts[i].$1, size: 12);
          label(
            c,
            parts[i].$2,
            Offset(rect.center.dx, h * 0.88),
            size: 13,
            color: parts[i].$3,
          );
        }
      case 'paragraph-structure':
        // Left-aligned bars with step numbers: topic → support → example.
        final rows = [
          (0.72, primary, t('အဓိကဝါကျ', 'Topic sentence')),
          (0.96, secondary, t('ထောက်ပံ့အချက်များ', 'Supporting details')),
          (0.82, tertiary, t('ဥပမာ / နိဂုံး', 'Example / conclusion')),
        ];
        for (var i = 0; i < rows.length; i++) {
          final (frac, color, text) = rows[i];
          final rect = Rect.fromLTWH(
            w * 0.02,
            h * (0.07 + i * 0.32),
            w * frac,
            h * 0.25,
          );
          box(c, rect, color, text, size: 12);
          final badge = Offset(rect.left + 16, rect.center.dy);
          c.drawCircle(badge, 11, fill(color));
          label(c, '${i + 1}', badge, size: 12, color: Colors.white);
        }
      case 'grammar-timeline':
        final y = h * 0.52;
        final zones = [
          (primary, t('အတိတ်', 'Past'), 'played', 'yesterday'),
          (secondary, t('ပစ္စုပ္ပန်', 'Present'), 'plays', 'today'),
          (tertiary, t('အနာဂတ်', 'Future'), 'will play', 'tomorrow'),
        ];
        for (var i = 0; i < zones.length; i++) {
          final x0 = w * (0.04 + i * 0.3);
          final x1 = x0 + w * 0.28;
          c.drawLine(Offset(x0, y), Offset(x1, y), stroke(zones[i].$1, 5));
          final cx = (x0 + x1) / 2;
          c.drawCircle(Offset(cx, y), 8, fill(zones[i].$1));
          label(
            c,
            zones[i].$2,
            Offset(cx, y - 34),
            size: 13,
            color: zones[i].$1,
          );
          label(c, zones[i].$3, Offset(cx, y + 30), size: 13);
          label(c, zones[i].$4, Offset(cx, y + 54), size: 11, color: faint);
        }
        arrow(c, Offset(w * 0.93, y), Offset(w * 0.985, y), tertiary, 3);
      case 'venn':
        final r = math.min(w, h) * 0.34;
        final a = Offset(w / 2 - r * 0.55, h * 0.52);
        final b = Offset(w / 2 + r * 0.55, h * 0.52);
        c.drawCircle(a, r, fill(primary.withValues(alpha: 0.28)));
        c.drawCircle(b, r, fill(secondary.withValues(alpha: 0.28)));
        c.drawCircle(a, r, stroke(primary, 2.6));
        c.drawCircle(b, r, stroke(secondary, 2.6));
        label(
          c,
          'A',
          a + Offset(-r * 0.55, -r * 0.72),
          size: 15,
          color: primary,
        );
        label(
          c,
          'B',
          b + Offset(r * 0.55, -r * 0.72),
          size: 15,
          color: secondary,
        );
        label(c, t('A သာ', 'only A'), a + Offset(-r * 0.58, 0), size: 12);
        label(c, t('B သာ', 'only B'), b + Offset(r * 0.58, 0), size: 12);
        label(
          c,
          t('တူညီချက်', 'shared'),
          Offset(w / 2, h * 0.52),
          size: 12,
          color: tertiary,
        );
      case 'flowchart':
        final start = Rect.fromCenter(
          center: Offset(w * 0.34, h * 0.13),
          width: w * 0.34,
          height: h * 0.2,
        );
        final rr = RRect.fromRectAndRadius(start, Radius.circular(h * 0.1));
        c.drawRRect(rr, fill(primary.withValues(alpha: 0.22)));
        c.drawRRect(rr, stroke(primary, 2.4));
        label(c, t('စတင်', 'Start'), start.center, size: 12);
        // Decision diamond.
        final d = Offset(w * 0.34, h * 0.52);
        final diamond = Path()
          ..moveTo(d.dx, d.dy - h * 0.2)
          ..lineTo(d.dx + w * 0.2, d.dy)
          ..lineTo(d.dx, d.dy + h * 0.2)
          ..lineTo(d.dx - w * 0.2, d.dy)
          ..close();
        c.drawPath(diamond, fill(secondary.withValues(alpha: 0.22)));
        c.drawPath(diamond, stroke(secondary, 2.4));
        label(c, t('မှန်သလား?', 'Correct?'), d, size: 12);
        arrow(
          c,
          Offset(d.dx, start.bottom + 1),
          Offset(d.dx, d.dy - h * 0.2 - 1),
          faint,
          2.2,
        );
        // Yes → action box on the right.
        final yes = Rect.fromLTWH(w * 0.66, h * 0.4, w * 0.32, h * 0.24);
        box(c, yes, tertiary, t('ဆက်လုပ်ပါ', 'Continue'), size: 12);
        arrow(
          c,
          Offset(d.dx + w * 0.2 + 1, d.dy),
          Offset(yes.left - 2, d.dy),
          tertiary,
          2.4,
        );
        label(
          c,
          t('ဟုတ်', 'Yes'),
          Offset((d.dx + w * 0.2 + yes.left) / 2, d.dy - 16),
          size: 11,
          color: tertiary,
        );
        // No → check-again box below, looping back up the left side.
        final no = Rect.fromLTWH(w * 0.17, h * 0.8, w * 0.34, h * 0.19);
        box(c, no, primary, t('ပြန်စစ်ပါ', 'Check again'), size: 12);
        arrow(
          c,
          Offset(d.dx, d.dy + h * 0.2 + 1),
          Offset(d.dx, no.top - 2),
          primary,
          2.4,
        );
        label(
          c,
          t('မဟုတ်', 'No'),
          Offset(d.dx + 26, (d.dy + h * 0.2 + no.top) / 2),
          size: 11,
          color: primary,
        );
        final loop = Path()
          ..moveTo(no.left, no.center.dy)
          ..lineTo(w * 0.06, no.center.dy)
          ..lineTo(w * 0.06, d.dy);
        c.drawPath(loop, stroke(faint, 2));
        arrow(
          c,
          Offset(w * 0.06, d.dy),
          Offset(d.dx - w * 0.2 - 2, d.dy),
          faint,
          2,
        );
      case 'pie-chart':
        final centre = Offset(w * 0.3, h * 0.52);
        final r = math.min(w, h) * 0.38;
        final slices = [(0.5, primary), (0.3, secondary), (0.2, tertiary)];
        var startAngle = -math.pi / 2;
        for (var i = 0; i < slices.length; i++) {
          final sweep = slices[i].$1 * math.pi * 2;
          c.drawArc(
            Rect.fromCircle(center: centre, radius: r),
            startAngle,
            sweep,
            true,
            fill(slices[i].$2.withValues(alpha: 0.8)),
          );
          c.drawArc(
            Rect.fromCircle(center: centre, radius: r),
            startAngle,
            sweep,
            true,
            stroke(ink, 1.6),
          );
          final mid = startAngle + sweep / 2;
          label(
            c,
            '${(slices[i].$1 * 100).round()}%',
            centre + Offset(math.cos(mid) * r * 0.62, math.sin(mid) * r * 0.62),
            size: 13,
            color: Colors.white,
          );
          startAngle += sweep;
          // Legend row on the right.
          final ly = h * (0.28 + i * 0.24);
          c.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(w * 0.58, ly - 9, 18, 18),
              const Radius.circular(4),
            ),
            fill(slices[i].$2.withValues(alpha: 0.8)),
          );
          label(
            c,
            '${t('အမျိုးအစား', 'Group')} ${'ABC'[i]}',
            Offset(w * 0.63, ly),
            size: 12,
            center: false,
          );
        }
    }
  }

  @override
  bool shouldRepaint(_DiagramPainter old) =>
      old.type != type ||
      old.mm != mm ||
      old.primary != primary ||
      old.ink != ink;
}
