import 'dart:convert';

import 'package:flutter/material.dart';

import '../../native_session/native_session.dart';

/// iOS work-log rendering of one native turn, modeled on T3 Code / Paseo /
/// Orca: every reasoning block, tool call and assistant text block is a row in
/// native order. Tool rows collapse to "icon + verb + target" and expand to
/// the full input and output. Android keeps [NativeTurnBody].
class IosNativeTurnBody extends StatelessWidget {
  const IosNativeTurnBody({
    super.key,
    required this.turn,
    required this.textBuilder,
    this.labels = const NativeTurnLabels(),
    this.contentLoader,
    this.previewText = '',
  });

  final NativeSessionTurn turn;
  final Widget Function(BuildContext, String) textBuilder;
  final NativeTurnLabels labels;
  final Future<NativeContentPage> Function(String cursor)? contentLoader;
  final String previewText;

  @override
  Widget build(BuildContext context) {
    final chinese = Localizations.localeOf(context).languageCode == 'zh';
    final rows = iosTurnRows(turn, chinese: chinese);
    final answer = turn.answerText;
    final status = turn.effectiveStatus;
    final attention =
        status == NativeSessionStatus.failed ||
        status == NativeSessionStatus.aborted ||
        status == NativeSessionStatus.unknown;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          liveRegion: true,
          child: Text(
            labels.status(status),
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: attention ? Theme.of(context).colorScheme.error : null,
            ),
          ),
        ),
        if (turn.inlineWindow)
          Text(labels.latestWindow)
        else if (turn.readCursor != null) ...[
          Text(labels.preview),
          if (answer.isEmpty && previewText.isNotEmpty)
            SelectionArea(child: textBuilder(context, previewText)),
        ],
        if (turn.readCursor != null)
          TextButton(
            key: const ValueKey('native-read-original'),
            onPressed: contentLoader == null
                ? null
                : () => showNativeOriginalReader(
                    context,
                    cursor: turn.readCursor!,
                    loader: contentLoader!,
                    labels: labels,
                    textBuilder: textBuilder,
                  ),
            child: Text(labels.readOriginal),
          ),
        for (final row in rows) row.build(context, textBuilder),
        if (rows.isEmpty &&
            answer.isEmpty &&
            turn.readCursor == null &&
            status != NativeSessionStatus.running)
          Text(labels.noAnswer),
      ],
    );
  }
}

abstract class IosTurnRow {
  const IosTurnRow();

  Widget build(
    BuildContext context,
    Widget Function(BuildContext, String) textBuilder,
  );
}

class IosTextRow extends IosTurnRow {
  const IosTextRow(this.index, this.text);

  final int index;
  final String text;

  @override
  Widget build(
    BuildContext context,
    Widget Function(BuildContext, String) textBuilder,
  ) {
    return Padding(
      key: ValueKey('ios-turn-text-$index'),
      padding: const EdgeInsets.only(top: 6, bottom: 2),
      child: SelectionArea(child: textBuilder(context, text)),
    );
  }
}

class IosReasoningRow extends IosTurnRow {
  const IosReasoningRow(this.index, this.text, this.live, this.labels);

  final int index;
  final String text;
  final bool live;
  final IosTurnWorkLabels labels;

  @override
  Widget build(
    BuildContext context,
    Widget Function(BuildContext, String) textBuilder,
  ) {
    return IosDisclosureRow(
      key: ValueKey('ios-turn-reasoning-$index'),
      icon: Icons.psychology_outlined,
      label: live ? labels.thinking : labels.thought,
      dimmedLabel: true,
      detail: text.trim().isEmpty ? null : text,
    );
  }
}

class IosToolCallRow extends IosTurnRow {
  const IosToolCallRow(this.index, this.call, this.result, this.labels);

  final int index;
  final NativeSessionBlock call;
  final NativeSessionBlock? result;
  final IosTurnWorkLabels labels;

  @override
  Widget build(
    BuildContext context,
    Widget Function(BuildContext, String) textBuilder,
  ) {
    final presentation = iosToolPresentation(call, labels);
    final input = iosToolInputText(call);
    final output = result?.text;
    final error = result?.isError == true;
    final hasDetail =
        (input != null && input.isNotEmpty) ||
        (output != null && output.trim().isNotEmpty);
    return IosDisclosureRow(
      key: ValueKey('ios-turn-tool-$index'),
      icon: presentation.icon,
      label: presentation.verb,
      target: presentation.target,
      failed: error,
      expandable: hasDetail,
      detailBuilder: hasDetail
          ? (context) => IosToolDetail(
              input: input,
              output: output,
              outputIsError: error,
            )
          : null,
    );
  }
}

