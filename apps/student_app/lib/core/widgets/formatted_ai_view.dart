import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/darb_theme.dart';

class FormattedAiView extends StatelessWidget {
  final String content;
  final Color? accentColor;
  final bool showCopyButton;
  final double fontSize;

  const FormattedAiView({
    super.key,
    required this.content,
    this.accentColor,
    this.showCopyButton = true,
    this.fontSize = 15,
  });

  static String sanitizeLatexAndHtml(String raw) {
    var s = raw.replaceAll('\r\n', '\n');
    s = s.replaceAll('<br>', '\n').replaceAll('<br/>', '\n').replaceAll('<br />', '\n');
    s = s.replaceAll(RegExp(r'^-{3,}$', multiLine: true), '');
    for (var i = 0; i < 4; i++) {
      s = s.replaceAllMapped(RegExp(r'\\frac\{([^{}]*)\}\{([^{}]*)\}'), (m) => '(${m.group(1)} ÷ ${m.group(2)})');
    }
    s = s.replaceAllMapped(RegExp(r'\\text\{([^{}]*)\}'), (m) => m.group(1) ?? '');
    return s
        .replaceAll(r'\[', '')
        .replaceAll(r'\]', '')
        .replaceAll(r'\(', '')
        .replaceAll(r'\)', '')
        .replaceAll(r'\times', '×')
        .replaceAll(r'\cdot', '×')
        .replaceAll(r'\div', '÷')
        .replaceAll(r'\Delta', 'Δ')
        .replaceAll(r'\omega', 'ω')
        .replaceAll(r'\theta', 'θ')
        .replaceAll(r'\pi', 'π')
        .replaceAll(r'\approx', '≈')
        .replaceAll(r'\leq', '≤')
        .replaceAll(r'\geq', '≥');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = accentColor ?? DarbTheme.primaryBlue;
    final baseColor = isDark ? const Color(0xFFEAF3FB) : const Color(0xFF17324D);
    final cleaned = sanitizeLatexAndHtml(content);
    final blocks = _parseBlocks(cleaned).where((b) => b.text.trim().isNotEmpty || b.rows.isNotEmpty).toList();

    return SelectionArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showCopyButton && cleaned.trim().isNotEmpty)
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton.icon(
                style: TextButton.styleFrom(visualDensity: VisualDensity.compact, foregroundColor: accent),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: cleaned.replaceAll('**', '').replaceAll('## ', '')));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('تم نسخ النص المنسّق بنجاح')),
                  );
                },
                icon: const Icon(Icons.copy_rounded, size: 16),
                label: const Text('نسخ', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
              ),
            ),
          ...blocks.map((b) => _buildBlock(b, accent, baseColor, isDark)),
        ],
      ),
    );
  }

  Widget _buildBlock(_MdBlock b, Color accent, Color baseColor, bool isDark) {
    switch (b.type) {
      case _BlockType.callout:
        final cColor = b.calloutColor ?? const Color(0xFF5E35B1);
        return Container(
          margin: const EdgeInsets.symmetric(vertical: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: cColor.withValues(alpha: isDark ? 0.18 : 0.06),
            borderRadius: BorderRadius.circular(16),
            border: Border(
              right: BorderSide(color: cColor, width: 4),
              top: BorderSide(color: cColor.withValues(alpha: 0.22)),
              left: BorderSide(color: cColor.withValues(alpha: 0.22)),
              bottom: BorderSide(color: cColor.withValues(alpha: 0.22)),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 14,
                    backgroundColor: cColor.withValues(alpha: 0.14),
                    child: Icon(b.calloutIcon ?? Icons.school_rounded, color: cColor, size: 16),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      b.prefix,
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: fontSize, color: cColor),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              _richLine(b.text, baseColor, fontSize - 0.3, FontWeight.normal, cColor),
            ],
          ),
        );
      case _BlockType.heading:
        return Container(
          margin: const EdgeInsets.only(top: 14, bottom: 6),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: isDark ? 0.18 : 0.08),
            borderRadius: BorderRadius.circular(10),
            border: Border(right: BorderSide(color: accent, width: 4)),
          ),
          child: _richLine(b.text, isDark ? Colors.white : DarbTheme.deepBlue, fontSize + 1.5, FontWeight.w800, accent),
        );
      case _BlockType.subheading:
        return Padding(
          padding: const EdgeInsets.only(top: 10, bottom: 4),
          child: _richLine(b.text, accent, fontSize + 0.5, FontWeight.w800, accent),
        );
      case _BlockType.bullet:
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 9, left: 8, right: 4),
                width: 7,
                height: 7,
                decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
              ),
              Expanded(child: _richLine(b.text, baseColor, fontSize, FontWeight.normal, accent)),
            ],
          ),
        );
      case _BlockType.numbered:
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 3, left: 8, right: 2),
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(color: accent.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(6)),
                child: Text(b.prefix, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: accent)),
              ),
              Expanded(child: _richLine(b.text, baseColor, fontSize, FontWeight.normal, accent)),
            ],
          ),
        );
      case _BlockType.codeOrFormula:
        return Container(
          margin: const EdgeInsets.symmetric(vertical: 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF0E233A) : const Color(0xFFF0F7FF),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: accent.withValues(alpha: 0.35)),
          ),
          child: Text(
            b.text.trim(),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: fontSize + 0.5,
              fontWeight: FontWeight.w700,
              height: 1.7,
              color: isDark ? const Color(0xFF90CAF9) : DarbTheme.deepBlue,
            ),
          ),
        );
      case _BlockType.table:
        if (b.rows.isEmpty) return const SizedBox.shrink();
        final headers = b.rows.first;
        final dataRows = b.rows.length > 1 ? b.rows.sublist(1) : <List<String>>[];
        return Container(
          margin: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: isDark ? const Color(0xFF28486A) : const Color(0xFFD5E4F3)),
          ),
          clipBehavior: Clip.antiAlias,
          child: Table(
            border: TableBorder.symmetric(
              inside: BorderSide(color: isDark ? const Color(0xFF233E5C) : const Color(0xFFE5EFF8)),
            ),
            children: [
              TableRow(
                decoration: BoxDecoration(color: isDark ? const Color(0xFF1B3552) : const Color(0xFFEAF3FB)),
                children: headers
                    .map((h) => Padding(
                          padding: const EdgeInsets.all(10),
                          child: Text(h, textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w800, fontSize: fontSize - 1, color: isDark ? Colors.white : DarbTheme.deepBlue)),
                        ))
                    .toList(),
              ),
              ...dataRows.map(
                (r) => TableRow(
                  children: List.generate(headers.length, (idx) {
                    final cell = idx < r.length ? r[idx] : '';
                    return Padding(
                      padding: const EdgeInsets.all(10),
                      child: Text(cell, textAlign: TextAlign.center, style: TextStyle(fontSize: fontSize - 1.2, color: baseColor)),
                    );
                  }),
                ),
              ),
            ],
          ),
        );
      case _BlockType.paragraph:
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: _richLine(b.text, baseColor, fontSize, FontWeight.normal, accent),
        );
    }
  }

  Widget _richLine(String text, Color baseColor, double size, FontWeight weight, Color accent) {
    return Text.rich(
      TextSpan(
        style: TextStyle(fontSize: size, height: 1.75, fontWeight: weight, color: baseColor),
        children: _inlineSpans(text, accent),
      ),
    );
  }

  List<TextSpan> _inlineSpans(String input, Color accent) {
    final spans = <TextSpan>[];
    final clean = input.replaceAll('`', '');
    final regex = RegExp(r'\*\*(.+?)\*\*|\*(.+?)\*');
    int last = 0;
    for (final m in regex.allMatches(clean)) {
      if (m.start > last) spans.add(TextSpan(text: clean.substring(last, m.start)));
      final boldTxt = m.group(1);
      final italicTxt = m.group(2);
      if (boldTxt != null) {
        spans.add(TextSpan(text: boldTxt, style: TextStyle(fontWeight: FontWeight.w800, color: accent)));
      } else if (italicTxt != null) {
        spans.add(TextSpan(text: italicTxt, style: const TextStyle(fontStyle: FontStyle.italic)));
      }
      last = m.end;
    }
    if (last < clean.length) spans.add(TextSpan(text: clean.substring(last)));
    return spans;
  }

  List<_MdBlock> _parseBlocks(String raw) {
    final lines = raw.split('\n');
    final blocks = <_MdBlock>[];
    int i = 0;
    while (i < lines.length) {
      final line = lines[i].trim();
      if (line.isEmpty) { i++; continue; }
      if (line.startsWith('>')) {
        final buf = StringBuffer(line.replaceFirst(RegExp(r'^>\s*'), ''));
        i++;
        while (i < lines.length && lines[i].trim().startsWith('>')) {
          buf.writeln();
          buf.write(lines[i].trim().replaceFirst(RegExp(r'^>\s*'), ''));
          i++;
        }
        var txt = buf.toString().trim();
        String title = 'ملاحظة وتوضيح مهم';
        if (txt.contains('دردشة أستاذ')) {
          final firstNl = txt.indexOf('\n');
          if (firstNl > 0) {
            title = txt.substring(0, firstNl).replaceAll('*', '').trim();
            txt = txt.substring(firstNl + 1).trim();
          } else {
            title = 'دردشة أستاذ';
            txt = txt.replaceFirst(RegExp(r'\*{0,2}دردشة أستاذ:?\*{0,2}\s*'), '').trim();
          }
        }
        if (txt.isNotEmpty) {
          blocks.add(_MdBlock(
            _BlockType.callout,
            prefix: title,
            text: txt,
            calloutColor: const Color(0xFF5E35B1),
            calloutIcon: Icons.school_rounded,
          ));
        }
        continue;
      }
      if (line.startsWith('```')) {
        final buf = StringBuffer();
        i++;
        while (i < lines.length && !lines[i].trim().startsWith('```')) {
          buf.writeln(lines[i]);
          i++;
        }
        i++;
        if (buf.toString().trim().isNotEmpty) {
          blocks.add(_MdBlock(_BlockType.codeOrFormula, text: buf.toString()));
        }
        continue;
      }
      if (line.startsWith('|') && line.endsWith('|')) {
        final rows = <List<String>>[];
        while (i < lines.length && lines[i].trim().startsWith('|')) {
          final rowLine = lines[i].trim();
          if (!RegExp(r'^\|[\s\-:|]+\|$').hasMatch(rowLine) && rowLine.length >= 2) {
            rows.add(rowLine.substring(1, rowLine.length - 1).split('|').map((e) => e.trim()).toList());
          }
          i++;
        }
        if (rows.isNotEmpty) blocks.add(_MdBlock(_BlockType.table, rows: rows));
        continue;
      }
      if (line.startsWith('### ')) {
        blocks.add(_MdBlock(_BlockType.subheading, text: line.substring(4)));
        i++; continue;
      }
      if (line.startsWith('## ') || line.startsWith('# ')) {
        blocks.add(_MdBlock(_BlockType.heading, text: line.replaceFirst(RegExp(r'^#{1,3}\s*'), '')));
        i++; continue;
      }
      if (line.startsWith('- ') || line.startsWith('* ') || line.startsWith('• ')) {
        blocks.add(_MdBlock(_BlockType.bullet, text: line.substring(2).trim()));
        i++; continue;
      }
      final numMatch = RegExp(r'^(\d+)[\.\)]\s+(.+)$').firstMatch(line);
      if (numMatch != null) {
        blocks.add(_MdBlock(_BlockType.numbered, prefix: numMatch.group(1)!, text: numMatch.group(2)!));
        i++; continue;
      }
      blocks.add(_MdBlock(_BlockType.paragraph, text: line));
      i++;
    }
    return blocks;
  }
}

enum _BlockType { heading, subheading, bullet, numbered, codeOrFormula, table, callout, paragraph }

class _MdBlock {
  final _BlockType type;
  final String text;
  final String prefix;
  final List<List<String>> rows;
  final Color? calloutColor;
  final IconData? calloutIcon;
  _MdBlock(this.type, {this.text = '', this.prefix = '', this.rows = const [], this.calloutColor, this.calloutIcon});
}
