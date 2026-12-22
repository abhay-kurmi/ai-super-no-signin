import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import 'api_client.dart';
import 'models.dart';
import 'storage.dart';

enum AppRoute {
  dashboard,
  chat,
  models,
  voice,
  images,
  video,
  files,
  research,
  coding,
  agents,
  projects,
  history,
  search,
  appearanceSettings,
  aiSettings,
  privacySettings,
  dataManagement,
  help,
  admin,
}

class AppState extends ChangeNotifier {
  AppState(this._store)
      : api = AiSuperApiClient(
          baseUrl: 'http://10.0.2.2:8000',
          installationId: _store.installationId,
        );

  final LocalStore _store;
  final AiSuperApiClient api;
  final _uuid = const Uuid();

  AppRoute currentRoute = AppRoute.dashboard;
  ThemeMode themeMode = ThemeMode.dark;
  String accentHex = '#3B82F6';
  String language = 'en';
  String voiceName = 'Nova';
  String customInstructions = '';
  bool memoryEnabled = true;
  bool compactMode = false;
  bool streamEnabled = true;
  double temperature = 0.7;

  String selectedModelId = 'gemini-2.5-flash';
  String fallbackModelId = 'gpt-4o-mini';
  String backendUrl = 'http://10.0.2.2:8000';
  bool backendOnline = false;
  String backendStatusText = 'Offline / Local-First Mode';
  List<String> configuredProviders = [];

  List<AIModelInfo> models = List<AIModelInfo>.from(kDefaultModels);
  List<AgentInfo> agents = List<AgentInfo>.from(kDefaultAgents);
  List<ChatThread> chats = [];
  List<ProjectItem> projects = [];
  List<FileRecord> files = [];
  List<ResearchEntry> researchHistory = [];
  List<ImageJob> imageHistory = [];
  List<AgentRunLog> agentRuns = [];

  String? activeChatId;
  bool isGenerating = false;
  StreamSubscription<Map<String, dynamic>>? _activeStream;

  String get installationId => _store.installationId;

  AIModelInfo get selectedModel =>
      models.firstWhere((m) => m.id == selectedModelId, orElse: () => models.first);

  ChatThread? get activeChat {
    if (activeChatId == null) return null;
    for (final c in chats) {
      if (c.id == activeChatId) return c;
    }
    return null;
  }

  List<ChatThread> get sortedChats {
    final copy = List<ChatThread>.from(chats);
    copy.sort((a, b) {
      if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
      return b.updatedAt.compareTo(a.updatedAt);
    });
    return copy;
  }

  Future<void> init() async {
    api.installationId = _store.installationId;
    final snap = _store.loadSnapshot();
    if (snap != null) {
      final tm = snap['themeMode'] as String? ?? 'dark';
      themeMode = tm == 'light'
          ? ThemeMode.light
          : (tm == 'system' ? ThemeMode.system : ThemeMode.dark);
      accentHex = snap['accentHex'] as String? ?? '#3B82F6';
      language = snap['language'] as String? ?? 'en';
      voiceName = snap['voiceName'] as String? ?? 'Nova';
      customInstructions = snap['customInstructions'] as String? ?? '';
      memoryEnabled = snap['memoryEnabled'] as bool? ?? true;
      compactMode = snap['compactMode'] as bool? ?? false;
      streamEnabled = snap['streamEnabled'] as bool? ?? true;
      temperature = (snap['temperature'] as num? ?? 0.7).toDouble();
      selectedModelId = snap['selectedModelId'] as String? ?? 'gemini-2.5-flash';
      fallbackModelId = snap['fallbackModelId'] as String? ?? 'gpt-4o-mini';
      backendUrl = snap['backendUrl'] as String? ?? 'http://10.0.2.2:8000';
      api.baseUrl = backendUrl;
      chats = (snap['chats'] as List<dynamic>? ?? [])
          .map((e) => ChatThread.fromJson(e as Map<String, dynamic>))
          .toList();
      projects = (snap['projects'] as List<dynamic>? ?? [])
          .map((e) => ProjectItem.fromJson(e as Map<String, dynamic>))
          .toList();
      files = (snap['files'] as List<dynamic>? ?? [])
          .map((e) => FileRecord.fromJson(e as Map<String, dynamic>))
          .toList();
      researchHistory = (snap['researchHistory'] as List<dynamic>? ?? [])
          .map((e) => ResearchEntry.fromJson(e as Map<String, dynamic>))
          .toList();
      imageHistory = (snap['imageHistory'] as List<dynamic>? ?? [])
          .map((e) => ImageJob.fromJson(e as Map<String, dynamic>))
          .toList();
      agentRuns = (snap['agentRuns'] as List<dynamic>? ?? [])
          .map((e) => AgentRunLog.fromJson(e as Map<String, dynamic>))
          .toList();
    } else {
      // Seed clean starter project so workspace immediately feels welcoming without fake AI outputs
      projects = [
        ProjectItem(
          id: _uuid.v4(),
          name: 'Getting Started Workspace',
          description: 'Organize notes, prompts, and files without signing in.',
          instructions: 'Respond concisely with structured markdown and clear next steps.',
          colorHex: '#3B82F6',
          createdAt: DateTime.now(),
        ),
      ];
      await _persist();
    }
    notifyListeners();
    unawaited(refreshBackendStatus());
  }

