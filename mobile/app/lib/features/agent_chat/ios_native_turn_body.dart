import 'dart:convert';

import 'package:flutter/material.dart';

import '../../native_session/native_session.dart';

/// iOS work-log rendering of one native turn, modeled on T3 Code / Paseo /
/// Orca: every reasoning block, tool call and assistant text block is a row in
/// native order. Tool rows collapse to "icon + verb + target" and expand to
/// the full input and output. Android keeps [NativeTurnBody].
class IosNativeTurnBody extends StatefulWidget {
  const IosNativeTurnBody({
    super.key,
    required this.turn,
    required this.textBuilder,
    this.labels = const NativeTurnLabels(),
    this.contentLoader,
    this.previewText = '',
    this.onAskAnswer,
  });

  final NativeSessionTurn turn;
  final Widget Function(BuildContext, String) textBuilder;
  final NativeTurnLabels labels;
  final Future<NativeContentPage> Function(String cursor)? contentLoader;
  final String previewText;

  /// Answers a pending interactive question tool. The callback receives the
  /// option index inside the picker (0-based, the trailing free-text entry
  /// excluded) or the free text for the picker's "type something else" row.
  final Future<void> Function(
    NativeSessionBlock call,
    int optionIndex,
    String? customText,
  )? onAskAnswer;

  @override
  State<IosNativeTurnBody> createState() => _IosNativeTurnBodyState();
}

/// Expansion state lives outside the widget tree: timeline items are remounted
/// by polling refreshes, keyed-subtree moves and scroll disposal, and none of
/// those may collapse a row the user opened. Keys are content-stable per turn.
final Map<String, Set<String>> _iosTurnRowExpansionCache =
    <String, Set<String>>{};

@visibleForTesting
void iosClearTurnRowExpansionCache() {
  _iosTurnRowExpansionCache.clear();
}

String _iosTurnExpansionCacheKey(NativeSessionTurn turn) =>
    '${turn.sessionId}/${turn.turnId}';

class _IosNativeTurnBodyState extends State<IosNativeTurnBody> {
  String get _cacheKey => _iosTurnExpansionCacheKey(widget.turn);

  Set<String> get _expanded =>
      _iosTurnRowExpansionCache.putIfAbsent(_cacheKey, () => <String>{});

  void _toggleRow(String rowKey) {
    setState(() {
      final rows = _expanded;
      if (!rows.remove(rowKey)) {
        rows.add(rowKey);
      }
    });
  }

  bool _rowExpanded(String rowKey) => _expanded.contains(rowKey);

  @override
  Widget build(BuildContext context) {
    final turn = widget.turn;
    final textBuilder = widget.textBuilder;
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
            widget.labels.status(status),
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: attention ? Theme.of(context).colorScheme.error : null,
            ),
          ),
        ),
        if (turn.inlineWindow)
          Text(widget.labels.latestWindow)
        else if (turn.readCursor != null) ...[
          Text(widget.labels.preview),
          if (answer.isEmpty && widget.previewText.isNotEmpty)
            SelectionArea(child: textBuilder(context, widget.previewText)),
        ],
        if (turn.readCursor != null)
          TextButton(
            key: const ValueKey('native-read-original'),
            onPressed: widget.contentLoader == null
                ? null
                : () => showNativeOriginalReader(
                    context,
                    cursor: turn.readCursor!,
                    loader: widget.contentLoader!,
                    labels: widget.labels,
                    textBuilder: textBuilder,
                  ),
            child: Text(widget.labels.readOriginal),
          ),
        for (final row in rows)
          row.build(
            context,
            textBuilder,
            expanded: _rowExpanded(row.rowKey),
            onToggle: () => _toggleRow(row.rowKey),
            onAskAnswer: widget.onAskAnswer,
            turnStatus: status,
          ),
        if (rows.isEmpty &&
            answer.isEmpty &&
            turn.readCursor == null &&
            status != NativeSessionStatus.running)
          Text(widget.labels.noAnswer),
      ],
    );
  }
}

