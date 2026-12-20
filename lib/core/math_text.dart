import 'package:flutter/material.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'config.dart';

class MathTextWidget extends StatelessWidget {
  final String rawText;
  final TextStyle? textStyle;
  final TextAlign? textAlign;
  final AlignmentGeometry alignment;

  const MathTextWidget({
    Key? key,
    required this.rawText,
    this.textStyle,
    this.textAlign,
    this.alignment = Alignment.centerLeft,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final defaultStyle =
        Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 16, height: 1.5);
    final mergedStyle = defaultStyle?.merge(textStyle) ?? textStyle;

    final baseInlineSize = mergedStyle?.fontSize ?? 16;
    final inlineStyle = mergedStyle?.copyWith(fontSize: baseInlineSize + 1);

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxInlineMathWidth = constraints.maxWidth * 1.0;

        final blockPattern = RegExp(
          r'(\$\$[^\$]+\$\$|££[\s\S]*?££)',
          multiLine: true,
          dotAll: true,
        );

        final parts = rawText.split(blockPattern);
        final blockMatches = blockPattern.allMatches(rawText).toList();

        final List<Widget> children = [];

        for (int i = 0; i < parts.length; i++) {
          final textPart = parts[i];
          if (textPart.isNotEmpty) {
            children.add(_buildInlineText(textPart, inlineStyle, textAlign, maxInlineMathWidth));
          }

          if (i < blockMatches.length) {
            final match = blockMatches[i];
            final content = match.group(0)!;

            if (content.startsWith(r'$$')) {
              final math = content.substring(2, content.length - 2).trim();
              children.add(Container(
                width: double.infinity,
                margin: const EdgeInsets.symmetric(vertical: 8),
                alignment: Alignment.center,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: _buildDisplayMath(math, mergedStyle),
                ),
              ));
            } else if (content.startsWith('££')) {
              final imgContent = content.substring(2, content.length - 2).trim();
              children.add(_buildImageWidget(imgContent));
            }
          }
        }

        return Container(
          width: double.infinity,
          alignment: alignment,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: children,
          ),
        );
      },
    );
  }

  Widget _buildDisplayMath(String math, TextStyle? style) {
    try {
      return Math.tex(math,
          mathStyle: MathStyle.display, textStyle: style?.copyWith(fontSize: 18));
    } catch (_) {
      return Text(math, style: style?.copyWith(fontSize: 18), textAlign: TextAlign.center);
    }
  }

  Widget _buildInlineText(
      String text, TextStyle? style, TextAlign? textAlign, double maxMathWidth) {
    final inlinePattern = RegExp(r'\$[^$]+\$');
    final parts = text.split(inlinePattern);
    final matches = inlinePattern.allMatches(text).toList();

    final List<InlineSpan> spans = [];

    for (int i = 0; i < parts.length; i++) {
      if (parts[i].isNotEmpty) {
        spans.add(TextSpan(text: parts[i], style: style));
      }

      if (i < matches.length) {
        final mathStr = matches[i].group(0)!;
        final math = mathStr.substring(1, mathStr.length - 1).trim();

        Widget mathWidget;
        try {
          mathWidget = Math.tex(math, mathStyle: MathStyle.text, textStyle: style);
        } catch (_) {
          mathWidget = Text(math, style: style);
        }

        spans.add(WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxMathWidth),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: mathWidget,
            ),
          ),
        ));
      }
    }

    return Text.rich(TextSpan(children: spans), textAlign: textAlign);
  }

  Widget _buildImageWidget(String source) {
    if (source.isEmpty) return const SizedBox.shrink();
    final trimmedSource = source.trim();
    if (trimmedSource.startsWith('http://') || trimmedSource.startsWith('https://')) {
      return _networkImage(trimmedSource);
    }
    if (trimmedSource.startsWith('assets/')) {
      return _assetImage(trimmedSource);
    }
    final base = '${AppConfig.baseUrl}/assets/images/';
    return _networkImage('$base$trimmedSource');
  }

  Widget _networkImage(String url) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 10),
      child: CachedNetworkImage(
        imageUrl: url,
        fit: BoxFit.contain,
        placeholder: (_, __) => const Center(child: CircularProgressIndicator()),
        errorWidget: (_, __, ___) => const Icon(Icons.broken_image, size: 40),
      ),
    );
  }

  Widget _assetImage(String assetPath) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 10),
      child: Image.asset(
        assetPath,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => const Icon(Icons.broken_image, size: 40),
      ),
    );
  }
}