  Future<void> _persist() async {
    await _store.saveSnapshot({
      'themeMode': themeMode == ThemeMode.light
          ? 'light'
          : (themeMode == ThemeMode.system ? 'system' : 'dark'),
      'accentHex': accentHex,
      'language': language,
      'voiceName': voiceName,
      'customInstructions': customInstructions,
      'memoryEnabled': memoryEnabled,
      'compactMode': compactMode,
      'streamEnabled': streamEnabled,
      'temperature': temperature,
      'selectedModelId': selectedModelId,
      'fallbackModelId': fallbackModelId,
      'backendUrl': backendUrl,
      'chats': chats.map((c) => c.toJson()).toList(),
      'projects': projects.map((p) => p.toJson()).toList(),
      'files': files.map((f) => f.toJson()).toList(),
      'researchHistory': researchHistory.map((r) => r.toJson()).toList(),
      'imageHistory': imageHistory.map((i) => i.toJson()).toList(),
      'agentRuns': agentRuns.map((r) => r.toJson()).toList(),
    });
  }

  void navigate(AppRoute route) {
    currentRoute = route;
    notifyListeners();
  }

  Future<void> setBackendUrl(String url) async {
    backendUrl = url.trim().isEmpty ? 'http://10.0.2.2:8000' : url.trim();
    api.baseUrl = backendUrl;
    await _persist();
    await refreshBackendStatus();
  }

  Future<void> refreshBackendStatus() async {
    try {
      final h = await api.checkHealth();
      backendOnline = h['status'] == 'ok';
      configuredProviders = (h['configured_providers'] as List<dynamic>? ?? []).cast<String>();
      backendStatusText = configuredProviders.isEmpty
          ? 'Backend Online (Configure provider API keys)'
          : 'Backend Online · ${configuredProviders.length} provider(s) ready';
      final remoteModels = await api.fetchModels();
      models = models.map((local) {
        final match = remoteModels.cast<Map<String, dynamic>?>().firstWhere(
              (r) => r?['id'] == local.id,
              orElse: () => null,
            );
        if (match == null) return local;
        return local.copyWith(
          available: match['available'] as bool? ?? false,
          statusLabel: match['status_label'] as String? ?? 'API Key Required',
        );
      }).toList();
    } catch (_) {
      backendOnline = false;
      configuredProviders = [];
      backendStatusText = 'Local-First Mode (Backend unreachable)';
      models = List<AIModelInfo>.from(kDefaultModels);
    }
    notifyListeners();
  }

  Future<ChatThread> startNewChat({String? projectId, String? initialPrompt}) async {
    final now = DateTime.now();
    final chat = ChatThread(
      id: _uuid.v4(),
      title: initialPrompt != null && initialPrompt.trim().isNotEmpty
          ? (initialPrompt.trim().length > 42
              ? '${initialPrompt.trim().substring(0, 42)}...'
              : initialPrompt.trim())
          : 'New Conversation',
      modelId: selectedModelId,
      projectId: projectId,
      createdAt: now,
      updatedAt: now,
    );
    chats.insert(0, chat);
    activeChatId = chat.id;
    currentRoute = AppRoute.chat;
    await _persist();
    notifyListeners();
    if (initialPrompt != null && initialPrompt.trim().isNotEmpty) {
      unawaited(sendMessage(initialPrompt));
    }
    return chat;
  }

  void openChat(String id) {
    activeChatId = id;
    currentRoute = AppRoute.chat;
    notifyListeners();
  }

  Future<void> togglePinChat(String id) async {
    for (final c in chats) {
      if (c.id == id) {
        c.isPinned = !c.isPinned;
        break;
      }
    }
    await _persist();
    notifyListeners();
  }

  Future<void> renameChat(String id, String title) async {
    for (final c in chats) {
      if (c.id == id && title.trim().isNotEmpty) {
        c.title = title.trim();
        c.updatedAt = DateTime.now();
        break;
      }
    }
    await _persist();
    notifyListeners();
  }

  Future<void> deleteChat(String id) async {
    chats.removeWhere((c) => c.id == id);
    if (activeChatId == id) {
      activeChatId = chats.isEmpty ? null : chats.first.id;
    }
    await _persist();
    notifyListeners();
  }