abstract class IosTurnRow {
  const IosTurnRow(this.rowKey);

  /// Content-stable identity used for expansion persistence. Tool rows key on
  /// their call id so a refresh reordering entries never collapses them.
  final String rowKey;

  Widget build(
    BuildContext context,
    Widget Function(BuildContext, String) textBuilder, {
    bool expanded = false,
    VoidCallback? onToggle,
    Future<void> Function(
      NativeSessionBlock call,
      int optionIndex,
      String? customText,
    )?
    onAskAnswer,
    NativeSessionStatus turnStatus = NativeSessionStatus.unknown,
  });
}

class IosTextRow extends IosTurnRow {
  const IosTextRow(this.index, this.text) : super('text-$index');

  final int index;
  final String text;

  @override
  Widget build(
    BuildContext context,
    Widget Function(BuildContext, String) textBuilder, {
    bool expanded = false,
    VoidCallback? onToggle,
    Future<void> Function(
      NativeSessionBlock call,
      int optionIndex,
      String? customText,
    )?
    onAskAnswer,
    NativeSessionStatus turnStatus = NativeSessionStatus.unknown,
  }) {
    return Padding(
      key: ValueKey('ios-turn-text-$index'),
      padding: const EdgeInsets.only(top: 6, bottom: 2),
      child: SelectionArea(child: textBuilder(context, text)),
    );
  }
}

class IosReasoningRow extends IosTurnRow {
  IosReasoningRow(this.index, this.text, this.live, this.labels)
    : super('reasoning-$index-${text.hashCode}');

  final int index;
  final String text;
  final bool live;
  final IosTurnWorkLabels labels;

  @override
  Widget build(
    BuildContext context,
    Widget Function(BuildContext, String) textBuilder, {
    bool expanded = false,
    VoidCallback? onToggle,
    Future<void> Function(
      NativeSessionBlock call,
      int optionIndex,
      String? customText,
    )?
    onAskAnswer,
    NativeSessionStatus turnStatus = NativeSessionStatus.unknown,
  }) {
    return IosDisclosureRow(
      key: ValueKey('ios-turn-reasoning-$index'),
      icon: Icons.psychology_outlined,
      label: live ? labels.thinking : labels.thought,
      dimmedLabel: true,
      detail: text.trim().isEmpty ? null : text,
      expanded: expanded,
      onToggle: onToggle,
    );
  }
}

class IosToolCallRow extends IosTurnRow {
  IosToolCallRow(this.index, this.call, this.result, this.labels)
    : super(
        'tool-${(call.callId == null || call.callId!.isEmpty) ? index : call.callId}',
      );

  final int index;
  final NativeSessionBlock call;
  final NativeSessionBlock? result;
  final IosTurnWorkLabels labels;

  @override
  Widget build(
    BuildContext context,
    Widget Function(BuildContext, String) textBuilder, {
    bool expanded = false,
    VoidCallback? onToggle,
    Future<void> Function(
      NativeSessionBlock call,
      int optionIndex,
      String? customText,
    )?
    onAskAnswer,
    NativeSessionStatus turnStatus = NativeSessionStatus.unknown,
  }) {
    final question = iosParseQuestionCall(call);
    if (question != null) {
      return Padding(
        key: ValueKey('ios-turn-ask-$index'),
        padding: const EdgeInsets.only(top: 6, bottom: 2),
        child: IosAskCard(
          question: question,
          answerText: result?.text,
          interactive:
              result == null &&
              turnStatus == NativeSessionStatus.running &&
              onAskAnswer != null,
          onAnswer:
              result == null && onAskAnswer != null
                  ? (optionIndex, customText) =>
                      onAskAnswer(call, optionIndex, customText)
                  : null,
        ),
      );
    }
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
      expanded: expanded,
      onToggle: onToggle,
    );
  }
}

class IosOrphanResultRow extends IosTurnRow {
  IosOrphanResultRow(this.index, this.result, this.labels)
    : super(
        'result-${(result.callId == null || result.callId!.isEmpty) ? index : result.callId}',
      );

