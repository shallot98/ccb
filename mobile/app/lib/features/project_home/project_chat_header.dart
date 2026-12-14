import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../app/ios_theme.dart';

import '../../l10n/ccb_mobile_localizations.dart';
import '../../models/ccb_agent.dart';
import '../../models/ccb_project_view.dart';
import '../provider_control/provider_control_sheet.dart';

class ProjectChatHeader extends StatelessWidget {
  const ProjectChatHeader({
    required this.view,
    required this.selectedAgent,
    required this.onBack,
    required this.onOpenTerminal,
    required this.onOpenConnectionDetails,
    this.onRefreshConversation,
    this.onShowChat,
    this.onOpenProviderControl,
    this.terminalMode = false,
    this.onExpandAgents,
    this.activity,
    super.key,
  });

  final CcbProjectView view;
  final CcbAgent? selectedAgent;
  final VoidCallback? onBack;
  final VoidCallback? onRefreshConversation;
  final VoidCallback? onOpenTerminal;
  final VoidCallback? onShowChat;
  final VoidCallback? onOpenProviderControl;
  final VoidCallback onOpenConnectionDetails;
  final bool terminalMode;
  final VoidCallback? onExpandAgents;
  final Widget? activity;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final strings = CcbMobileLocalizations.of(context);
    if (usesIosWorkspace) return _iosBar(context, strings);
    return SizedBox(
      key: const ValueKey('project-chat-header'),
      // Keep terminal geometry unchanged. Chat saves vertical chrome while
      // allowing the two identity lines to grow with accessibility text size.
      height: terminalMode
          ? 64
          : (MediaQuery.textScalerOf(context).scale(36) + 16).clamp(
              56.0,
              double.infinity,
            ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          children: [
            if (onBack != null)
              IconButton(
                key: const ValueKey('project-back-button'),
                tooltip: strings.projects,
                onPressed: onBack,
                icon: const Icon(Icons.arrow_back),
              ),
            Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: terminalMode ? 8 : 4),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      view.project.displayName,
                      key: const ValueKey('project-chat-title'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleMedium,
                    ),
                    if (selectedAgent != null)
                      Text(
                        _agentProviderIdentity(
                          selectedAgent!,
                          pendingLabel: strings.providerPendingShort,
                        ),
                        key: const ValueKey('agent-provider-identity'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (onOpenProviderControl != null)
              IconButton(
                key: const ValueKey('agent-provider-control-action'),
                tooltip: strings.providerControl,
                onPressed: onOpenProviderControl,
                icon: const Icon(Icons.tune),
              ),
            if (onRefreshConversation != null)
              IconButton(
                key: const ValueKey('agent-conversation-refresh-action'),
                tooltip: strings.refreshConversation,
                onPressed: onRefreshConversation,
                icon: const Icon(Icons.refresh),
              ),
            IconButton(
              key: ValueKey(
                terminalMode
                    ? 'return-to-agent-chat-button'
                    : 'open-agent-terminal-button',
              ),
              tooltip: terminalMode
                  ? strings.returnToChat
                  : strings.openTerminal,
              onPressed: terminalMode ? onShowChat : onOpenTerminal,
              icon: Icon(
                terminalMode ? Icons.chat_bubble_outline : Icons.terminal,
              ),
            ),
            IconButton(
              key: const ValueKey('connection-details-action'),
              tooltip: strings.diagnostics,
              onPressed: onOpenConnectionDetails,
              icon: const Icon(Icons.more_vert),
            ),
          ],
        ),
      ),
    );
  }

  Widget _iosBar(BuildContext context, CcbMobileLocalizations strings) {
    final theme = Theme.of(context);
    final agent = selectedAgent;
    return Row(
      key: const ValueKey('project-chat-header'),
      children: [
        if (onBack != null)
          IconButton(
            key: const ValueKey('project-back-button'),
            tooltip: strings.projects,
            onPressed: onBack,
            icon: const Icon(CupertinoIcons.back),
          ),
        Expanded(
          child: InkWell(
            key: onExpandAgents == null
                ? null
                : const ValueKey('mobile-agent-switcher-expand-action'),
            onTap: onExpandAgents,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          view.project.displayName,
                          key: const ValueKey('project-chat-title'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                      if (onExpandAgents != null)
                        const Padding(
                          padding: EdgeInsets.only(left: 4),
                          child: Icon(CupertinoIcons.chevron_down, size: 13),
                        ),
                    ],
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          agent == null
                              ? strings.agents
                              : '${agent.name} · ${_agentProviderIdentity(agent, pendingLabel: strings.providerPendingShort)}',
                          key: const ValueKey('agent-provider-identity'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                      if (activity != null)
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: activity,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        IconButton(
          key: ValueKey(
            terminalMode
                ? 'return-to-agent-chat-button'
                : 'open-agent-terminal-button',
          ),
          tooltip: terminalMode ? strings.returnToChat : strings.openTerminal,
          onPressed: terminalMode ? onShowChat : onOpenTerminal,
          icon: Icon(
            terminalMode
                ? CupertinoIcons.chat_bubble
                : CupertinoIcons.chevron_left_slash_chevron_right,
          ),
        ),
        IconButton(
          key: const ValueKey('project-chat-overflow-action'),
          tooltip: MaterialLocalizations.of(context).moreButtonTooltip,
          onPressed: () => _actions(context, strings),
          icon: const Icon(CupertinoIcons.ellipsis_circle),
        ),
      ],
    );
  }

  Future<void> _actions(
    BuildContext context,
    CcbMobileLocalizations strings,
  ) async {
    final result = await showCupertinoModalPopup<VoidCallback>(
      context: context,
      builder: (sheet) {
        Widget action(String key, String title, VoidCallback callback) =>
            CupertinoActionSheetAction(
              key: ValueKey(key),
              onPressed: () => Navigator.pop(sheet, callback),
              child: Text(title),
            );
        return CupertinoActionSheet(
          title: Text(view.project.displayName),
          actions: [
            if (onOpenProviderControl != null)
              action(
                'agent-provider-control-action',
                strings.providerControl,
                onOpenProviderControl!,
              ),
            if (onRefreshConversation != null)
              action(
                'agent-conversation-refresh-action',
                strings.refreshConversation,
                onRefreshConversation!,
              ),
            action(
              'connection-details-action',
              strings.diagnostics,
              onOpenConnectionDetails,
            ),
          ],
          cancelButton: CupertinoActionSheetAction(
            onPressed: () => Navigator.pop(sheet),
            child: Text(strings.cancel),
          ),
        );
      },
    );
    if (context.mounted) result?.call();
  }
}

String _agentProviderIdentity(CcbAgent agent, {required String pendingLabel}) {
  final control = agent.providerControl;
  if (control != null) {
    final identity = providerIdentityText(control);
    return control.hasPendingChange ? '$identity · $pendingLabel' : identity;
  }
  return providerLabel(agent.provider);
}