  Future<void> setMessageFeedback(String chatId, String msgId, String? fb) async {
    for (final c in chats) {
      if (c.id != chatId) continue;
      for (final m in c.messages) {
        if (m.id == msgId) {
          m.feedback = m.feedback == fb ? null : fb;
          break;
        }
      }
    }
    await _persist();
    notifyListeners();
  }

  Future<void> stopGeneration() async {
    await _activeStream?.cancel();
    _activeStream = null;
    isGenerating = false;
    notifyListeners();
  }

  Future<void> editAndResend(String msgId, String newText) async {
    final chat = activeChat;
    if (chat == null || newText.trim().isEmpty) return;
    final idx = chat.messages.indexWhere((m) => m.id == msgId);
    if (idx == -1) return;
    chat.messages.removeRange(idx, chat.messages.length);
    await _persist();
    notifyListeners();
    await sendMessage(newText);
  }

  Future<void> regenerateLastResponse() async {
    final chat = activeChat;
    if (chat == null || chat.messages.isEmpty) return;
    if (chat.messages.last.role == 'assistant') {
      chat.messages.removeLast();
    }
    final lastUser = chat.messages.lastWhere(
      (m) => m.role == 'user',
      orElse: () => ChatMessage(id: '', role: 'user', content: '', createdAt: DateTime.now()),
    );
    if (lastUser.content.isEmpty) return;
    final prompt = lastUser.content;
    chat.messages.removeWhere((m) => m.id == lastUser.id);
    await sendMessage(prompt);
  }

  Future<void> sendMessage(String text, {List<String> attachments = const []}) async {
    final prompt = text.trim();
    if (prompt.isEmpty) return;
    if (activeChat == null) {
      await startNewChat();
    }
    final chat = activeChat!;
    if (chat.messages.isEmpty && chat.title == 'New Conversation') {
      chat.title = prompt.length > 42 ? '${prompt.substring(0, 42)}...' : prompt;
    }

    final history = chat.messages
        .where((m) => !m.isError)
        .map((m) => {'role': m.role, 'content': m.content})
        .toList();

    chat.messages.add(
      ChatMessage(
        id: _uuid.v4(),
        role: 'user',
        content: prompt,
        createdAt: DateTime.now(),
        modelId: selectedModelId,
        attachments: attachments,
      ),
    );
    chat.updatedAt = DateTime.now();

    final reply = ChatMessage(
      id: _uuid.v4(),
      role: 'assistant',
      content: '',
      createdAt: DateTime.now(),
      modelId: selectedModelId,
    );
    chat.messages.add(reply);
    isGenerating = true;
    notifyListeners();

    String sysPrompt = 'You are AI SUPER, a helpful, concise, accurate AI assistant.';
    if (chat.projectId != null) {
      final proj = projects.where((p) => p.id == chat.projectId).firstOrNull;
      if (proj != null && proj.instructions.trim().isNotEmpty) {
        sysPrompt = '$sysPrompt\n\nProject instructions: ${proj.instructions.trim()}';
      }
    }
    if (customInstructions.trim().isNotEmpty) {
      sysPrompt = '$sysPrompt\n\nUser custom instructions: ${customInstructions.trim()}';
    }

    final completer = Completer<void>();
    String? streamErr;
    _activeStream = api
        .streamCompletion(
          prompt: prompt,
          modelId: selectedModelId,
          systemPrompt: sysPrompt,
          history: history,
          temperature: temperature,
        )
        .listen(
      (event) {
        final type = event['type'] as String? ?? '';
        if (type == 'delta') {
          reply.content += event['text'] as String? ?? '';
          notifyListeners();
        } else if (type == 'meta') {
          reply.tokensIn = event['tokens_in'] as int? ?? 0;
          reply.tokensOut = event['tokens_out'] as int? ?? 0;
        } else if (type == 'error') {
          streamErr = event['message'] as String? ?? 'Provider error';
        }
      },
      onError: (Object err) {
        streamErr = 'Could not reach backend ($backendUrl). '
            'Connect the AI SUPER FastAPI server with GEMINI_API_KEY, OPENAI_API_KEY, '
            'ANTHROPIC_API_KEY, or OLLAMA_BASE_URL for live AI responses.\n\nDetails: $err';
        if (!completer.isCompleted) completer.complete();
      },
      onDone: () {
        if (!completer.isCompleted) completer.complete();
      },
    );

    await completer.future;
    _activeStream = null;
    isGenerating = false;

    if (streamErr != null && reply.content.isEmpty) {
      chat.messages.removeLast();
      chat.messages.add(
        ChatMessage(
          id: _uuid.v4(),
          role: 'assistant',
          content: streamErr!,
          createdAt: DateTime.now(),
          modelId: selectedModelId,
          isError: true,
        ),
      );
    }
    chat.updatedAt = DateTime.now();
    await _persist();
    notifyListeners();
  }