class IosOrphanResultRow extends IosTurnRow {
  const IosOrphanResultRow(this.index, this.result, this.labels);

  final int index;
  final NativeSessionBlock result;
  final IosTurnWorkLabels labels;

  @override
  Widget build(
    BuildContext context,
    Widget Function(BuildContext, String) textBuilder,
  ) {
    final error = result.isError == true;
    final name = (result.name ?? '').trim();
    return IosDisclosureRow(
      key: ValueKey('ios-turn-result-$index'),
      icon: error ? Icons.error_outline : Icons.output,
      label: name.isEmpty ? labels.result : '$name ${labels.result}',
      failed: error,
      detail: result.text,
    );
  }
}

/// Localized static labels for the work-log rows.
class IosTurnWorkLabels {
  const IosTurnWorkLabels({required this.chinese});

  final bool chinese;

  String get thinking => chinese ? '思考中' : 'Thinking';
  String get thought => chinese ? '思考' : 'Thought';
  String get questionVerb => chinese ? '提问' : 'Question';
  String get result => chinese ? '结果' : 'result';
}

bool iosLooksLikeQuestionTool(String name) {
  final lower = name.toLowerCase();
  // "task" contains "ask" as a substring, so only word-initial matches count.
  return lower.startsWith('ask') ||
      lower.contains('question') ||
      lower == 'request_user_input';
}

class IosToolPresentation {
  const IosToolPresentation({
    required this.verb,
    required this.target,
    required this.icon,
  });

  final String verb;
  final String target;
  final IconData icon;
}

String? _stringValue(Object? value) {
  if (value is String && value.trim().isNotEmpty) {
    return value.trim();
  }
  return null;
}

String? _firstString(Map<String, Object?> input, List<String> keys) {
  for (final key in keys) {
    final value = _stringValue(input[key]);
    if (value != null) {
      return value;
    }
  }
  return null;
}

String iosCompactTarget(String value, [int limit = 120]) {
  final flattened = value.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (flattened.length <= limit) {
    return flattened;
  }
  return '${flattened.substring(0, limit)}…';
}

String _humanizeToolName(String name) {
  final trimmed = name.trim();
  if (trimmed.isEmpty) {
    return name;
  }
  if (trimmed.contains('.') || trimmed.contains('/') || trimmed.contains(':')) {
    return trimmed;
  }
  final words = trimmed
      .split(RegExp(r'[_\-\s]+'))
      .where((part) => part.isNotEmpty)
      .join(' ')
      .toLowerCase();
  if (words.isEmpty) {
    return trimmed;
  }
  return words[0].toUpperCase() + words.substring(1);
}

Map<String, Object?>? _inputMap(Object? input) {
  if (input is Map) {
    return {
      for (final entry in input.entries) entry.key.toString(): entry.value,
    };
  }
  return null;
}

