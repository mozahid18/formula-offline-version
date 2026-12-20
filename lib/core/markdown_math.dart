import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import 'package:markdown/markdown.dart' as md;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';
import 'config.dart';

class InlineMathSyntax extends md.InlineSyntax {
  InlineMathSyntax() : super(r'\$(?!\$)(.+?)\$');
  @override
  bool onMatch(md.InlineParser parser, Match match) {
    final content = match.group(1);
    final element = md.Element.text('math_inline', content ?? '');
    parser.addNode(element);
    return true;
  }
}

class InlineDisplayMathSyntax extends md.InlineSyntax {
  InlineDisplayMathSyntax() : super(r'\$\$(.+?)\$\$');
  @override
  bool onMatch(md.InlineParser parser, Match match) {
    final content = match.group(1);
    final element = md.Element.text('math_block', content ?? '');
    parser.addNode(element);
    return true;
  }
}

class MathBlockSyntax extends md.BlockSyntax {
  @override
  RegExp get pattern => RegExp(r'^\$\$\s*$');
  @override
  md.Node parse(md.BlockParser parser) {
    parser.advance();
    final lines = <String>[];
    while (!parser.isDone) {
      final lineContent = parser.current.content;
      if (RegExp(r'^\$\$\s*$').hasMatch(lineContent)) {
        parser.advance();
        break;
      }
      lines.add(lineContent);
      parser.advance();
    }
    return md.Element('math_block', [md.Text(lines.join('\n').trimRight())]);
  }
}

class ImageBlockSyntax extends md.BlockSyntax {
  @override
  RegExp get pattern => RegExp(r'^££\s*$');
  @override
  md.Node parse(md.BlockParser parser) {
    parser.advance();
    final lines = <String>[];
    while (!parser.isDone) {
      final lineContent = parser.current.content;
      if (RegExp(r'^££\s*$').hasMatch(lineContent)) {
        parser.advance();
        break;
      }
      lines.add(lineContent);
      parser.advance();
    }
    return md.Element('image_block', [md.Text(lines.join('\n').trim())]);
  }
}

class InlineMathBuilder extends MarkdownElementBuilder {
  @override
  Widget? visitElementAfter(md.Element element, TextStyle? preferredStyle) {
    final tex = element.textContent;
    try {
      return Math.tex(tex, mathStyle: MathStyle.text, textStyle: preferredStyle?.copyWith(fontSize: 16));
    } catch (_) {
      return Text(tex, style: preferredStyle);
    }
  }
}

class BlockMathBuilder extends MarkdownElementBuilder {
  @override
  Widget? visitElementAfter(md.Element element, TextStyle? preferredStyle) {
    final tex = element.textContent;
    try {
      return Container(
        width: double.infinity,
        alignment: Alignment.center,
        margin: const EdgeInsets.symmetric(vertical: 10),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Math.tex(tex,
              mathStyle: MathStyle.display, textStyle: preferredStyle?.copyWith(fontSize: 18)),
        ),
      );
    } catch (_) {
      return Container(
        width: double.infinity,
        alignment: Alignment.center,
        margin: const EdgeInsets.symmetric(vertical: 10),
        child: Text(tex, style: preferredStyle),
      );
    }
  }
}

class ImageBlockBuilder extends MarkdownElementBuilder {
  @override
  Widget? visitElementAfter(md.Element element, TextStyle? preferredStyle) {
    final source = element.textContent.trim();
    if (source.isEmpty) return null;

    if (source.startsWith('http://') || source.startsWith('https://')) {
      return _buildNetworkImage(source);
    }
    if (source.startsWith('assets/')) {
      return _buildAssetImage(source);
    }
    final base = '${AppConfig.baseUrl}/assets/images/';
    return _buildNetworkImage('$base$source');
  }

  Widget _buildNetworkImage(String url) {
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

  Widget _buildAssetImage(String assetPath) {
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

class MarkdownMathWidget extends StatelessWidget {
  final String rawMarkdownData;
  final TextStyle? baseTextStyle;
  final bool enableLinkTap;

  const MarkdownMathWidget({
    Key? key,
    required this.rawMarkdownData,
    this.baseTextStyle,
    this.enableLinkTap = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final defaultPstyle = Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 16, height: 1.5);
    final pStyle = defaultPstyle?.merge(baseTextStyle) ?? baseTextStyle;

    final styleSheet = MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
      p: pStyle,
      listBullet: pStyle,
      code: const TextStyle(backgroundColor: Colors.transparent),
    );

    return MarkdownBody(
      data: rawMarkdownData,
      selectable: !enableLinkTap,
      onTapLink: enableLinkTap
          ? (text, href, title) async {
              if (href == null) return;
              final uri = Uri.tryParse(href);
              if (uri == null) return;
              try {
                if (await canLaunchUrl(uri)) {
                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                }
              } catch (_) {}
            }
          : null,
      extensionSet: md.ExtensionSet(
        [
          ...md.ExtensionSet.gitHubFlavored.blockSyntaxes,
          MathBlockSyntax(),
          ImageBlockSyntax(),
        ],
        [
          ...md.ExtensionSet.gitHubFlavored.inlineSyntaxes,
          InlineDisplayMathSyntax(),
          InlineMathSyntax(),
        ],
      ),
      builders: {
        'math_inline': InlineMathBuilder(),
        'math_block': BlockMathBuilder(),
        'image_block': ImageBlockBuilder(),
      },
      styleSheet: styleSheet,
    );
  }
}