  // Projects CRUD
  Future<void> createProject(String name, String description, String instructions, String colorHex) async {
    projects.insert(
      0,
      ProjectItem(
        id: _uuid.v4(),
        name: name.trim(),
        description: description.trim(),
        instructions: instructions.trim(),
        colorHex: colorHex,
        createdAt: DateTime.now(),
      ),
    );
    await _persist();
    notifyListeners();
  }

  Future<void> renameProject(String id, String name, String instructions) async {
    for (final p in projects) {
      if (p.id == id) {
        p.name = name.trim();
        p.instructions = instructions.trim();
        break;
      }
    }
    await _persist();
    notifyListeners();
  }

  Future<void> deleteProject(String id) async {
    projects.removeWhere((p) => p.id == id);
    for (final c in chats) {
      if (c.projectId == id) c.projectId = null;
    }
    await _persist();
    notifyListeners();
  }

  // Files & Video local queue records
  Future<void> addFileRecord(String name, String category, int sizeBytes, {String summary = ''}) async {
    files.insert(
      0,
      FileRecord(
        id: _uuid.v4(),
        name: name,
        category: category,
        sizeBytes: sizeBytes,
        status: category == 'video' ? 'chunked_ready' : 'indexed_local',
        addedAt: DateTime.now(),
        summary: summary,
      ),
    );
    await _persist();
    notifyListeners();
  }

  Future<void> removeFileRecord(String id) async {
    files.removeWhere((f) => f.id == id);
    await _persist();
    notifyListeners();
  }

  Future<void> addResearchEntry(String query, String depth, String report) async {
    researchHistory.insert(
      0,
      ResearchEntry(
        id: _uuid.v4(),
        query: query,
        depth: depth,
        report: report,
        createdAt: DateTime.now(),
      ),
    );
    await _persist();
    notifyListeners();
  }

  Future<void> addImageJob(String prompt, String ratio, String resolution, String style, String status) async {
    imageHistory.insert(
      0,
      ImageJob(
        id: _uuid.v4(),
        prompt: prompt,
        aspectRatio: ratio,
        resolution: resolution,
        style: style,
        status: status,
        createdAt: DateTime.now(),
      ),
    );
    await _persist();
    notifyListeners();
  }

  Future<void> addAgentRun(AgentRunLog log) async {
    agentRuns.insert(0, log);
    await _persist();
    notifyListeners();
  }

  // Settings
  Future<void> setThemeMode(ThemeMode mode) async {
    themeMode = mode;
    await _persist();
    notifyListeners();
  }

  Future<void> setAccentHex(String hex) async {
    accentHex = hex;
    await _persist();
    notifyListeners();
  }

  Future<void> setSelectedModel(String id) async {
    selectedModelId = id;
    await _persist();
    notifyListeners();
  }

  Future<void> setFallbackModel(String id) async {
    fallbackModelId = id;
    await _persist();
    notifyListeners();
  }

  Future<void> updateAiPrefs({
    String? instructions,
    String? lang,
    String? voice,
    bool? stream,
    double? temp,
    bool? memory,
    bool? compact,
  }) async {
    if (instructions != null) customInstructions = instructions;
    if (lang != null) language = lang;
    if (voice != null) voiceName = voice;
    if (stream != null) streamEnabled = stream;
    if (temp != null) temperature = temp;
    if (memory != null) memoryEnabled = memory;
    if (compact != null) compactMode = compact;
    await _persist();
    notifyListeners();
  }

  Future<void> rotateAnonymousId() async {
    api.installationId = await _store.rotateInstallationId();
    notifyListeners();
  }

  String exportBackupJson() {
    return const JsonEncoder.withIndent('  ').convert({
      'app': 'AI SUPER',
      'version': '1.0.0',
      'exported_at': DateTime.now().toIso8601String(),
      'installation_id': installationId,
      'themeMode': themeMode.name,
      'selectedModelId': selectedModelId,
      'customInstructions': customInstructions,
      'chats': chats.map((c) => c.toJson()).toList(),
      'projects': projects.map((p) => p.toJson()).toList(),
      'files': files.map((f) => f.toJson()).toList(),
      'researchHistory': researchHistory.map((r) => r.toJson()).toList(),
      'imageHistory': imageHistory.map((i) => i.toJson()).toList(),
    });
  }

  int get localStorageBytes => _store.estimatedBytes();

  Future<void> clearAllLocalData() async {
    chats.clear();
    projects.clear();
    files.clear();
    researchHistory.clear();
    imageHistory.clear();
    agentRuns.clear();
    activeChatId = null;
    await _store.clearAll();
    notifyListeners();
  }
}
