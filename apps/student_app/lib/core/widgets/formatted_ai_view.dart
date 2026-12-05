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
    // Convert \frac{A}{B} to (A ÷ B)
    for (var i = 0; i < 4; i++) {
      s = s.replaceAllMapped(RegExp(r'\\frac\{([^{}]*)\}\{([^{}]*)\}'), (m) => '(${m.group(1)} ÷ ${m.group(2)})');
    }
    s = s.replaceAllMapped(RegExp(r'\\text\{([^{}]*)\}'), (m) => m.group(1) ?? '');
    s = s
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
    return s;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = accentColor ?? DarbTheme.primaryBlue;
    final baseColor = isDark ? const Color(0xFFEAF3FB) : const Color(0xFF17324D);
    final cleaned = sanitizeLatexAndHtml(content);
    final blocks = _parseBlocks(cleaned);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showCopyButton && cleaned.trim().isNotEmpty)
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton.icon(
              style: TextButton.styleFrom(visualDensity: VisualDensity.compact, foregroundColor: accent),
              onPressed: () {
                Clipboard.setData(ClipboardData(text: _stripMarkdown(cleaned)));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('تم نسخ النص المنسّق بنجاح')),
                );
              },
              icon: const Icon(Icons.copy_rounded, size: 16),
              label: const Text('نسخ', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
            ),
          ),
        ...blocks.map((b) => _buildBlock(context, b, accent, baseColor, isDark)),
      ],
    );
  }

  Widget _buildBlock(BuildContext context, _MdBlock b, Color accent, Color baseColor, bool isDark) {
    switch (b.type) {
      case _BlockType.callout:
        return Container(
          margin: const EdgeInsets.symmetric(vertical: 8),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: (b.calloutColor ?? accent).withValues(alpha: isDark ? 0.16 : 0.08),
            borderRadius: BorderRadius.circular(14),
            border: Border(
              right: BorderSide(color: b.calloutColor ?? accent, width: 4),
              top: BorderSide(color: (b.calloutColor ?? accent).withValues(alpha: 0.2)),
              left: BorderSide(color: (b.calloutColor ?? accent).withValues(alpha: 0.2)),
              bottom: BorderSide(color: (b.calloutColor ?? accent).withValues(alpha: 0.2)),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(b.calloutIcon ?? Icons.lightbulb_rounded, color: b.calloutColor ?? accent, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      b.prefix,
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: fontSize, color: b.calloutColor ?? accent),
                    ),
                  ),
                ],
              ),
              if (b.text.trim().isNotEmpty) ...[
                const SizedBox(height: 6),
                _richLine(b.text, baseColor, fontSize - 0.3, FontWeight.normal, b.calloutColor ?? accent),
              ],
            ],
          ),
        );
      case _BlockType.heading:
        return Container(
          margin: const EdgeInsets.only(top: 12, bottom: 6),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: isDark ? 0.18 : 0.09),
            borderRadius: BorderRadius.circular(10),
            border: Border(right: BorderSide(color: accent, width: 4)),
          ),
          child: _richLine(b.text, baseColor, fontSize + 1.5, FontWeight.w800, accent),
        );
      case _BlockType.bullet:
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 8, left: 8, right: 4),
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
                margin: const EdgeInsets.only(top: 2, left: 8, right: 2),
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
          child: SelectableText(
            b.text.trim(),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: fontSize + 1,
              fontWeight: FontWeight.w700,
              height: 1.7,
              color: isDark ? const Color(0xFF90CAF9) : DarbTheme.deepBlue,
            ),
          ),
        );
      case _BlockType.table:
        if (b.tableRows.isEmpty) return const SizedBox.shrink();
        final headers = b.tableRows.first;
        final dataRows = b.tableRows.length > 1 ? b.tableRows.sublist(1) : <List<String>>[];
        return Container(
          margin: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: accent.withValues(alpha: 0.25)),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              ...dataRows.asMap().entries.map((entry) {
                final idx = entry.key;
                final row = entry.value;
                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  color: idx.isEven
                      ? (isDark ? const Color(0xFF132940) : const Color(0xFFF8FBFF))
                      : (isDark ? const Color(0xFF0F2033) : Colors.white),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: List.generate(row.length, (c) {
                      final h = c < headers.length ? headers[c] : '';
                      final v = row[c];
                      if (v.trim().isEmpty) return const SizedBox.shrink();
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: RichText(
                          text: TextSpan(
                            style: TextStyle(fontSize: fontSize - 0.5, height: 1.5, color: baseColor),
                            children: [
                              if (h.isNotEmpty)
                                TextSpan(text: '$h: ', style: TextStyle(fontWeight: FontWeight.w800, color: accent)),
                              ..._inlineSpans(v, baseColor, fontSize - 0.5, FontWeight.normal, accent),
                            ],
                          ),
                        ),
                      );
                    }),
                  ),
                );
              }),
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
    return SelectableText.rich(
      TextSpan(
        style: TextStyle(fontSize: size, height: 1.75, fontWeight: weight, color: baseColor),
        children: _inlineSpans(text, baseColor, size, weight, accent),
      ),
    );
  }

  List<TextSpan> _inlineSpans(String input, Color baseColor, double size, FontWeight weight, Color accent) {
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
      if (line.isEmpty) {
        i++;
        continue;
      }
      if (line.startsWith('>')) {
        final buf = StringBuffer(line.replaceFirst(RegExp(r'^>\s*'), ''));
        i++;
        while (i < lines.length && lines[i].trim().startsWith('>')) {
          buf.writeln();
          buf.write(lines[i].trim().replaceFirst(RegExp(r'^>\s*'), ''));
          i++;
        }
        blocks.add(_MdBlock(
          _BlockType.callout,
          prefix: 'ملاحظة وتوضيح مهم',
          text: buf.toString(),
          calloutColor: Colors.deepPurpleAccent,
          calloutIcon: Icons.school_rounded,
        ));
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
        blocks.add(_MdBlock(_BlockType.codeOrFormula, text: buf.toString()));
        continue;
      }
      if (line.startsWith('|') && line.endsWith('|')) {
        final rows = <List<String>>[];
        while (i < lines.length && lines[i].trim().startsWith('|')) {
          final rowLine = lines[i].trim();
          final isSep = RegExp(r'^\|[\s\-:|]+\|$').hasMatch(rowLine);
          if (!isSep) {
            final cells = rowLine.substring(1, rowLine.length - 1).split('|').map((e) => e.trim()).toList();
            rows.add(cells);
          }
          i++;
        }
        if (rows.isNotEmpty) blocks.add(_MdBlock(_BlockType.table, tableRows: rows));
        continue;
      }
      if (line.startsWith('#')) {
        final title = line.replaceFirst(RegExp(r'^#+\s*'), '');
        if (title.contains('دردشة') || title.contains('تعريف') || title.contains('توضيح') || title.contains('تنبيه') || title.contains('امتحان')) {
          final bodyBuf = StringBuffer();
          i++;
          while (i < lines.length && lines[i].trim().isNotEmpty && !lines[i].trim().startsWith('#')) {
            if (bodyBuf.isNotEmpty) bodyBuf.writeln();
            bodyBuf.write(lines[i].trim());
            i++;
          }
          blocks.add(_MdBlock(
            _BlockType.callout,
            prefix: title,
            text: bodyBuf.toString(),
            calloutColor: title.contains('امتحان') ? Colors.amber.shade700 : Colors.deepPurple,
            calloutIcon: title.contains('تعريف') ? Icons.menu_book_rounded : Icons.school_rounded,
          ));
          continue;
        }
        blocks.add(_MdBlock(_BlockType.heading, text: title));
        i++;
        continue;
      }
      if (RegExp(r'^[-•*]\s+').hasMatch(line)) {
        blocks.add(_MdBlock(_BlockType.bullet, text: line.replaceFirst(RegExp(r'^[-•*]\s+'), '')));
        i++;
        continue;
      }
      final numMatch = RegExp(r'^(\d+)[\)\.]\s+(.*)$').firstMatch(line);
      if (numMatch != null) {
        blocks.add(_MdBlock(_BlockType.numbered, prefix: numMatch.group(1)!, text: numMatch.group(2)!));
        i++;
        continue;
      }
      if (line.contains('=') && line.length < 70 && !line.contains('http')) {
        blocks.add(_MdBlock(_BlockType.codeOrFormula, text: line));
        i++;
        continue;
      }
      blocks.add(_MdBlock(_BlockType.paragraph, text: line));
      i++;
    }
    return blocks;
  }

  String _stripMarkdown(String raw) {
    return raw.replaceAll('**', '').replaceAll('## ', '').replaceAll('### ', '').replaceAll('```', '');
  }
}

enum _BlockType { heading, bullet, numbered, codeOrFormula, table, callout, paragraph }

class _MdBlock {
  final _BlockType type;
  final String text;
  final String prefix;
  final List<List<String>> tableRows;
  final Color? calloutColor;
  final IconData? calloutIcon;

  _MdBlock(
    this.type, {
    this.text = '',
    this.prefix = '',
    this.tableRows = const [],
    this.calloutColor,
    this.calloutIcon,
  });
}
