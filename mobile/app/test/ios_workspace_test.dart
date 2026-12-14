import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ccb_mobile/ccb_mobile.dart';
import 'package:ccb_mobile/features/project_home/project_chat_header.dart';
import 'package:ccb_mobile/features/project_home/project_home_scaffold_host.dart';

void main() {
  group('iOS project list', () {
    testWidgets(
      'renders large-title search header and filters rows',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          MaterialApp(
            home: ProjectHomeServerProjectListHost(
              projects: [
                _project('alpha', '/srv/alpha'),
                _project('beta-tools', '/srv/beta'),
              ],
              onRefreshProjects: () {},
              onOpenTerminal: () {},
              onOpenSettings: () {},
              onOpenProject: (_) {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('ios-project-search')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('project-open-alpha')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('project-open-beta-tools')),
          findsOneWidget,
        );

        await tester.enterText(
          find.byKey(const ValueKey('ios-project-search')),
          'beta',
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey('project-open-alpha')), findsNothing);
        expect(
          find.byKey(const ValueKey('project-open-beta-tools')),
          findsOneWidget,
        );
      },
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    );

    testWidgets(
      'android keeps the original compact list without search',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: ProjectHomeServerProjectListHost(
              projects: [_project('alpha', '/srv/alpha')],
              onRefreshProjects: () {},
              onOpenTerminal: () {},
              onOpenSettings: () {},
              onOpenProject: (_) {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey('ios-project-search')), findsNothing);
        expect(
          find.byKey(const ValueKey('project-open-alpha')),
          findsOneWidget,
        );
      },
      variant: TargetPlatformVariant.only(TargetPlatform.android),
    );
  });

  group('iOS chat header', () {
    testWidgets(
      'keeps back and terminal visible, moves refresh into menu',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final view = _view();
        var terminalCalls = 0;
        var refreshCalls = 0;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SafeArea(
                child: ProjectChatHeader(
                  view: view,
                  selectedAgent: view.agents.first,
                  onBack: () {},
                  onExpandAgents: () {},
                  onRefreshConversation: () => refreshCalls++,
                  onOpenTerminal: () => terminalCalls++,
                  onOpenConnectionDetails: () {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('project-back-button')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('open-agent-terminal-button')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('agent-conversation-refresh-action')),
          findsNothing,
        );

        await tester.tap(
          find.byKey(const ValueKey('project-chat-overflow-action')),
        );
        await tester.pumpAndSettle();
        expect(find.byType(CupertinoActionSheet), findsOneWidget);

        await tester.tap(
          find.byKey(const ValueKey('agent-conversation-refresh-action')),
        );
        await tester.pumpAndSettle();
        expect(refreshCalls, 1);

        await tester.tap(
          find.byKey(const ValueKey('open-agent-terminal-button')),
        );
        expect(terminalCalls, 1);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    );
  });
}

CcbProject _project(String id, String root) {
  return CcbProject(id: id, displayName: id, root: root);
}

CcbProjectView _view() {
  return CcbProjectView(
    project: const CcbProject(
      id: 'proj-demo',
      displayName: 'demo',
      root: '/srv/ccb/demo',
    ),
    namespaceEpoch: 1,
    tmuxSocketPath: '/tmp/ccb-demo/tmux.sock',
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
        agents: ['lead'],
      ),
    ],
    agents: const [
      CcbAgent(
        name: 'lead',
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
}
