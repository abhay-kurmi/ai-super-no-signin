class ChatMessage {
  ChatMessage({
    required this.id,
    required this.role,
    required this.content,
    required this.createdAt,
    this.modelId = '',
    this.tokensIn = 0,
    this.tokensOut = 0,
    this.feedback,
    this.isError = false,
    this.attachments = const [],
  });

  final String id;
  final String role; // 'user' | 'assistant' | 'system'
  String content;
  final DateTime createdAt;
  final String modelId;
  int tokensIn;
  int tokensOut;
  String? feedback; // 'up' | 'down' | null
  final bool isError;
  final List<String> attachments;

  Map<String, dynamic> toJson() => {
        'id': id,
        'role': role,
        'content': content,
        'createdAt': createdAt.toIso8601String(),
        'modelId': modelId,
        'tokensIn': tokensIn,
        'tokensOut': tokensOut,
        'feedback': feedback,
        'isError': isError,
        'attachments': attachments,
      };

  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
        id: j['id'] as String,
        role: j['role'] as String,
        content: j['content'] as String,
        createdAt: DateTime.tryParse(j['createdAt'] as String? ?? '') ?? DateTime.now(),
        modelId: j['modelId'] as String? ?? '',
        tokensIn: j['tokensIn'] as int? ?? 0,
        tokensOut: j['tokensOut'] as int? ?? 0,
        feedback: j['feedback'] as String?,
        isError: j['isError'] as bool? ?? false,
        attachments: (j['attachments'] as List<dynamic>? ?? []).cast<String>(),
      );
}

class ChatThread {
  ChatThread({
    required this.id,
    required this.title,
    required this.modelId,
    required this.createdAt,
    required this.updatedAt,
    this.projectId,
    this.isPinned = false,
    List<ChatMessage>? messages,
  }) : messages = messages ?? [];

  final String id;
  String title;
  String modelId;
  final DateTime createdAt;
  DateTime updatedAt;
  String? projectId;
  bool isPinned;
  final List<ChatMessage> messages;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'modelId': modelId,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        'projectId': projectId,
        'isPinned': isPinned,
        'messages': messages.map((m) => m.toJson()).toList(),
      };

  factory ChatThread.fromJson(Map<String, dynamic> j) => ChatThread(
        id: j['id'] as String,
        title: j['title'] as String? ?? 'New Conversation',
        modelId: j['modelId'] as String? ?? 'gemini-2.5-flash',
        createdAt: DateTime.tryParse(j['createdAt'] as String? ?? '') ?? DateTime.now(),
        updatedAt: DateTime.tryParse(j['updatedAt'] as String? ?? '') ?? DateTime.now(),
        projectId: j['projectId'] as String?,
        isPinned: j['isPinned'] as bool? ?? false,
        messages: (j['messages'] as List<dynamic>? ?? [])
            .map((e) => ChatMessage.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class ProjectItem {
  ProjectItem({
    required this.id,
    required this.name,
    required this.createdAt,
    this.description = '',
    this.instructions = '',
    this.colorHex = '#3B82F6',
    this.files = const [],
  });

  final String id;
  String name;
  String description;
  String instructions;
  String colorHex;
  final DateTime createdAt;
  List<String> files;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'instructions': instructions,
        'colorHex': colorHex,
        'createdAt': createdAt.toIso8601String(),
        'files': files,
      };

  factory ProjectItem.fromJson(Map<String, dynamic> j) => ProjectItem(
        id: j['id'] as String,
        name: j['name'] as String,
        description: j['description'] as String? ?? '',
        instructions: j['instructions'] as String? ?? '',
        colorHex: j['colorHex'] as String? ?? '#3B82F6',
        createdAt: DateTime.tryParse(j['createdAt'] as String? ?? '') ?? DateTime.now(),
        files: (j['files'] as List<dynamic>? ?? []).cast<String>(),
      );
}

class AIModelInfo {
  const AIModelInfo({
    required this.id,
    required this.providerId,
    required this.providerName,
    required this.displayName,
    required this.description,
    required this.contextWindow,
    this.supportsVision = false,
    this.supportsAudio = false,
    this.supportsVideo = false,
    this.supportsStreaming = true,
    this.supportsTools = false,
    this.available = false,
    this.statusLabel = 'Backend Key Required',
  });

  final String id;
  final String providerId;
  final String providerName;
  final String displayName;
  final String description;
  final int contextWindow;
  final bool supportsVision;
  final bool supportsAudio;
  final bool supportsVideo;
  final bool supportsStreaming;
  final bool supportsTools;
  final bool available;
  final String statusLabel;

  AIModelInfo copyWith({bool? available, String? statusLabel}) => AIModelInfo(
        id: id,
        providerId: providerId,
        providerName: providerName,
        displayName: displayName,
        description: description,
        contextWindow: contextWindow,
        supportsVision: supportsVision,
        supportsAudio: supportsAudio,
        supportsVideo: supportsVideo,
        supportsStreaming: supportsStreaming,
        supportsTools: supportsTools,
        available: available ?? this.available,
        statusLabel: statusLabel ?? this.statusLabel,
      );
}

class AgentInfo {
  const AgentInfo({
    required this.id,
    required this.name,
    required this.category,
    required this.description,
    required this.allowedTools,
    required this.maxSteps,
    required this.requiresConfirmation,
  });

  final String id;
  final String name;
  final String category;
  final String description;
  final List<String> allowedTools;
  final int maxSteps;
  final bool requiresConfirmation;
}

class AgentRunLog {
  AgentRunLog({
    required this.id,
    required this.agentId,
    required this.agentName,
    required this.task,
    required this.status,
    required this.output,
    required this.createdAt,
  });

  final String id;
  final String agentId;
  final String agentName;
  final String task;
  final String status;
  final String output;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'agentId': agentId,
        'agentName': agentName,
        'task': task,
        'status': status,
        'output': output,
        'createdAt': createdAt.toIso8601String(),
      };

  factory AgentRunLog.fromJson(Map<String, dynamic> j) => AgentRunLog(
        id: j['id'] as String,
        agentId: j['agentId'] as String,
        agentName: j['agentName'] as String,
        task: j['task'] as String,
        status: j['status'] as String,
        output: j['output'] as String,
        createdAt: DateTime.tryParse(j['createdAt'] as String? ?? '') ?? DateTime.now(),
      );
}

