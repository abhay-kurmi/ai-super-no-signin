import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:uuid/uuid.dart';

import '../core/app_state.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../widgets/common.dart';

/// Screen #9: AI Search & Deep Research Workspace.
class ResearchScreen extends StatefulWidget {
  const ResearchScreen({super.key, required this.state});
  final AppState state;

  @override
  State<ResearchScreen> createState() => _ResearchScreenState();
}

class _ResearchScreenState extends State<ResearchScreen> {
  final _query = TextEditingController();
  String _depth = 'standard';
  bool _loading = false;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _run() async {
    final q = _query.text.trim();
    if (q.isEmpty) return;
    setState(() => _loading = true);
    String report;
    try {
      final resp = await widget.state.api.runResearch(
        query: q,
        depth: _depth,
        modelId: widget.state.selectedModelId,
      );
      report = resp['report'] as String? ?? '';
    } catch (e) {
      report =
          'Live research requires an active AI SUPER backend with a configured provider API key.\n\n'
          'Error details: $e';
    }
    await widget.state.addResearchEntry(q, _depth, report);
    _query.clear();
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('AI Search & Deep Research', style: theme.textTheme.titleLarge),
                const SizedBox(height: 6),
                Text('Structured synthesis briefs with assumptions, caveats, and follow-up tracks.',
                    style: theme.textTheme.bodyMedium),
                const SizedBox(height: 12),
                TextField(
                  controller: _query,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    hintText: 'What topic should AI SUPER research?',
                    prefixIcon: Icon(Icons.travel_explore_rounded),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    ...['quick', 'standard', 'deep'].map((d) => Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(d.toUpperCase()),
                            selected: _depth == d,
                            onSelected: (_) => setState(() => _depth = d),
                          ),
                        )),
                    const Spacer(),
                    ElevatedButton(
                      onPressed: _loading ? null : _run,
                      child: Text(_loading ? 'Researching...' : 'Run'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        if (s.researchHistory.isEmpty)
          const EmptyStateCard(
            icon: Icons.menu_book_rounded,
            title: 'No research briefs yet',
            subtitle: 'Submit a query above to produce a structured report with follow-ups.',
          )
        else
          ...s.researchHistory.map((r) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Card(
                  child: ExpansionTile(
                    title: Text(r.query, maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Text('${r.depth.toUpperCase()} · ${r.createdAt.toLocal().toString().substring(0, 16)}'),
                    childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    children: [
                      RichMessageView(text: r.report),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerRight,
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: r.report));
                            showToast(context, 'Report copied');
                          },
                          icon: const Icon(Icons.copy, size: 15),
                          label: const Text('Copy Report'),
                        ),
                      ),
                    ],
                  ),
                ),
              )),
      ],
    );
  }
}

/// Screen #10: AI Coding Workspace (inspired by modern AI IDEs, sandboxed safely).
class CodingWorkspaceScreen extends StatefulWidget {
  const CodingWorkspaceScreen({super.key, required this.state});
  final AppState state;

  @override
  State<CodingWorkspaceScreen> createState() => _CodingWorkspaceScreenState();
}

class _CodingWorkspaceScreenState extends State<CodingWorkspaceScreen> {
  final Map<String, String> _files = {
    'main.py': 'from fastapi import FastAPI\n\napp = FastAPI(title="AI SUPER Service")\n\n@app.get("/health")\ndef health():\n    return {"status": "ok", "auth_required": False}\n',
    'app.dart': 'import "package:flutter/material.dart";\n\nclass HelloCard extends StatelessWidget {\n  const HelloCard({super.key});\n\n  @override\n  Widget build(BuildContext context) {\n    return const Card(child: Padding(padding: EdgeInsets.all(16), child: Text("AI SUPER")));\n  }\n}\n',
    'schema.sql': 'CREATE TABLE conversations (\n  id TEXT PRIMARY KEY,\n  title TEXT NOT NULL,\n  is_pinned BOOLEAN DEFAULT FALSE\n);\n',
  };
  String _selectedFile = 'main.py';
  late TextEditingController _editor;
  final List<String> _terminalLogs = [
    '[sandbox] Isolated workspace initialized. Arbitrary host execution is disabled.',
    '[git] Branch: main (clean working tree)',
  ];

  @override
  void initState() {
    super.initState();
    _editor = TextEditingController(text: _files[_selectedFile]);
  }

  @override
  void dispose() {
    _editor.dispose();
    super.dispose();
  }

  void _selectFile(String name) {
    _files[_selectedFile] = _editor.text;
    setState(() {
      _selectedFile = name;
      _editor.text = _files[name] ?? '';
    });
  }

