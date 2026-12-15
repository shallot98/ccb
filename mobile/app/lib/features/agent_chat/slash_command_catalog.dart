/// Curated provider slash-command catalog for composer autocomplete.
///
/// The catalog is intentionally shallow: every entry is a built-in command
/// whose spelling is verified against the provider's documented or in-repo
/// behavior. Commands that exist only as per-user custom skills are not
/// listable from the client and are deliberately absent.
library;

class SlashCommandEntry {
  const SlashCommandEntry({
    required this.command,
    required this.descriptionEn,
    required this.descriptionZh,
  });

  final String command;
  final String descriptionEn;
  final String descriptionZh;

  String description({required bool chinese}) =>
      chinese ? descriptionZh : descriptionEn;
}

const List<SlashCommandEntry> _claudeCommands = [
  SlashCommandEntry(
    command: '/model',
    descriptionEn: 'Choose or switch the model',
    descriptionZh: '查看或切换模型',
  ),
  SlashCommandEntry(
    command: '/compact',
    descriptionEn: 'Compact the conversation context',
    descriptionZh: '压缩当前会话上下文',
  ),
  SlashCommandEntry(
    command: '/clear',
    descriptionEn: 'Clear conversation history',
    descriptionZh: '清空会话历史',
  ),
  SlashCommandEntry(
    command: '/review',
    descriptionEn: 'Review changes in the workspace',
    descriptionZh: '审查工作区改动',
  ),
  SlashCommandEntry(
    command: '/cost',
    descriptionEn: 'Show token usage and cost',
    descriptionZh: '查看 token 用量与费用',
  ),
  SlashCommandEntry(
    command: '/usage',
    descriptionEn: 'Show plan usage limits',
    descriptionZh: '查看套餐用量',
  ),
  SlashCommandEntry(
    command: '/context',
    descriptionEn: 'Inspect context usage',
    descriptionZh: '查看上下文占用',
  ),
  SlashCommandEntry(
    command: '/init',
    descriptionEn: 'Initialize project memory file',
    descriptionZh: '初始化项目记忆文件',
  ),
  SlashCommandEntry(
    command: '/memory',
    descriptionEn: 'Edit memory files',
    descriptionZh: '编辑记忆文件',
  ),
  SlashCommandEntry(
    command: '/doctor',
    descriptionEn: 'Check installation health',
    descriptionZh: '检查安装健康状态',
  ),
  SlashCommandEntry(
    command: '/login',
    descriptionEn: 'Sign in to the provider account',
    descriptionZh: '登录账号',
  ),
  SlashCommandEntry(
    command: '/logout',
    descriptionEn: 'Sign out of the provider account',
    descriptionZh: '登出账号',
  ),
  SlashCommandEntry(
    command: '/permissions',
    descriptionEn: 'Manage tool permissions',
    descriptionZh: '管理工具权限',
  ),
  SlashCommandEntry(
    command: '/hooks',
    descriptionEn: 'Manage lifecycle hooks',
    descriptionZh: '管理生命周期钩子',
  ),
  SlashCommandEntry(
    command: '/mcp',
    descriptionEn: 'Manage MCP servers',
    descriptionZh: '管理 MCP 服务器',
  ),
  SlashCommandEntry(
    command: '/agents',
    descriptionEn: 'Manage subagents',
    descriptionZh: '管理子代理',
  ),
  SlashCommandEntry(
    command: '/config',
    descriptionEn: 'Open configuration',
    descriptionZh: '打开配置',
  ),
  SlashCommandEntry(
    command: '/status',
    descriptionEn: 'Show session status',
    descriptionZh: '查看会话状态',
  ),
  SlashCommandEntry(
    command: '/export',
    descriptionEn: 'Export the conversation',
    descriptionZh: '导出会话',
  ),
  SlashCommandEntry(
    command: '/resume',
    descriptionEn: 'Resume a previous session',
    descriptionZh: '恢复之前的会话',
  ),
  SlashCommandEntry(
    command: '/vim',
    descriptionEn: 'Toggle vim key bindings',
    descriptionZh: '切换 vim 键位',
  ),
  SlashCommandEntry(
    command: '/terminal-setup',
    descriptionEn: 'Configure terminal integration',
    descriptionZh: '配置终端集成',
  ),
  SlashCommandEntry(
    command: '/help',
    descriptionEn: 'Show help',
    descriptionZh: '查看帮助',
  ),
  SlashCommandEntry(
    command: '/exit',
    descriptionEn: 'Exit the session',
    descriptionZh: '退出会话',
  ),
];