class FileRecord {
  FileRecord({
    required this.id,
    required this.name,
    required this.category,
    required this.sizeBytes,
    required this.status,
    required this.addedAt,
    this.summary = '',
  });

  final String id;
  final String name;
  final String category;
  final int sizeBytes;
  final String status;
  final DateTime addedAt;
  final String summary;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'category': category,
        'sizeBytes': sizeBytes,
        'status': status,
        'addedAt': addedAt.toIso8601String(),
        'summary': summary,
      };

  factory FileRecord.fromJson(Map<String, dynamic> j) => FileRecord(
        id: j['id'] as String,
        name: j['name'] as String,
        category: j['category'] as String,
        sizeBytes: j['sizeBytes'] as int? ?? 0,
        status: j['status'] as String? ?? 'local',
        addedAt: DateTime.tryParse(j['addedAt'] as String? ?? '') ?? DateTime.now(),
        summary: j['summary'] as String? ?? '',
      );
}

class ResearchEntry {
  ResearchEntry({
    required this.id,
    required this.query,
    required this.depth,
    required this.report,
    required this.createdAt,
  });

  final String id;
  final String query;
  final String depth;
  final String report;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'query': query,
        'depth': depth,
        'report': report,
        'createdAt': createdAt.toIso8601String(),
      };

  factory ResearchEntry.fromJson(Map<String, dynamic> j) => ResearchEntry(
        id: j['id'] as String,
        query: j['query'] as String,
        depth: j['depth'] as String,
        report: j['report'] as String,
        createdAt: DateTime.tryParse(j['createdAt'] as String? ?? '') ?? DateTime.now(),
      );
}

