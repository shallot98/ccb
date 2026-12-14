import 'package:ccb_mobile/features/agent_chat/ios_native_turn_body.dart';
import 'package:ccb_mobile/native_session/native_session.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

NativeSessionBlock text(String value) =>
    NativeSessionBlock(type: NativeSessionBlockType.text, text: value);

NativeSessionEntry entry(
  String id,
  List<NativeSessionBlock> blocks, {
  NativeSessionRole role = NativeSessionRole.assistant,
  String? stopReason,
}) => NativeSessionEntry(
  id: id,
  role: role,
  blocks: blocks,
  stopReason: stopReason,
);

NativeSessionTurn turn(
  List<NativeSessionEntry> entries, {
  NativeSessionStatus status = NativeSessionStatus.completed,
}) => NativeSessionTurn(
  sessionId: 'session',
  turnId: 'user-entry',
  status: status,
  entries: entries,
);

Widget host(NativeSessionTurn value, {String language = 'en'}) => MaterialApp(
  locale: Locale(language),
  supportedLocales: const [Locale('en'), Locale('zh')],
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
  home: Scaffold(
    body: SingleChildScrollView(
      child: IosNativeTurnBody(turn: value, textBuilder: (_, v) => Text(v)),
    ),
  ),
);

NativeSessionTurn toolsTurn({bool error = false}) => turn([
  entry('a', [
    const NativeSessionBlock(
      type: NativeSessionBlockType.reasoning,
      text: 'Need to read the file first',
    ),
    const NativeSessionBlock(
      type: NativeSessionBlockType.toolCall,
      name: 'read',
      callId: 'c1',
      input: {'path': 'lib/main.dart'},
    ),
  ], stopReason: 'tool_use'),
  entry('r', [
    NativeSessionBlock(
      type: NativeSessionBlockType.toolResult,
      name: 'read',
      callId: 'c1',
      text: 'void main() {}',
      isError: error,
    ),
  ], role: NativeSessionRole.tool),
  entry('b', [
    const NativeSessionBlock(
      type: NativeSessionBlockType.toolCall,
      name: 'bash',
      callId: 'c2',
      input: {'command': 'flutter test'},
    ),
    const NativeSessionBlock(
      type: NativeSessionBlockType.toolCall,
      name: 'AskUserQuestion',
      callId: 'c3',
      input: {'question': 'Which mode should I use?'},
    ),
  ], stopReason: 'tool_use'),
  entry('r2', [
    const NativeSessionBlock(
      type: NativeSessionBlockType.toolResult,
      name: 'bash',
      callId: 'c2',
      text: 'All tests passed',
    ),
  ], role: NativeSessionRole.tool),
  entry('c', [text('Final answer')]),
]);