const List<SlashCommandEntry> _codexCommands = [
  SlashCommandEntry(
    command: '/model',
    descriptionEn: 'Choose or switch the model',
    descriptionZh: '查看或切换模型',
  ),
  SlashCommandEntry(
    command: '/compact',
    descriptionEn: 'Compact the conversation context',
    descriptionZh: '压缩当前会话上下文',
  ),
  SlashCommandEntry(
    command: '/new',
    descriptionEn: 'Start a new session',
    descriptionZh: '开始新会话',
  ),
  SlashCommandEntry(
    command: '/resume',
    descriptionEn: 'Resume a previous session',
    descriptionZh: '恢复之前的会话',
  ),
  SlashCommandEntry(
    command: '/approvals',
    descriptionEn: 'Configure approval policy',
    descriptionZh: '配置审批策略',
  ),
  SlashCommandEntry(
    command: '/review',
    descriptionEn: 'Review changes in the workspace',
    descriptionZh: '审查工作区改动',
  ),
  SlashCommandEntry(
    command: '/status',
    descriptionEn: 'Show session status',
    descriptionZh: '查看会话状态',
  ),
  SlashCommandEntry(
    command: '/diff',
    descriptionEn: 'Show the working tree diff',
    descriptionZh: '查看工作区 diff',
  ),
  SlashCommandEntry(
    command: '/init',
    descriptionEn: 'Initialize project instructions file',
    descriptionZh: '初始化项目说明文件',
  ),
  SlashCommandEntry(
    command: '/mcp',
    descriptionEn: 'Manage MCP servers',
    descriptionZh: '管理 MCP 服务器',
  ),
  SlashCommandEntry(
    command: '/logout',
    descriptionEn: 'Sign out of the provider account',
    descriptionZh: '登出账号',
  ),
  SlashCommandEntry(
    command: '/quit',
    descriptionEn: 'Exit the session',
    descriptionZh: '退出会话',
  ),
];

const List<SlashCommandEntry> _piCommands = [
  SlashCommandEntry(
    command: '/new',
    descriptionEn: 'Start a fresh context',
    descriptionZh: '开始新的上下文',
  ),
  SlashCommandEntry(
    command: '/compact',
    descriptionEn: 'Compact the conversation context',
    descriptionZh: '压缩当前会话上下文',
  ),
  SlashCommandEntry(
    command: '/model',
    descriptionEn: 'Choose or switch the model',
    descriptionZh: '查看或切换模型',
  ),
  SlashCommandEntry(
    command: '/settings',
    descriptionEn: 'Open settings',
    descriptionZh: '打开设置',
  ),
  SlashCommandEntry(
    command: '/quit',
    descriptionEn: 'Exit the session',
    descriptionZh: '退出会话',
  ),
];

const List<SlashCommandEntry> _ompCommands = [
  SlashCommandEntry(
    command: '/new',
    descriptionEn: 'Start a new session',
    descriptionZh: '开始新会话',
  ),
  SlashCommandEntry(
    command: '/compact',
    descriptionEn: 'Compact the conversation context',
    descriptionZh: '压缩当前会话上下文',
  ),
  SlashCommandEntry(
    command: '/model',
    descriptionEn: 'Choose or switch the model',
    descriptionZh: '查看或切换模型',
  ),
  SlashCommandEntry(
    command: '/quit',
    descriptionEn: 'Exit the session',
    descriptionZh: '退出会话',
  ),
];

const List<SlashCommandEntry> _agyCommands = [
  SlashCommandEntry(
    command: '/compress',
    descriptionEn: 'Compress the conversation context',
    descriptionZh: '压缩当前会话上下文',
  ),
  SlashCommandEntry(
    command: '/help',
    descriptionEn: 'Show help',
    descriptionZh: '查看帮助',
  ),
  SlashCommandEntry(
    command: '/quit',
    descriptionEn: 'Exit the session',
    descriptionZh: '退出会话',
  ),
];

/// Slash commands verified for [provider]. Unknown providers get an empty
/// catalog instead of a wrong one.
List<SlashCommandEntry> slashCommandsForProvider(String provider) {
  return switch (provider.trim().toLowerCase()) {
    'claude' => _claudeCommands,
    'codex' => _codexCommands,
    'pi' => _piCommands,
    'omp' => _ompCommands,
    'agy' => _agyCommands,
    _ => const [],
  };
}

/// The slash-command query typed at the start of [text], or null when the
/// draft is not a command fragment. Only the first line can start a command
/// and it must contain no whitespace yet.
String? slashCommandQuery(String text) {
  if (text.isEmpty || !text.startsWith('/')) {
    return null;
  }
  final firstLineEnd = text.indexOf('\n');
  final firstLine = firstLineEnd < 0 ? text : text.substring(0, firstLineEnd);
  if (firstLine.contains(' ') || firstLine.contains('\t')) {
    return null;
  }
  return firstLine.substring(1);
}

/// Entries in [catalog] whose command starts with [query]; an empty query
/// lists the whole catalog.
List<SlashCommandEntry> filterSlashCommands(
  List<SlashCommandEntry> catalog,
  String query,
) {
  if (query.isEmpty) {
    return catalog;
  }
  final needle = query.toLowerCase();
  return [
    for (final entry in catalog)
      if (entry.command.toLowerCase().substring(1).startsWith(needle)) entry,
  ];
}