  void _askCodingAction(String action) {
    final code = _editor.text;
    widget.state.startNewChat(
      initialPrompt: '$action this file ($_selectedFile):\n```\n$code\n```',
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          Container(
            color: theme.colorScheme.surface,
            child: const TabBar(
              tabs: [
                Tab(icon: Icon(Icons.code, size: 18), text: 'Editor'),
                Tab(icon: Icon(Icons.folder_copy_outlined, size: 18), text: 'Explorer'),
                Tab(icon: Icon(Icons.terminal_rounded, size: 18), text: 'Terminal'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              children: [
                // Editor Tab
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          StatusPill(label: _selectedFile, color: AiSuperColors.cyanAccent),
                          ActionChip(
                            label: const Text('Explain'),
                            onPressed: () => _askCodingAction('Explain'),
                          ),
                          ActionChip(
                            label: const Text('Review'),
                            onPressed: () => _askCodingAction('Code review'),
                          ),
                          ActionChip(
                            label: const Text('Debug'),
                            onPressed: () => _askCodingAction('Find bugs in'),
                          ),
                          ActionChip(
                            label: const Text('Write Tests'),
                            onPressed: () => _askCodingAction('Generate unit tests for'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Expanded(
                        child: TextField(
                          controller: _editor,
                          maxLines: null,
                          expands: true,
                          textAlignVertical: TextAlignVertical.top,
                          style: const TextStyle(fontFamily: 'monospace', fontSize: 13.2, height: 1.5),
                          decoration: const InputDecoration(
                            alignLabelWithHint: true,
                            contentPadding: EdgeInsets.all(14),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // File Explorer Tab
                ListView(
                  padding: const EdgeInsets.all(12),
                  children: [
                    ElevatedButton.icon(
                      onPressed: () {
                        final name = 'script_${_files.length + 1}.py';
                        setState(() {
                          _files[name] = '# New AI SUPER workspace file\n';
                        });
                        _selectFile(name);
                      },
                      icon: const Icon(Icons.note_add_outlined),
                      label: const Text('New File'),
                    ),
                    const SizedBox(height: 12),
                    ..._files.keys.map((name) => Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            selected: name == _selectedFile,
                            leading: const Icon(Icons.insert_drive_file_outlined),
                            title: Text(name, style: const TextStyle(fontFamily: 'monospace')),
                            onTap: () {
                              _selectFile(name);
                              showToast(context, 'Opened $name in Editor tab');
                            },
                          ),
                        )),
                  ],
                ),
                // Terminal Tab
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      const StatusPill(
                        label: 'Safe Isolated Preview — No arbitrary host shell execution',
                        color: AiSuperColors.warning,
                        icon: Icons.security_rounded,
                      ),
                      const SizedBox(height: 10),
                      Expanded(
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0A0F1D),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AiSuperColors.darkBorder),
                          ),
                          child: ListView(
                            children: _terminalLogs
                                .map((l) => Padding(
                                      padding: const EdgeInsets.only(bottom: 6),
                                      child: SelectableText(
                                        l,
                                        style: const TextStyle(
                                          color: Color(0xFF22D3EE),
                                          fontFamily: 'monospace',
                                          fontSize: 12.5,
                                        ),
                                      ),
                                    ))
                                .toList(),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        children: [
                          OutlinedButton(
                            onPressed: () => setState(() => _terminalLogs.add(
                                r'$ git status -> On branch main, 3 local workspace files')),
                            child: const Text('git status'),
                          ),
                          OutlinedButton(
                            onPressed: () => setState(() => _terminalLogs.add(
                                r'$ syntax check -> Connect isolated container runner (gVisor/Docker) for live exec')),
                            child: const Text('Run Check'),
                          ),
                          OutlinedButton(
                            onPressed: () => setState(_terminalLogs.clear),
                            child: const Text('Clear'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Screen #11: AI Agents Workspace (8 agents, tool permissions, confirmation gate, run logs).
class AgentsScreen extends StatefulWidget {
  const AgentsScreen({super.key, required this.state});
  final AppState state;

  @override
  State<AgentsScreen> createState() => _AgentsScreenState();
}

class _AgentsScreenState extends State<AgentsScreen> {
  Future<void> _launchAgent(AgentInfo agent) async {
    final taskCtrl = TextEditingController();
    final task = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Run ${agent.name}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Tools: ${agent.allowedTools.join(", ")}', style: const TextStyle(fontSize: 12)),
            Text('Max steps: ${agent.maxSteps}', style: const TextStyle(fontSize: 12)),
            const SizedBox(height: 12),
            TextField(
              controller: taskCtrl,
              maxLines: 3,
              decoration: const InputDecoration(hintText: 'Describe the task for this agent...'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, taskCtrl.text), child: const Text('Continue')),
        ],
      ),
    );
    if (task == null || task.trim().isEmpty || !mounted) return;

    var approved = !agent.requiresConfirmation;
    if (agent.requiresConfirmation) {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Confirm Sensitive Action'),
          content: Text(
            '${agent.name} has permission-gated tools (${agent.allowedTools.join(", ")}). '
            'Approve execution for this task?',
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Deny')),
            ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Approve')),
          ],
        ),
      );
      if (confirm != true) return;
      approved = true;
    }

    String status = 'completed';
    String output = '';
    try {
      final resp = await widget.state.api.executeAgent(
        agentId: agent.id,
        task: task.trim(),
        modelId: widget.state.selectedModelId,
        approvedSensitive: approved,
      );
      status = resp['status'] as String? ?? 'completed';
      output = resp['output'] as String? ?? '';
    } catch (e) {
      status = 'provider_required';
      output = 'Connect AI SUPER backend with a provider key to execute ${agent.name}.\nDetails: $e';
    }

    await widget.state.addAgentRun(AgentRunLog(
      id: const Uuid().v4(),
      agentId: agent.id,
      agentName: agent.name,
      task: task.trim(),
      status: status,
      output: output,
      createdAt: DateTime.now(),
    ));
    if (mounted) showToast(context, '${agent.name}: $status');
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Specialized AI Agents (${s.agents.length})', style: theme.textTheme.titleLarge),
        const SizedBox(height: 10),
        ...s.agents.map((a) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(child: Text(a.name, style: theme.textTheme.titleMedium)),
                          StatusPill(
                            label: a.requiresConfirmation ? 'Confirm Gate' : a.category,
                            color: a.requiresConfirmation
                                ? AiSuperColors.warning
                                : AiSuperColors.cyanAccent,
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(a.description, style: theme.textTheme.bodyMedium),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        children: a.allowedTools
                            .map((t) => Chip(label: Text(t, style: const TextStyle(fontSize: 11))))
                            .toList(),
                      ),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerRight,
                        child: ElevatedButton.icon(
                          onPressed: () => _launchAgent(a),
                          icon: const Icon(Icons.play_arrow_rounded, size: 18),
                          label: const Text('Run Agent'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )),
        if (s.agentRuns.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text('Activity Log (${s.agentRuns.length})', style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          ...s.agentRuns.map((r) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ExpansionTile(
                  title: Text('${r.agentName}: ${r.task}', maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Text(r.status),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  children: [SelectableText(r.output)],
                ),
              )),
        ],
      ],
    );
  }
}

/// Screen #12: Projects & Workspaces (no sign-in required).
class ProjectsScreen extends StatelessWidget {
  const ProjectsScreen({super.key, required this.state});
  final AppState state;

  Future<void> _createDialog(BuildContext context) async {
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final instrCtrl = TextEditingController();
    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New Project Workspace'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Project Name')),
              const SizedBox(height: 10),
              TextField(controller: descCtrl, decoration: const InputDecoration(labelText: 'Description')),
              const SizedBox(height: 10),
              TextField(
                controller: instrCtrl,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Custom Project Instructions'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Create')),
        ],
      ),
    );
    if (created == true && nameCtrl.text.trim().isNotEmpty) {
      await state.createProject(nameCtrl.text, descCtrl.text, instrCtrl.text, '#7C3AED');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(child: Text('Projects & Workspaces', style: theme.textTheme.titleLarge)),
            ElevatedButton.icon(
              onPressed: () => _createDialog(context),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('New Project'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (state.projects.isEmpty)
          EmptyStateCard(
            icon: Icons.folder_outlined,
            title: 'No projects yet',
            subtitle: 'Create anonymous local workspaces to group instructions, files, and chats.',
            actionLabel: 'Create Project',
            onAction: () => _createDialog(context),
          )
        else
          ...state.projects.map((p) {
            final color = AiSuperColors.accentFromHex(p.colorHex);
            final chatCount = state.chats.where((c) => c.projectId == p.id).length;
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(Icons.folder_rounded, color: color),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(p.name, style: theme.textTheme.titleMedium),
                              Text('$chatCount conversation(s)', style: theme.textTheme.labelSmall),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Export JSON',
                          icon: const Icon(Icons.download_outlined),
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: jsonEncode(p.toJson())));
                            showToast(context, 'Project exported to clipboard as JSON');
                          },
                        ),
                        IconButton(
                          tooltip: 'Delete project',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => state.deleteProject(p.id),
                        ),
                      ],
                    ),
                    if (p.description.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(p.description, style: theme.textTheme.bodyMedium),
                    ],
                    if (p.instructions.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text('Instructions: ${p.instructions}',
                          style: theme.textTheme.bodyMedium?.copyWith(fontStyle: FontStyle.italic)),
                    ],
                    const SizedBox(height: 10),
                    ElevatedButton.icon(
                      onPressed: () => state.startNewChat(projectId: p.id),
                      icon: const Icon(Icons.add_comment_outlined, size: 17),
                      label: const Text('New Chat in Project'),
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}
