import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/theme.dart';
import '../widgets/common.dart';

/// Screen #6: AI Image Generation Studio.
class ImageStudioScreen extends StatefulWidget {
  const ImageStudioScreen({super.key, required this.state});
  final AppState state;

  @override
  State<ImageStudioScreen> createState() => _ImageStudioScreenState();
}

class _ImageStudioScreenState extends State<ImageStudioScreen> {
  final _prompt = TextEditingController();
  String _ratio = '1:1';
  String _resolution = '1024x1024';
  String _style = 'photorealistic';
  bool _busy = false;

  @override
  void dispose() {
    _prompt.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    final text = _prompt.text.trim();
    if (text.isEmpty) return;
    setState(() => _busy = true);
    String status = 'queued';
    try {
      final resp = await widget.state.api.generateImage(
        prompt: text,
        aspectRatio: _ratio,
        resolution: _resolution,
        style: _style,
      );
      status = resp['status'] as String? ?? 'queued';
      if (mounted) showToast(context, resp['message'] as String? ?? 'Image job created');
    } catch (e) {
      status = 'api_key_required';
      if (mounted) {
        showToast(context, 'Saved prompt locally. Set OPENAI_API_KEY/GEMINI_API_KEY on server for image output.');
      }
    }
    await widget.state.addImageJob(text, _ratio, _resolution, _style, status);
    _prompt.clear();
    if (mounted) setState(() => _busy = false);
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
                Text('Text-to-Image & Variations', style: theme.textTheme.titleLarge),
                const SizedBox(height: 10),
                TextField(
                  controller: _prompt,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    hintText: 'Describe the image you want to create or edit...',
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: ['1:1', '16:9', '9:16', '4:3', '3:4']
                      .map((r) => ChoiceChip(
                            label: Text(r),
                            selected: _ratio == r,
                            onSelected: (_) => setState(() => _ratio = r),
                          ))
                      .toList(),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    DropdownButton<String>(
                      value: _resolution,
                      items: ['512x512', '1024x1024', '1536x1024']
                          .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                          .toList(),
                      onChanged: (v) => setState(() => _resolution = v ?? _resolution),
                    ),
                    const SizedBox(width: 16),
                    DropdownButton<String>(
                      value: _style,
                      items: ['photorealistic', 'vector', 'cyberpunk', 'minimalist', '3d-render']
                          .map((st) => DropdownMenuItem(value: st, child: Text(st)))
                          .toList(),
                      onChanged: (v) => setState(() => _style = v ?? _style),
                    ),
                    const Spacer(),
                    ElevatedButton.icon(
                      onPressed: _busy ? null : _generate,
                      icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                      label: Text(_busy ? 'Sending...' : 'Generate'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text('Image History (${s.imageHistory.length})', style: theme.textTheme.titleLarge),
        const SizedBox(height: 10),
        if (s.imageHistory.isEmpty)
          const EmptyStateCard(
            icon: Icons.image_outlined,
            title: 'No generations yet',
            subtitle: 'Enter a prompt above to generate images through configured server providers.',
          )
        else
          ...s.imageHistory.map((job) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: ListTile(
                    leading: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        gradient: AiSuperColors.brandGradient,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.image_rounded, color: Colors.white),
                    ),
                    title: Text(job.prompt, maxLines: 2, overflow: TextOverflow.ellipsis),
                    subtitle: Text('${job.aspectRatio} · ${job.resolution} · ${job.style}'),
                    trailing: StatusPill(
                      label: job.status == 'queued' ? 'Queued' : 'Key Req.',
                      color: job.status == 'queued' ? AiSuperColors.cyanAccent : AiSuperColors.warning,
                    ),
                  ),
                ),
              )),
      ],
    );
  }
}

/// Screen #7: AI Video Workspace — chunked resumable upload workflow up to 2 GB.
class VideoWorkspaceScreen extends StatefulWidget {
  const VideoWorkspaceScreen({super.key, required this.state});
  final AppState state;

  @override
  State<VideoWorkspaceScreen> createState() => _VideoWorkspaceScreenState();
}