class ImageJob {
  ImageJob({
    required this.id,
    required this.prompt,
    required this.aspectRatio,
    required this.resolution,
    required this.style,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String prompt;
  final String aspectRatio;
  final String resolution;
  final String style;
  final String status;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'prompt': prompt,
        'aspectRatio': aspectRatio,
        'resolution': resolution,
        'style': style,
        'status': status,
        'createdAt': createdAt.toIso8601String(),
      };

  factory ImageJob.fromJson(Map<String, dynamic> j) => ImageJob(
        id: j['id'] as String,
        prompt: j['prompt'] as String,
        aspectRatio: j['aspectRatio'] as String,
        resolution: j['resolution'] as String,
        style: j['style'] as String,
        status: j['status'] as String,
        createdAt: DateTime.tryParse(j['createdAt'] as String? ?? '') ?? DateTime.now(),
      );
}

const List<AIModelInfo> kDefaultModels = [
  AIModelInfo(
    id: 'gemini-2.5-flash',
    providerId: 'gemini',
    providerName: 'Google Gemini',
    displayName: 'Gemini 2.5 Flash',
    description: 'Fast multimodal reasoning for chat, documents, images, and video.',
    contextWindow: 1000000,
    supportsVision: true,
    supportsAudio: true,
    supportsVideo: true,
    supportsTools: true,
  ),
  AIModelInfo(
    id: 'gemini-2.5-pro',
    providerId: 'gemini',
    providerName: 'Google Gemini',
    displayName: 'Gemini 2.5 Pro',
    description: 'Deep reasoning, research synthesis, and 2M token long-context analysis.',
    contextWindow: 2000000,
    supportsVision: true,
    supportsAudio: true,
    supportsVideo: true,
    supportsTools: true,
  ),
  AIModelInfo(
    id: 'gpt-4o',
    providerId: 'openai',
    providerName: 'OpenAI',
    displayName: 'GPT-4o',
    description: 'Flagship model for reasoning, vision, coding, and structured outputs.',
    contextWindow: 128000,
    supportsVision: true,
    supportsAudio: true,
    supportsTools: true,
  ),
  AIModelInfo(
    id: 'gpt-4o-mini',
    providerId: 'openai',
    providerName: 'OpenAI',
    displayName: 'GPT-4o Mini',
    description: 'Fast, low-latency everyday assistant for writing and code.',
    contextWindow: 128000,
    supportsVision: true,
    supportsTools: true,
  ),
  AIModelInfo(
    id: 'claude-sonnet-4-20250514',
    providerId: 'anthropic',
    providerName: 'Anthropic Claude',
    displayName: 'Claude Sonnet 4',
    description: 'Precision coding, artifacts, architecture, and editorial writing.',
    contextWindow: 200000,
    supportsVision: true,
    supportsTools: true,
  ),
  AIModelInfo(
    id: 'claude-3-5-haiku-latest',
    providerId: 'anthropic',
    providerName: 'Anthropic Claude',
    displayName: 'Claude 3.5 Haiku',
    description: 'Crisp summarization, editing, and rapid prototyping.',
    contextWindow: 200000,
    supportsVision: true,
    supportsTools: true,
  ),
  AIModelInfo(
    id: 'local-llama3.2',
    providerId: 'ollama',
    providerName: 'Ollama / Local',
    displayName: 'Llama 3.2 (Local)',
    description: 'Private local inference via your configured OLLAMA_BASE_URL.',
    contextWindow: 32768,
    supportsStreaming: true,
  ),
];

const List<AgentInfo> kDefaultAgents = [
  AgentInfo(
    id: 'research-agent',
    name: 'Research Agent',
    category: 'Research',
    description: 'Decomposes questions, compares sources, and prepares structured synthesis briefs.',
    allowedTools: ['web_search', 'source_compare', 'document_read'],
    maxSteps: 8,
    requiresConfirmation: false,
  ),
  AgentInfo(
    id: 'coding-agent',
    name: 'Coding Agent',
    category: 'Engineering',
    description: 'Plans architecture, generates modular code, reviews diffs, and proposes tests.',
    allowedTools: ['read_workspace', 'code_diff', 'static_review'],
    maxSteps: 10,
    requiresConfirmation: true,
  ),
  AgentInfo(
    id: 'writing-agent',
    name: 'Writing Agent',
    category: 'Creative',
    description: 'Drafts, polishes, summarizes, and adapts editorial and technical copy.',
    allowedTools: ['style_guide', 'document_read'],
    maxSteps: 5,
    requiresConfirmation: false,
  ),
  AgentInfo(
    id: 'data-agent',
    name: 'Data Analysis Agent',
    category: 'Analytics',
    description: 'Analyzes CSV/XLSX schemas, highlights trends, and writes SQL/Python snippets.',
    allowedTools: ['csv_parser', 'stats_summary', 'chart_spec'],
    maxSteps: 6,
    requiresConfirmation: false,
  ),
  AgentInfo(
    id: 'document-agent',
    name: 'Document Agent',
    category: 'Productivity',
    description: 'Extracts action items, clauses, and comparisons across multiple documents.',
    allowedTools: ['document_read', 'multi_file_compare'],
    maxSteps: 6,
    requiresConfirmation: false,
  ),
  AgentInfo(
    id: 'image-agent',
    name: 'Image Studio Agent',
    category: 'Media',
    description: 'Refines visual prompts, plans aspect ratios, variations, and art direction.',
    allowedTools: ['prompt_refine', 'image_generate'],
    maxSteps: 4,
    requiresConfirmation: false,
  ),
  AgentInfo(
    id: 'video-agent',
    name: 'Video Workspace Agent',
    category: 'Media',
    description: 'Structures scene breakdowns, summaries, SRT subtitles, and editing workflows.',
    allowedTools: ['transcript_read', 'srt_export', 'scene_breakdown'],
    maxSteps: 6,
    requiresConfirmation: false,
  ),
  AgentInfo(
    id: 'productivity-agent',
    name: 'Productivity Agent',
    category: 'Operations',
    description: 'Turns notes into prioritized plans and checklists with approval gates.',
    allowedTools: ['task_planner', 'checklist_export'],
    maxSteps: 5,
    requiresConfirmation: true,
  ),
];
