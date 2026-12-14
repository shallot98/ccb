import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../app/chat_background.dart';
import '../../l10n/ccb_mobile_localizations.dart';
import '../../models/ccb_project.dart';
import '../../widgets/working_status_style.dart';

class IosProjects extends StatefulWidget {
  const IosProjects({
    required this.onRefresh,
    required this.onTerminal,
    required this.onSettings,
    required this.rows,
    this.summary,
    super.key,
  });

  final VoidCallback onRefresh;
  final VoidCallback onTerminal;
  final VoidCallback onSettings;
  final Widget Function(String query) rows;
  final Widget? summary;

  @override
  State<IosProjects> createState() => _IosProjectsState();
}

class _IosProjectsState extends State<IosProjects> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final strings = CcbMobileLocalizations.of(context);
    final theme = Theme.of(context);
    final multi = widget.summary != null;
    return CcbWorkspaceBackground(
      child: Scaffold(
        backgroundColor: ccbWorkspaceBackgroundEnabled(context)
            ? Colors.transparent
            : null,
        body: SafeArea(
          child: Padding(
            key: ValueKey(
              multi ? 'multi-host-project-list-screen' : 'project-list-screen',
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        strings.projects,
                        style: theme.textTheme.headlineSmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      key: const ValueKey('project-list-refresh-action'),
                      tooltip: strings.refreshProjects,
                      onPressed: widget.onRefresh,
                      icon: const Icon(CupertinoIcons.refresh),
                    ),
                    IconButton(
                      key: const ValueKey('project-list-terminal-action'),
                      tooltip: strings.openTerminal,
                      onPressed: widget.onTerminal,
                      icon: const Icon(
                        CupertinoIcons.chevron_left_slash_chevron_right,
                      ),
                    ),
                    IconButton(
                      key: const ValueKey('project-list-settings-action'),
                      tooltip: strings.settings,
                      onPressed: widget.onSettings,
                      icon: const Icon(CupertinoIcons.gear),
                    ),
                  ],
                ),
                if (multi) widget.summary!,
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: CupertinoSearchTextField(
                    key: const ValueKey('ios-project-search'),
                    placeholder: strings.isChinese
                        ? '搜索项目或路径'
                        : 'Search projects or paths',
                    onChanged: (value) =>
                        setState(() => _query = value.trim().toLowerCase()),
                    onSubmitted: (_) => FocusScope.of(context).unfocus(),
                  ),
                ),
                Expanded(child: widget.rows(_query)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

bool projectMatches(CcbProject project, String query) =>
    project.displayName.toLowerCase().contains(query) ||
    project.root.toLowerCase().contains(query);

class IosProjectRow extends StatelessWidget {
  const IosProjectRow({
    required this.project,
    required this.onOpen,
    required this.working,
    required this.unread,
    super.key,
  });

  final CcbProject project;
  final VoidCallback onOpen;
  final bool working;
  final bool unread;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = CcbMobileLocalizations.of(context);
    final colors = theme.colorScheme;
    final recent = ccbProjectRecentActivityAt(project)?.toLocal();
    final local = MaterialLocalizations.of(context);
    final health = project.health.trim();
    return CupertinoButton(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 10),
      onPressed: onOpen,
      child: Row(
        children: [
          Icon(
            project.favorite ? CupertinoIcons.star_fill : CupertinoIcons.folder,
            size: 21,
            color: project.favorite ? colors.primary : colors.onSurfaceVariant,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (unread)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: Icon(
                          CupertinoIcons.circle_fill,
                          semanticLabel: strings.unreadBadgeLabel,
                          size: 9,
                          color: colors.primary,
                        ),
                      ),
                    Expanded(
                      child: Text(
                        project.displayName,
                        style: theme.textTheme.titleMedium,
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ),
                    if (recent != null)
                      Text(
                        DateUtils.isSameDay(recent, DateTime.now())
                            ? local.formatTimeOfDay(
                                TimeOfDay.fromDateTime(recent),
                                alwaysUse24HourFormat:
                                    MediaQuery.alwaysUse24HourFormatOf(context),
                              )
                            : local.formatShortMonthDay(recent),
                        style: theme.textTheme.bodySmall,
                      ),
                  ],
                ),
                if (project.root.isNotEmpty)
                  Text(
                    project.root,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall,
                  ),
                if (working)
                  Text(
                    project.workingAgentCount > 0
                        ? strings.agentWorkingCountLabel(
                            project.workingAgentCount,
                          )
                        : strings.agentStateWorking,
                    key: ValueKey('project-working-count-${project.id}'),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: workingStatusAccent(colors),
                    ),
                  ),
                if (health.isNotEmpty && health != 'unknown')
                  Text(
                    health,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall,
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(CupertinoIcons.chevron_right, size: 14, color: colors.outline),
        ],
      ),
    );
  }
}
