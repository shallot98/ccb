import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ccb_mobile/ccb_mobile.dart';
import 'package:ccb_mobile/features/project_home/project_home_scaffold_host.dart';
import 'package:ccb_mobile/features/project_home/project_chat_header.dart';
import 'package:ccb_mobile/features/agent_chat/agent_message_composer.dart';
import 'package:ccb_mobile/features/agent_chat/conversation_bubble.dart';

void main() {
  testWidgets(
    'ios composer and conversation golden',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 500));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: ccbDarkTheme(),
          home: MediaQuery(
            data: const MediaQueryData(size: Size(390, 500)),
            child: Scaffold(
              body: SafeArea(
                child: Column(
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: Column(
                          children: [
                            ConversationBubble(
                              expanded: true,
                              onToggleExpanded: (_) {},
                              item: CcbConversationItem.userMessage(
                                id: 'a1',
                                agentName: 'codex',
                                body: '把终端里第三个测试修复一下',
                                sentAt: DateTime(2026, 12, 14, 18, 20),
                                state: CcbConversationDeliveryState.sent,
                              ),
                            ),
                            const SizedBox(height: 8),
                            ConversationBubble(
                              expanded: true,
                              onToggleExpanded: (_) {},
                              item: CcbConversationItem(
                                id: 'a2',
                                kind: CcbConversationItemKind.agentReply,
                                agentName: 'codex',
                                title: 'Codex',
                                body: '收到，我先复现失败，再看终端适配层的输出格式。',
                                format: 'markdown',
                                sentAt: DateTime(2026, 12, 14, 18, 21),
                                state: CcbConversationDeliveryState.sent,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: AgentMessageComposer(
                        agentName: 'codex',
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
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/ios_chat_composer.png'),
      );
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets(
    'ios project list golden',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          theme: ccbLightTheme(),
          darkTheme: ccbDarkTheme(),
          themeMode: ThemeMode.dark,
          home: MediaQuery(
            data: const MediaQueryData(size: Size(390, 844)),
            child: ProjectHomeServerProjectListHost(
              projects: [
                CcbProject(
                  id: 'trellis-workspace',
                  displayName: 'trellis-workspace',
                  root: '/root/trellis-workspace',
                  hasWorkingAgents: true,
                  workingAgentCount: 2,
                  health: 'ok',
                ),
                const CcbProject(
                  id: 'dyzb',
                  displayName: 'dyzb',
                  root: '/root/dyzb',
                  health: 'ok',
                ),
                const CcbProject(
                  id: 'grok2api',
                  displayName: 'grok2api',
                  root: '/root/grok2api',
                ),
              ],
              onRefreshProjects: () {},
              onOpenTerminal: () {},
              onOpenSettings: () {},
              onOpenProject: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/ios_project_list.png'),
      );
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets(
    'ios chat header golden',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 120));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final view = CcbProjectView(
        project: const CcbProject(
          id: 'demo',
          displayName: 'trellis-workspace',
          root: '/srv/demo',
        ),
        namespaceEpoch: 1,
        tmuxSocketPath: '',
        tmuxSessionName: 'ccb-demo',
        activeWindow: 'main',
        activePaneId: '%1',
        windows: const [
          CcbWindow(
            name: 'main',
            label: 'main',
            kind: 'agents',
            order: 0,
            active: true,
            agents: ['codex'],
          ),
        ],
        agents: const [
          CcbAgent(
            name: 'codex',
            provider: 'codex',
            window: 'main',
            paneId: '%1',
            order: 0,
            active: true,
            queueDepth: 0,
          ),
        ],
        notifications: const [],
        contentItems: const [],
        terminalHistories: const {},
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: ccbDarkTheme(),
          home: Scaffold(
            body: SafeArea(
              child: ProjectChatHeader(
                view: view,
                selectedAgent: view.agents.first,
                onBack: () {},
                onExpandAgents: () {},
                onOpenTerminal: () {},
                onRefreshConversation: () {},
                onOpenConnectionDetails: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/ios_chat_header.png'),
      );
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets(
    'ios native turn work log golden',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final item = CcbConversationItem.fromJson({
        'id': 'golden-native-reply',
        'agent': 'codex',
        'kind': 'agent_reply',
        'body': '',
        'format': 'markdown',
        'source': 'provider_native/omp',
        'native_turn': {
          'schema_version': 1,
          'session_id': 'session',
          'turn_id': 'user',
          'status': 'completed',
          'entries': [
            {
              'id': 'a',
              'role': 'assistant',
              'stop_reason': 'tool_use',
              'blocks': [
                {'type': 'reasoning', 'text': 'Reading the failing test first'},
                {
                  'type': 'tool_call',
                  'name': 'read',
                  'call_id': 'c1',
                  'input': {'path': 'lib/main.dart'},
                },
                {
                  'type': 'tool_call',
                  'name': 'bash',
                  'call_id': 'c2',
                  'input': {'command': 'flutter test'},
                },
              ],
            },
            {
              'id': 'r',
              'role': 'tool',
              'blocks': [
                {
                  'type': 'tool_result',
                  'name': 'read',
                  'call_id': 'c1',
                  'text': 'void main() {}',
                },
                {
                  'type': 'tool_result',
                  'name': 'bash',
                  'call_id': 'c2',
                  'text': '1 failed',
                  'is_error': true,
                },
              ],
            },
            {
              'id': 'q',
              'role': 'assistant',
              'stop_reason': 'tool_use',
              'blocks': [
                {
                  'type': 'tool_call',
                  'name': 'AskUserQuestion',
                  'call_id': 'c3',
                  'input': {
                    'questions': [
                      {
                        'question': 'Fix the failing test or revert?',
                        'header': 'Decision',
                        'multiSelect': false,
                        'options': [
                          {
                            'label': 'Fix the test',
                            'description': 'Update the adapter expectation',
                          },
                          {
                            'label': 'Revert the change',
                            'description': 'Restore the previous behavior',
                          },
                        ],
                      },
                    ],
                  },
                },
              ],
            },
            {
              'id': 'c',
              'role': 'assistant',
              'stop_reason': 'stop',
              'blocks': [
                {
                  'type': 'text',
                  'text': 'One test fails in the terminal adapter.',
                },
              ],
            },
          ],
        },
      });
      await tester.pumpWidget(
        MaterialApp(
          theme: ccbDarkTheme(),
          home: MediaQuery(
            data: const MediaQueryData(size: Size(390, 640)),
            child: Scaffold(
              body: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: ConversationBubble(
                    expanded: true,
                    onToggleExpanded: (_) {},
                    item: item,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/ios_native_turn_work_log.png'),
      );
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );
}