  final int index;
  final NativeSessionBlock result;
  final IosTurnWorkLabels labels;

  @override
  Widget build(
    BuildContext context,
    Widget Function(BuildContext, String) textBuilder, {
    bool expanded = false,
    VoidCallback? onToggle,
    Future<void> Function(
      NativeSessionBlock call,
      int optionIndex,
      String? customText,
    )?
    onAskAnswer,
    NativeSessionStatus turnStatus = NativeSessionStatus.unknown,
  }) {
    final error = result.isError == true;
    final name = (result.name ?? '').trim();
    return IosDisclosureRow(
      key: ValueKey('ios-turn-result-$index'),
      icon: error ? Icons.error_outline : Icons.output,
      label: name.isEmpty ? labels.result : '$name ${labels.result}',
      failed: error,
      detail: result.text,
      expanded: expanded,
      onToggle: onToggle,
    );
  }
}



/// Keystroke bytes that answer a single-select interactive picker in a
/// terminal TUI: arrow-down navigation from the first row, Enter to confirm,
/// then (for the free-text row) the typed answer followed by Enter. Sent as
/// one stream so ordering is preserved inside the pane input queue.
List<int> iosAskPickerKeyBytes({
  required int pickerRowIndex,
  String? customText,
}) {
  const down = [0x1b, 0x5b, 0x42];
  const enter = 0x0d;
  final bytes = <int>[];
  for (var i = 0; i < pickerRowIndex; i++) {
    bytes.addAll(down);
  }
  bytes.add(enter);
  final text = customText ?? '';
  if (text.isNotEmpty) {
    bytes.addAll(utf8.encode(text));
    bytes.add(enter);
  }
  return bytes;
}

/// Parsed content of one interactive question tool call
/// (AskUserQuestion and equivalents). Both the structured `questions` array
/// and the flat single-question shape are recognized.
class IosAskQuestion {
  const IosAskQuestion({
    required this.question,
    this.header = '',
    this.multiSelect = false,
    this.options = const [],
  });

  final String question;
  final String header;
  final bool multiSelect;
  final List<IosAskOption> options;
}

class IosAskOption {
  const IosAskOption({required this.label, this.description = ''});

  final String label;
  final String description;
}

IosAskQuestion? iosParseQuestionCall(NativeSessionBlock call) {
  final name = (call.name ?? '').trim();
  if (!iosLooksLikeQuestionTool(name)) {
    return null;
  }
  final input = _inputMap(call.input);
  if (input == null) {
    final flat = call.input is String ? (call.input as String).trim() : '';
    if (flat.isEmpty) {
      return null;
    }
    return IosAskQuestion(question: flat);
  }
  final questionsRaw = input['questions'];
  if (questionsRaw is List) {
    final parsed = <IosAskQuestion>[];
    for (final item in questionsRaw) {
      if (item is! Map) {
        continue;
      }
      final map = {for (final e in item.entries) e.key.toString(): e.value};
      final question = _stringValue(map['question']) ?? '';
      if (question.isEmpty) {
        continue;
      }
      parsed.add(
        IosAskQuestion(
          question: question,
          header: _stringValue(map['header']) ?? '',
          multiSelect: map['multiSelect'] == true,
          options: _parseAskOptions(map['options']),
        ),
      );
    }
    if (parsed.length == 1) {
      return parsed.first;
    }
    if (parsed.length > 1) {
      // Multi-question pickers cannot be answered with a single keystroke
      // sequence, so they collapse into one read-only composite card.
      return IosAskQuestion(
        question: parsed.map((q) => q.question).join('\n'),
        header: parsed.first.header,
        multiSelect: true,
        options: const [],
      );
    }
    return null;
  }
  final question =
      _firstString(input, const ['question', 'text', 'title', 'prompt', 'message']) ??
      '';
  if (question.isEmpty) {
    return null;
  }
  return IosAskQuestion(
    question: question,
    header: _stringValue(input['header']) ?? '',
    multiSelect: input['multiSelect'] == true,
    options: _parseAskOptions(input['options']),
  );
}

