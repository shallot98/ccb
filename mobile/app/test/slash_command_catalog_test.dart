import 'package:ccb_mobile/features/agent_chat/slash_command_catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ccb_mobile/features/agent_chat/agent_message_composer.dart';

void main() {
  group('slashCommandQuery', () {
    test('parses bare slash as empty query', () {
      expect(slashCommandQuery('/'), '');
    });

    test('parses prefix query', () {
      expect(slashCommandQuery('/mod'), 'mod');
    });

    test('rejects text not starting with slash', () {
      expect(slashCommandQuery('hello'), isNull);
      expect(slashCommandQuery(' /mod'), isNull);
    });

    test('rejects first token with whitespace', () {
      expect(slashCommandQuery('/model opus'), isNull);
    });

    test('rejects commands after the first line', () {
      expect(slashCommandQuery('hello\n/mod'), isNull);
    });
  });

  group('filterSlashCommands', () {
    final catalog = slashCommandsForProvider('claude');

    test('empty query returns the whole catalog', () {
      expect(filterSlashCommands(catalog, '').length, catalog.length);
    });

    test('prefix narrows the catalog', () {
      final matches = filterSlashCommands(catalog, 'mo');
      expect(matches.length, 1);
      expect(matches.single.command, '/model');
    });

    test('exact command still matches itself', () {
      expect(filterSlashCommands(catalog, '/model'), isEmpty);
      expect(filterSlashCommands(catalog, 'model').single.command, '/model');
    });

    test('unknown provider has no catalog', () {
      expect(slashCommandsForProvider('unknown-xyz'), isEmpty);
    });
  });

  testWidgets('composer shows slash suggestions and applies selection', (
    tester,
  ) async {
    final controller = TextEditingController(text: '/mo');

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AgentMessageComposer(
            agentName: 'cc',
            agentProvider: 'claude',
            controller: controller,
            isSending: false,
            collapsible: false,
            collapsed: false,
            onCollapse: () {},
            onExpand: () {},
            draftAttachments: const [],
            onPickImage: () {},
            onPickFile: () {},
            onRemoveAttachment: (_) {},
            onSend: () {},
            onQueue: () {},
            onSendEscape: () {},
          ),
        ),
      ),
    );
    await tester.pump();

    expect(
      find.byKey(const ValueKey('agent-slash-command-panel')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('agent-slash-command-/model')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('agent-slash-command-/model')));
    await tester.pump();

    expect(controller.text, '/model ');
    expect(
      find.byKey(const ValueKey('agent-slash-command-panel')),
      findsNothing,
    );
  });

  testWidgets('composer hides slash panel for non-command text', (
    tester,
  ) async {
    final controller = TextEditingController(text: 'hello');

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AgentMessageComposer(
            agentName: 'cc',
            agentProvider: 'claude',
            controller: controller,
            isSending: false,
            collapsible: false,
            collapsed: false,
            onCollapse: () {},
            onExpand: () {},
            draftAttachments: const [],
            onPickImage: () {},
            onPickFile: () {},
            onRemoveAttachment: (_) {},
            onSend: () {},
            onQueue: () {},
            onSendEscape: () {},
          ),
        ),
      ),
    );
    await tester.pump();

    expect(
      find.byKey(const ValueKey('agent-slash-command-panel')),
      findsNothing,
    );
  });
}