/// One-line "verb + target" presentation for a tool call, following the
/// canonical shape shared by T3 Code and Paseo ("Shell ls -la",
/// "Read lib/main.dart", "Search pattern").
IosToolPresentation iosToolPresentation(
  NativeSessionBlock call,
  IosTurnWorkLabels labels,
) {
  final name = (call.name ?? '').trim();
  final lower = name.toLowerCase();
  final input = _inputMap(call.input);
  String? arg(List<String> keys) =>
      input == null ? null : _firstString(input, keys);
  final rawInput = call.input is String ? (call.input as String).trim() : null;

  if (iosLooksLikeQuestionTool(name)) {
    final question =
        arg(['question', 'text', 'title', 'prompt', 'message']) ??
        rawInput ??
        call.intent ??
        '';
    return IosToolPresentation(
      verb: labels.questionVerb,
      target: iosCompactTarget(question),
      icon: Icons.help_outline,
    );
  }
  if (const {
    'bash',
    'shell',
    'exec_command',
    'execute_command',
    'run_command',
    'runcommand',
    'terminal',
    'exec',
    'write_stdin',
  }.contains(lower)) {
    return IosToolPresentation(
      verb: 'Shell',
      target: iosCompactTarget(
        arg(['command', 'cmd', 'input']) ?? rawInput ?? '',
      ),
      icon: Icons.terminal,
    );
  }
  if (lower.startsWith('read') ||
      const {'view', 'open_file', 'cat', 'get_file'}.contains(lower)) {
    return IosToolPresentation(
      verb: 'Read',
      target: arg(['file_path', 'path', 'filepath', 'file', 'filename']) ?? '',
      icon: Icons.visibility_outlined,
    );
  }
  if (lower.startsWith('edit') ||
      const {
        'str_replace',
        'apply_patch',
        'multiedit',
        'multi_edit',
      }.contains(lower)) {
    return IosToolPresentation(
      verb: 'Edit',
      target: arg(['file_path', 'path', 'filepath', 'file', 'filename']) ?? '',
      icon: Icons.edit_outlined,
    );
  }
  if (lower.startsWith('write') || lower.startsWith('create')) {
    return IosToolPresentation(
      verb: 'Write',
      target: arg(['file_path', 'path', 'filepath', 'file', 'filename']) ?? '',
      icon: Icons.note_add_outlined,
    );
  }
  if (lower.contains('grep') ||
      lower.contains('glob') ||
      lower.contains('search') ||
      lower.contains('find') ||
      lower.startsWith('list')) {
    return IosToolPresentation(
      verb: 'Search',
      target: iosCompactTarget(
        arg(['pattern', 'query', 'path', 'file_pattern']) ?? rawInput ?? '',
      ),
      icon: Icons.search,
    );
  }
  if (lower.contains('web') ||
      lower.contains('fetch') ||
      lower.contains('browse') ||
      lower.contains('http')) {
    return IosToolPresentation(
      verb: 'Fetch',
      target: iosCompactTarget(arg(['url', 'uri', 'query']) ?? rawInput ?? ''),
      icon: Icons.public,
    );
  }
  if (lower == 'task' ||
      lower.contains('subagent') ||
      lower.contains('sub_agent') ||
      lower.contains('delegate') ||
      lower.contains('spawn_agent')) {
    return IosToolPresentation(
      verb: 'Task',
      target: iosCompactTarget(
        arg(['description', 'prompt', 'task', 'title']) ?? rawInput ?? '',
      ),
      icon: Icons.smart_toy_outlined,
    );
  }
  if (lower.contains('todo') || lower.contains('plan')) {
    return IosToolPresentation(verb: 'Plan', target: '', icon: Icons.checklist);
  }
  if (lower.contains('think') || lower.contains('reason')) {
    return IosToolPresentation(
      verb: labels.thinking,
      target: '',
      icon: Icons.psychology_outlined,
    );
  }
  final fallbackTarget =
      arg([
        'path',
        'file_path',
        'command',
        'query',
        'pattern',
        'url',
        'prompt',
        'input',
      ]) ??
      rawInput ??
      call.intent ??
      '';
  return IosToolPresentation(
    verb: name.isEmpty ? 'Tool' : _humanizeToolName(name),
    target: iosCompactTarget(fallbackTarget),
    icon: Icons.build_outlined,
  );
}

/// Full input rendered inside the expanded detail, in a readable form.
String? iosToolInputText(NativeSessionBlock call) {
  final input = call.input;
  if (input == null) {
    return null;
  }
  if (input is String) {
    return input;
  }
  if (input is Map) {
    final singleKeyStrings = input.entries
        .where((entry) => entry.value is String)
        .toList(growable: false);
    if (input.length == 1 && singleKeyStrings.length == 1) {
      return singleKeyStrings.first.value as String;
    }
    try {
      return const JsonEncoder.withIndent('  ').convert(input);
    } catch (_) {
      return input.toString();
    }
  }
  return input.toString();
}

class IosDisclosureRow extends StatefulWidget {
  const IosDisclosureRow({
    super.key,
    required this.icon,
    required this.label,
    this.target = '',
    this.failed = false,
    this.dimmedLabel = false,
    this.expandable = true,
    this.detail,
    this.detailBuilder,
  });

  final IconData icon;
  final String label;
  final String target;
  final bool failed;
  final bool dimmedLabel;
  final bool expandable;
  final String? detail;
  final WidgetBuilder? detailBuilder;

  @override
  State<IosDisclosureRow> createState() => _IosDisclosureRowState();
}