void main() {
  testWidgets('tool rows show verb and target lines in native order', (
    tester,
  ) async {
    await tester.pumpWidget(host(toolsTurn()));
    expect(find.text('Thought'), findsOneWidget);
    expect(find.text('Read'), findsOneWidget);
    expect(find.textContaining('lib/main.dart'), findsOneWidget);
    expect(find.text('Shell'), findsOneWidget);
    expect(find.textContaining('flutter test'), findsOneWidget);
    expect(find.text('Question'), findsOneWidget);
    expect(find.textContaining('Which mode should I use?'), findsOneWidget);
    expect(find.text('Final answer'), findsOneWidget);
  });

  testWidgets('collapsed rows hide input and output until tapped', (
    tester,
  ) async {
    await tester.pumpWidget(host(toolsTurn()));
    expect(find.text('void main() {}'), findsNothing);
    expect(find.text('All tests passed'), findsNothing);
    await tester.tap(find.text('Read'));
    await tester.pumpAndSettle();
    expect(find.text('void main() {}'), findsOneWidget);
    await tester.tap(find.text('Shell'));
    await tester.pumpAndSettle();
    expect(find.text('All tests passed'), findsOneWidget);
    await tester.tap(find.text('Read'));
    await tester.pumpAndSettle();
    expect(find.text('void main() {}'), findsNothing);
  });

  testWidgets('errored results render the failure cross', (tester) async {
    await tester.pumpWidget(host(toolsTurn(error: true)));
    expect(find.byIcon(Icons.close), findsOneWidget);
  });

  testWidgets('reasoning detail expands under the brain row', (tester) async {
    await tester.pumpWidget(host(toolsTurn()));
    expect(find.text('Need to read the file first'), findsNothing);
    await tester.tap(find.text('Thought'));
    await tester.pumpAndSettle();
    expect(find.text('Need to read the file first'), findsOneWidget);
  });

  testWidgets('running turn labels reasoning as live thinking', (tester) async {
    await tester.pumpWidget(
      host(
        turn([
          entry('a', [
            const NativeSessionBlock(
              type: NativeSessionBlockType.reasoning,
              text: 'work',
            ),
          ]),
        ], status: NativeSessionStatus.running),
      ),
    );
    expect(find.text('Thinking'), findsOneWidget);
    expect(find.text('Thought'), findsNothing);
  });

  testWidgets('question verb localizes in Chinese', (tester) async {
    await tester.pumpWidget(host(toolsTurn(), language: 'zh'));
    expect(find.text('提问'), findsOneWidget);
    expect(find.text('思考'), findsOneWidget);
  });

  testWidgets('user role text stays out of the work log', (tester) async {
    await tester.pumpWidget(
      host(
        turn([
          entry('u', [
            text('the original prompt'),
          ], role: NativeSessionRole.user),
          entry('a', [text('the answer')]),
        ]),
      ),
    );
    expect(find.text('the original prompt'), findsNothing);
    expect(find.text('the answer'), findsOneWidget);
  });

  testWidgets('unmatched results render as their own row', (tester) async {
    await tester.pumpWidget(
      host(
        turn([
          entry('r', [
            const NativeSessionBlock(
              type: NativeSessionBlockType.toolResult,
              name: 'read',
              callId: 'missing',
              text: 'orphan output',
            ),
          ], role: NativeSessionRole.tool),
        ]),
      ),
    );
    expect(find.text('read result'), findsOneWidget);
    expect(find.text('orphan output'), findsNothing);
    await tester.tap(find.text('read result'));
    await tester.pumpAndSettle();
    expect(find.text('orphan output'), findsOneWidget);
  });

  test('presentation maps canonical tool names to verbs', () {
    const labels = IosTurnWorkLabels(chinese: false);
    NativeSessionBlock call(String name, Object? input) => NativeSessionBlock(
      type: NativeSessionBlockType.toolCall,
      name: name,
      input: input,
    );
    expect(
      iosToolPresentation(call('bash', {'command': 'ls'}), labels).verb,
      'Shell',
    );
    expect(
      iosToolPresentation(call('read', {'path': 'a'}), labels).verb,
      'Read',
    );
    expect(
      iosToolPresentation(call('edit', {'file_path': 'a'}), labels).verb,
      'Edit',
    );
    expect(
      iosToolPresentation(call('write_file', {'path': 'a'}), labels).verb,
      'Write',
    );
    expect(
      iosToolPresentation(call('grep', {'pattern': 'x'}), labels).verb,
      'Search',
    );
    expect(
      iosToolPresentation(call('WebFetch', {'url': 'u'}), labels).verb,
      'Fetch',
    );
    expect(
      iosToolPresentation(call('Task', {'prompt': 'p'}), labels).verb,
      'Task',
    );
    expect(
      iosToolPresentation(call('AskUserQuestion', {}), labels).verb,
      'Question',
    );
    expect(
      iosToolPresentation(call('exec_command', {'cmd': 'c'}), labels).verb,
      'Shell',
    );
    expect(
      iosToolPresentation(call('mcp.server.tool', {}), labels).verb,
      'mcp.server.tool',
    );
  });

  test('single string input expands as raw text not json', () {
    const call = NativeSessionBlock(
      type: NativeSessionBlockType.toolCall,
      name: 'bash',
      input: {'command': 'ls -la'},
    );
    expect(iosToolInputText(call), 'ls -la');
    const multi = NativeSessionBlock(
      type: NativeSessionBlockType.toolCall,
      name: 'bash',
      input: {'command': 'ls', 'timeout': 5},
    );
    expect(iosToolInputText(multi), contains('"command"'));
  });
}
