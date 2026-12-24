import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app/strings.dart';

/// Shows [code], with a button that copies it.
class CodeBlock extends StatefulWidget {
  const CodeBlock(this.code, {super.key, required this.copyLabel});

  final String code;
  final String copyLabel;

  @override
  State<CodeBlock> createState() => _CodeBlockState();
}

class _CodeBlockState extends State<CodeBlock> {
  /// What is on the clipboard, as far as this knows.
  String? _copied;

  Future<void> _copy() async {
    final code = widget.code;
    await Clipboard.setData(ClipboardData(text: code));
    if (mounted) setState(() => _copied = code);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isCopied = _copied == widget.code;
    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            child: Text(
              widget.code,
              textDirection: TextDirection.ltr,
              style: Theme.of(context).textTheme.bodySmall!.copyWith(
                fontFamily: 'monospace',
                fontFamilyFallback: const ['Consolas', 'Menlo', 'Courier New'],
              ),
            ),
          ),
          Semantics(
            liveRegion: isCopied,
            child: TextButton.icon(
              icon: Icon(isCopied ? Icons.check : Icons.copy),
              label: Text(
                isCopied ? AppStrings.of(context).copied : widget.copyLabel,
              ),
              onPressed: _copy,
            ),
          ),
        ],
      ),
    );
  }
}