class _IosDisclosureRowState extends State<IosDisclosureRow> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final muted = colorScheme.onSurfaceVariant;
    final canExpand =
        widget.expandable &&
        (widget.detail != null || widget.detailBuilder != null);
    final iconColor = widget.failed ? colorScheme.error : muted;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: canExpand
              ? () => setState(() => _expanded = !_expanded)
              : null,
          borderRadius: BorderRadius.circular(6),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              children: [
                SizedBox(
                  width: 18,
                  child: Icon(widget.icon, size: 15, color: iconColor),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    widget.label,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.fade,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: widget.failed
                          ? colorScheme.error
                          : widget.dimmedLabel
                          ? muted
                          : colorScheme.onSurface,
                    ),
                  ),
                ),
                if (widget.target.isNotEmpty) ...[
                  const SizedBox(width: 6),
                  Expanded(
                    flex: 3,
                    child: Text(
                      widget.target,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: widget.failed ? colorScheme.error : muted,
                      ),
                    ),
                  ),
                ] else
                  const Spacer(),
                if (widget.failed) ...[
                  const SizedBox(width: 4),
                  Icon(Icons.close, size: 13, color: colorScheme.error),
                ],
                if (canExpand)
                  Icon(
                    _expanded ? Icons.expand_less : Icons.chevron_right,
                    size: 16,
                    color: muted,
                  ),
              ],
            ),
          ),
        ),
        if (canExpand && _expanded)
          Padding(
            padding: const EdgeInsets.only(left: 24, bottom: 6),
            child:
                widget.detailBuilder?.call(context) ??
                IosDetailText(text: widget.detail!),
          ),
      ],
    );
  }
}

class IosDetailText extends StatelessWidget {
  const IosDetailText({required this.text, this.error = false, super.key});

  final String text;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(8),
      ),
      padding: const EdgeInsets.all(8),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 220),
        child: SingleChildScrollView(
          primary: false,
          child: SelectableText(
            text,
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: 11,
              height: 1.35,
              color: error ? colorScheme.error : colorScheme.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}

class IosToolDetail extends StatelessWidget {
  const IosToolDetail({
    required this.input,
    required this.output,
    required this.outputIsError,
    super.key,
  });

  final String? input;
  final String? output;
  final bool outputIsError;

  @override
  Widget build(BuildContext context) {
    final showInput = input != null && input!.isNotEmpty;
    final showOutput = output != null && output!.trim().isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showInput) IosDetailText(text: input!),
        if (showInput && showOutput) const SizedBox(height: 6),
        if (showOutput)
          IosDetailText(
            key: const ValueKey('ios-tool-output-detail'),
            text: output!,
            error: outputIsError,
          ),
      ],
    );
  }
}

/// Flattens a turn's entries into ordered rows, pairing tool results with the
/// call that shares their native call ID. User-role text echoes the prompt
/// already visible as a user bubble, so it stays out of the work log.
List<IosTurnRow> iosTurnRows(NativeSessionTurn turn, {required bool chinese}) {
  final flat = <(bool, NativeSessionBlock)>[];
  for (final entry in turn.entries) {
    final isUser = entry.role == NativeSessionRole.user;
    for (final block in entry.blocks) {
      flat.add((isUser, block));
    }
  }
  final resultIndices = <String, List<int>>{};
  for (var i = 0; i < flat.length; i++) {
    final block = flat[i].$2;
    if (block.type == NativeSessionBlockType.toolResult) {
      final callId = block.callId;
      if (callId != null && callId.isNotEmpty) {
        resultIndices.putIfAbsent(callId, () => []).add(i);
      }
    }
  }
  final consumed = <int>{};
  final rows = <IosTurnRow>[];
  final labels = IosTurnWorkLabels(chinese: chinese);
  for (var i = 0; i < flat.length; i++) {
    final (isUser, block) = flat[i];
    if (consumed.contains(i)) {
      continue;
    }
    switch (block.type) {
      case NativeSessionBlockType.text:
        if (isUser) {
          continue;
        }
        final text = block.text;
        if (text != null && text.trim().isNotEmpty) {
          rows.add(IosTextRow(i, text));
        }
      case NativeSessionBlockType.reasoning:
        final text = block.text;
        if (text != null && text.trim().isNotEmpty) {
          rows.add(
            IosReasoningRow(
              i,
              text,
              turn.status == NativeSessionStatus.running,
              labels,
            ),
          );
        }
      case NativeSessionBlockType.toolCall:
        NativeSessionBlock? result;
        final callId = block.callId;
        if (callId != null && callId.isNotEmpty) {
          for (final index in resultIndices[callId] ?? const <int>[]) {
            if (!consumed.contains(index) && index > i) {
              consumed.add(index);
              result = flat[index].$2;
              break;
            }
          }
        }
        rows.add(IosToolCallRow(i, block, result, labels));
      case NativeSessionBlockType.toolResult:
        if (block.text != null && block.text!.trim().isNotEmpty) {
          rows.add(IosOrphanResultRow(i, block, labels));
        }
    }
  }
  return rows;
}