List<IosAskOption> _parseAskOptions(Object? raw) {
  if (raw is! List) {
    return const [];
  }
  final options = <IosAskOption>[];
  for (final item in raw) {
    if (item is String && item.trim().isNotEmpty) {
      options.add(IosAskOption(label: item.trim()));
      continue;
    }
    if (item is! Map) {
      continue;
    }
    final map = {for (final e in item.entries) e.key.toString(): e.value};
    final label = _stringValue(map['label']) ?? _stringValue(map['title']) ?? '';
    if (label.isEmpty) {
      continue;
    }
    options.add(
      IosAskOption(
        label: label,
        description: _stringValue(map['description']) ?? '',
      ),
    );
  }
  return options;
}

/// Interactive question card inside the work log. Options are tappable while
/// the picker is live; once answered the chosen text renders read-only.
class IosAskCard extends StatefulWidget {
  const IosAskCard({
    required this.question,
    required this.answerText,
    required this.interactive,
    this.onAnswer,
    super.key,
  });

  final IosAskQuestion question;
  final String? answerText;
  final bool interactive;
  final Future<void> Function(int optionIndex, String? customText)? onAnswer;

  @override
  State<IosAskCard> createState() => _IosAskCardState();
}

class _IosAskCardState extends State<IosAskCard> {
  int? _selected;
  bool _other = false;
  bool _sending = false;
  late final TextEditingController _editor;

  @override
  void initState() {
    super.initState();
    _editor = TextEditingController();
  }

  @override
  void dispose() {
    _editor.dispose();
    super.dispose();
  }

  bool get _answerable =>
      widget.interactive &&
      widget.onAnswer != null &&
      !widget.question.multiSelect &&
      widget.question.options.isNotEmpty;

