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
  setUp(iosClearTurnRowExpansionCache);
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

testWidgets('expanded tool row survives rebuild with identical fresh turn', (tester) async {
  Future<void> pumpTurn(NativeSessionTurn value) async {
    await tester.pumpWidget(host(value));
    await tester.pump();
  }

  await pumpTurn(toolsTurn());
  await tester.tap(find.text('Read'));
  await tester.pumpAndSettle();
  expect(find.text('void main() {}'), findsOneWidget);

  await pumpTurn(toolsTurn());
  await tester.pumpAndSettle();
  expect(find.text('void main() {}'), findsOneWidget);
});

testWidgets('expanded tool row survives new entries appended mid-turn', (tester) async {
  final initial = turn([
    entry('a', [
      const NativeSessionBlock(
        type: NativeSessionBlockType.toolCall,
        name: 'read',
        callId: 'c1',
        input: {'path': 'lib/main.dart'},
      ),
    ], stopReason: 'tool_use'),
    entry('r', [
      const NativeSessionBlock(
        type: NativeSessionBlockType.toolResult,
        name: 'read',
        callId: 'c1',
        text: 'void main() {}',
      ),
    ], role: NativeSessionRole.tool),
  ], status: NativeSessionStatus.running);
  final extended = turn([
    entry('a', [
      const NativeSessionBlock(
        type: NativeSessionBlockType.toolCall,
        name: 'read',
        callId: 'c1',
        input: {'path': 'lib/main.dart'},
      ),
    ], stopReason: 'tool_use'),
    entry('r', [
      const NativeSessionBlock(
        type: NativeSessionBlockType.toolResult,
        name: 'read',
        callId: 'c1',
        text: 'void main() {}',
      ),
    ], role: NativeSessionRole.tool),
    entry('b', [
      const NativeSessionBlock(
        type: NativeSessionBlockType.toolCall,
        name: 'bash',
        callId: 'c2',
        input: {'command': 'flutter test'},
      ),
    ], stopReason: 'tool_use'),
  ], status: NativeSessionStatus.running);

  await tester.pumpWidget(host(initial));
  await tester.pump();
  await tester.tap(find.text('Read'));
  await tester.pumpAndSettle();
  expect(find.text('void main() {}'), findsOneWidget);

  await tester.pumpWidget(host(extended));
  await tester.pumpAndSettle();
  expect(find.text('void main() {}'), findsOneWidget);
});


testWidgets('expansion survives full unmount and remount', (tester) async {
  await tester.pumpWidget(host(toolsTurn()));
  await tester.pump();
  await tester.tap(find.text('Read'));
  await tester.pumpAndSettle();
  expect(find.text('void main() {}'), findsOneWidget);

  await tester.pumpWidget(const MaterialApp(home: Scaffold(body: SizedBox())));
  await tester.pumpAndSettle();
  await tester.pumpWidget(host(toolsTurn()));
  await tester.pumpAndSettle();
  expect(find.text('void main() {}'), findsOneWidget);
});

testWidgets('collapsing and re-expanding persists across remount', (tester) async {
  await tester.pumpWidget(host(toolsTurn()));
  await tester.pump();
  await tester.tap(find.text('Read'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Read'));
  await tester.pumpAndSettle();
  expect(find.text('void main() {}'), findsNothing);

  await tester.pumpWidget(const MaterialApp(home: Scaffold(body: SizedBox())));
  await tester.pumpAndSettle();
  await tester.pumpWidget(host(toolsTurn()));
  await tester.pumpAndSettle();
  expect(find.text('void main() {}'), findsNothing);
});

testWidgets('question tool renders options as an interactive card', (tester) async {
  NativeSessionTurn askTurn({required bool answered, bool running = true}) => turn([
    entry('a', [
      const NativeSessionBlock(
        type: NativeSessionBlockType.toolCall,
        name: 'AskUserQuestion',
        callId: 'ask-1',
        input: {
          'questions': [
            {
              'question': 'Continue with the review?',
              'header': 'Review plan',
              'multiSelect': false,
              'options': [
                {'label': 'Yes, continue', 'description': 'Keep the flow'},
                {'label': 'Skip it', 'description': 'Accept the risk'},
              ],
            },
          ],
        },
      ),
    ], stopReason: 'tool_use'),
    if (answered)
      entry('r', [
        const NativeSessionBlock(
          type: NativeSessionBlockType.toolResult,
          callId: 'ask-1',
          text: 'Yes, continue',
        ),
      ], role: NativeSessionRole.tool),
  ], status: running ? NativeSessionStatus.running : NativeSessionStatus.completed);

  var answeredIndex = -99;
  String? answeredText;
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('en'),
      supportedLocales: const [Locale('en'), Locale('zh')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: Scaffold(
        body: SingleChildScrollView(
          child: IosNativeTurnBody(
            turn: askTurn(answered: false),
            textBuilder: (_, v) => Text(v),
            onAskAnswer: (call, optionIndex, customText) async {
              answeredIndex = optionIndex;
              answeredText = customText;
            },
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  expect(find.text('Review plan'), findsOneWidget);
  expect(find.text('Continue with the review?'), findsOneWidget);
  expect(find.text('Yes, continue'), findsOneWidget);
  expect(find.text('Skip it'), findsOneWidget);

  await tester.tap(find.text('Yes, continue'));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const ValueKey('ios-ask-submit')));
  await tester.pumpAndSettle();
  expect(answeredIndex, 0);
  expect(answeredText, isNull);

  // answered asks render read-only with the answer text
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('en'),
      supportedLocales: const [Locale('en'), Locale('zh')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: Scaffold(
        body: SingleChildScrollView(
          child: IosNativeTurnBody(
            turn: askTurn(answered: true, running: false),
            textBuilder: (_, v) => Text(v),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  expect(find.text('Type something else'), findsNothing);
  expect(find.byKey(const ValueKey('ios-ask-submit')), findsNothing);
});

testWidgets('other option composes free text answer', (tester) async {
  final bytes = iosAskPickerKeyBytes(pickerRowIndex: 2, customText: 'do it');
  // two arrow-downs, enter, utf8 text, enter
  expect(
    bytes.sublist(0, 7),
    [0x1b, 0x5b, 0x42, 0x1b, 0x5b, 0x42, 0x0d],
  );
  expect(bytes.last, 0x0d);
  expect(String.fromCharCodes(bytes.sublist(7, bytes.length - 1)), 'do it');

  final direct = iosAskPickerKeyBytes(pickerRowIndex: 0);
  expect(direct, [0x0d]);
});

}