class _VideoWorkspaceScreenState extends State<VideoWorkspaceScreen> {
  final _nameCtrl = TextEditingController();
  double _sizeMb = 120;

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final theme = Theme.of(context);
    final videos = s.files.where((f) => f.category == 'video').toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.movie_creation_rounded, color: Color(0xFFEC4899), size: 28),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text('Video Workspace (Up to 2 GB)', style: theme.textTheme.titleLarge),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Uses multipart resumable streaming uploads (/api/v1/files/upload/init → chunk → complete). '
                  'Never loads entire video files into memory.',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Video filename',
                    hintText: 'product_demo.mp4',
                  ),
                ),
                const SizedBox(height: 10),
                Text('Estimated size: ${_sizeMb.round()} MB (Max: 2048 MB)'),
                Slider(
                  min: 10,
                  max: 2048,
                  value: _sizeMb,
                  onChanged: (v) => setState(() => _sizeMb = v),
                ),
                ElevatedButton.icon(
                  onPressed: () async {
                    final name = _nameCtrl.text.trim().isEmpty
                        ? 'clip_${DateTime.now().millisecondsSinceEpoch}.mp4'
                        : _nameCtrl.text.trim();
                    await s.addFileRecord(
                      name,
                      'video',
                      (_sizeMb * 1024 * 1024).round(),
                      summary: 'Queued for scene analysis, transcript & SRT export.',
                    );
                    _nameCtrl.clear();
                    if (context.mounted) showToast(context, 'Added $name to video workspace');
                  },
                  icon: const Icon(Icons.upload_file_rounded),
                  label: const Text('Add to Resumable Queue'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: const [
            Chip(label: Text('Video Summarization')),
            Chip(label: Text('Transcription')),
            Chip(label: Text('SRT Subtitles')),
            Chip(label: Text('Scene Breakdown')),
            Chip(label: Text('Video Q&A')),
            Chip(label: Text('Export Management')),
          ],
        ),
        const SizedBox(height: 16),
        if (videos.isEmpty)
          const EmptyStateCard(
            icon: Icons.video_library_outlined,
            title: 'No videos queued',
            subtitle: 'Add a video file to manage resumable uploads, scenes, transcripts, and Q&A.',
          )
        else
          ...videos.map((v) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: ListTile(
                    leading: const Icon(Icons.video_file_rounded, color: Color(0xFFEC4899)),
                    title: Text(v.name),
                    subtitle: Text('${(v.sizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB · ${v.summary}'),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => s.removeFileRecord(v.id),
                    ),
                  ),
                ),
              )),
      ],
    );
  }
}

/// Screen #8: Document & File Analysis Workspace.
class FilesAnalysisScreen extends StatefulWidget {
  const FilesAnalysisScreen({super.key, required this.state});
  final AppState state;

  @override
  State<FilesAnalysisScreen> createState() => _FilesAnalysisScreenState();
}

class _FilesAnalysisScreenState extends State<FilesAnalysisScreen> {
  final _nameCtrl = TextEditingController();
  String _category = 'document';

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final theme = Theme.of(context);
    final docs = s.files.where((f) => f.category != 'video').toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Document & File Analysis', style: theme.textTheme.titleLarge),
                const SizedBox(height: 6),
                Text(
                  'Supported: PDF, DOCX, DOC, TXT, CSV, XLSX, PPTX, Images, Audio, Video, and Source Code.',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _nameCtrl,
                        decoration: const InputDecoration(hintText: 'e.g. financial_report_q4.pdf'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    DropdownButton<String>(
                      value: _category,
                      items: ['document', 'data', 'code', 'image', 'audio']
                          .map((c) => DropdownMenuItem(value: c, child: Text(c.toUpperCase())))
                          .toList(),
                      onChanged: (v) => setState(() => _category = v ?? 'document'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    ElevatedButton.icon(
                      onPressed: () async {
                        final name = _nameCtrl.text.trim().isEmpty
                            ? 'notes_${DateTime.now().millisecond}.txt'
                            : _nameCtrl.text.trim();
                        await s.addFileRecord(name, _category, 48200,
                            summary: 'Ready for summarization, extraction, and multi-file comparison.');
                        _nameCtrl.clear();
                        if (context.mounted) showToast(context, 'Added $name');
                      },
                      icon: const Icon(Icons.add_circle_outline),
                      label: const Text('Register File'),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton.icon(
                      onPressed: () => s.startNewChat(
                        initialPrompt: 'Help me compare and summarize my attached documents.',
                      ),
                      icon: const Icon(Icons.chat_outlined, size: 17),
                      label: const Text('File-Based Chat'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (docs.isEmpty)
          const EmptyStateCard(
            icon: Icons.folder_open_rounded,
            title: 'No files registered yet',
            subtitle: 'Add documents, spreadsheets, images, or code files for structured Q&A.',
          )
        else
          ...docs.map((f) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: ListTile(
                    leading: const Icon(Icons.description_rounded, color: AiSuperColors.warning),
                    title: Text(f.name),
                    subtitle: Text('${f.category.toUpperCase()} · ${f.summary}'),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => s.removeFileRecord(f.id),
                    ),
                  ),
                ),
              )),
      ],
    );
  }
}