  Future<void> _submit() async {
    if (_sending) return;
    final customText = _other ? _editor.text.trim() : null;
    if (_other && (customText == null || customText.isEmpty)) {
      return;
    }
    final index = _selected;
    if (!_other && index == null) {
      return;
    }
    setState(() => _sending = true);
    try {
      await widget.onAnswer!(_other ? -1 : index!, customText);
    } catch (_) {
      // The keystrokes may still have reached the pane; the next poll decides.
    } finally {
      if (mounted) {
        setState(() => _sending = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final chinese = Localizations.localeOf(context).languageCode == 'zh';
    final question = widget.question;
    final answerText = (widget.answerText ?? '').trim();
    final rows = <Widget>[
      Row(
        children: [
          Icon(Icons.help_outline, size: 15, color: colorScheme.primary),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              question.header.isNotEmpty
                  ? question.header
                  : (chinese ? '提问' : 'Question'),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: colorScheme.primary,
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 4),
      Padding(
        padding: const EdgeInsets.only(left: 24),
        child: SelectableText(
          question.question,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ),
    ];
    if (answerText.isNotEmpty) {
      rows.add(
        Padding(
          padding: const EdgeInsets.only(left: 24, top: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.check, size: 14, color: colorScheme.primary),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  answerText,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    } else if (question.options.isNotEmpty) {
      rows.add(const SizedBox(height: 4));
      for (var i = 0; i < question.options.length; i++) {
        final option = question.options[i];
        rows.add(_optionRow(context, i, option));
      }
      if (_answerable) {
        rows.add(_otherRow(context, chinese));
        rows.add(
          Padding(
            padding: const EdgeInsets.only(left: 24, top: 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: FilledButton.tonal(
                key: const ValueKey('ios-ask-submit'),
                onPressed: _sending ? null : _submit,
                child: Text(chinese ? '提交' : 'Submit'),
              ),
            ),
          ),
        );
      } else if (!widget.interactive) {
        rows.add(
          Padding(
            padding: const EdgeInsets.only(left: 24, top: 4),
            child: Text(
              question.multiSelect
                  ? (chinese ? '多选题请在终端中作答' : 'Answer this multi-select in the terminal')
                  : (chinese ? '该提问已不在等待状态' : 'This question is no longer pending'),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
                fontStyle: FontStyle.italic,
              ),
            ),
          ),
        );
      }
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: rows,
        ),
      ),
    );
  }

  Widget _optionRow(BuildContext context, int index, IosAskOption option) {
    final colorScheme = Theme.of(context).colorScheme;
    final selected = !_other && _selected == index;
    final tappable = _answerable && !_sending;
    return InkWell(
      key: ValueKey('ios-ask-option-$index'),
      borderRadius: BorderRadius.circular(6),
      onTap: tappable ? () => setState(() { _selected = index; _other = false; }) : null,
      child: Padding(
        padding: const EdgeInsets.only(left: 24, top: 3, bottom: 3),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(
                selected ? Icons.radio_button_checked : Icons.radio_button_off,
                size: 14,
                color: selected ? colorScheme.primary : colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    option.label,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                  if (option.description.isNotEmpty)
                    Text(
                      option.description,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        fontSize: 11,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _otherRow(BuildContext context, bool chinese) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          key: const ValueKey('ios-ask-other'),
          borderRadius: BorderRadius.circular(6),
          onTap: _sending
              ? null
              : () => setState(() {
                    _other = true;
                    _selected = null;
                  }),
          child: Padding(
            padding: const EdgeInsets.only(left: 24, top: 3, bottom: 3),
            child: Row(
              children: [
                Icon(
                  _other ? Icons.radio_button_checked : Icons.radio_button_off,
                  size: 14,
                  color: _other ? colorScheme.primary : colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    chinese ? '输入其他内容' : 'Type something else',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_other)
          Padding(
            padding: const EdgeInsets.only(left: 24, top: 2),
            child: TextField(
              key: const ValueKey('ios-ask-other-editor'),
              controller: _editor,
              minLines: 1,
              maxLines: 3,
              style: Theme.of(context).textTheme.bodySmall,
              decoration: InputDecoration(
                isDense: true,
                hintText: chinese ? '输入你的回答' : 'Your answer',
                border: const OutlineInputBorder(),
              ),
            ),
          ),
      ],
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

class IosDisclosureRow extends StatelessWidget {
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
    this.expanded = false,
    this.onToggle,
  });

  final IconData icon;
  final String label;
  final String target;
  final bool failed;
  final bool dimmedLabel;
  final bool expandable;
  final String? detail;
  final WidgetBuilder? detailBuilder;
  final bool expanded;
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final muted = colorScheme.onSurfaceVariant;
    final canExpand =
        expandable && (detail != null || detailBuilder != null);
    final iconColor = failed ? colorScheme.error : muted;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: canExpand ? onToggle : null,
          borderRadius: BorderRadius.circular(6),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              children: [
                SizedBox(
                  width: 18,
                  child: Icon(icon, size: 15, color: iconColor),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.fade,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: failed
                          ? colorScheme.error
                          : dimmedLabel
                          ? muted
                          : colorScheme.onSurface,
                    ),
                  ),
                ),
                if (target.isNotEmpty) ...[
                  const SizedBox(width: 6),
                  Expanded(
                    flex: 3,
                    child: Text(
                      target,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: failed ? colorScheme.error : muted,
                      ),
                    ),
                  ),
                ] else
                  const Spacer(),
                if (failed) ...[
                  const SizedBox(width: 4),
                  Icon(Icons.close, size: 13, color: colorScheme.error),
                ],
                if (canExpand)
                  Icon(
                    expanded ? Icons.expand_less : Icons.chevron_right,
                    size: 16,
                    color: muted,
                  ),
              ],
            ),
          ),
        ),
        if (canExpand && expanded)
          Padding(
            padding: const EdgeInsets.only(left: 24, bottom: 6),
            child:
                detailBuilder?.call(context) ??
                IosDetailText(text: detail!),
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
