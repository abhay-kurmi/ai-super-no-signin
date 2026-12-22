# AI SUPER — Phase 1: Reference Application Research Report

**Date:** December 22, 2026  
**Product:** AI SUPER — Complete All-in-One AI Ecosystem (No Sign-In Edition)  
**Tagline:** `ONE APP. EVERY AI. UNLIMITED POSSIBILITIES.`

> [!NOTE]
> All observations below derive exclusively from publicly observable features, official documentation, and release notes as of December 2026. No proprietary code, branding, logos, private APIs, or protected assets are copied or assumed.

---

## 1. ChatGPT (OpenAI)

| Feature | Purpose | User Workflow | UI Layout & Color Scheme | Interactions | Expected Functionality | Technical Requirements | AI SUPER Implementation |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Chat Interface & Sidebar | Primary conversational hub with history navigation | Open app → type prompt → stream reply → manage thread in sidebar | Collapsible left sidebar (history/projects), clean centered transcript, floating bottom composer. High-contrast monochrome surfaces with subtle rounded bubbles. | Edit, regenerate, stop streaming, copy, pin, search, rename, delete, share, feedback thumbs | Multi-turn streaming markdown chat with code highlighting, math, tables | SSE streaming, token accounting, virtualized message list, local persistence | Full AI Chat screen with SSE streaming, edit/regenerate/stop, copy, pin, search, share, markdown + code blocks + tables + formulas |
| Projects | Organize related chats, files, and custom instructions | Create project → attach docs → add instructions → chat inside scoped context | Project cards/folders with nested chat list and file chips | Create, rename, delete, switch context, upload project files | Context-scoped conversations referencing project instructions/files | Relational `projects`, `project_files` tables, system-prompt injection | Projects & Workspaces module — fully anonymous, local + backend synced |
| Voice Conversation | Low-latency hands-free spoken interaction | Tap voice button → speak → live transcript + audio response → interrupt | Full-screen centered animated orb/waveform, mute/unmute, end call button | Voice activity detection, barge-in interrupt, voice picker | Real-time STT/TTS duplex audio session | WebRTC/WebSocket session broker, STT/TTS provider adapters | Live Voice Conversation screen with voice selector, mute/unmute, interrupt, waveform visualizer, live transcript, real session API |
| Image Generation | Create & conversationally edit visual media | Enter prompt + ratio/resolution → generate → iterate/download | Gallery grid with prompt composer and quick ratio pills | Generate, edit prompt, vary, download, view history | Server-side image generation and history persistence | Provider image adapter (OpenAI/Gemini), safe blob storage | Image Studio with text-to-image, variation prompt, aspect ratio/resolution selector, gallery & history |
| Deep Research & Search | Multi-step cited web synthesis | Toggle Research mode → submit question → track steps → read cited report | Progress stepper + structured report + citation chips | Follow-up questions, open source links, compare sources | Grounded answers with clickable citations | Search provider adapter + multi-step planner | Research Workspace with step timeline, source citations, comparison view, history |
| Canvas & Data Analysis | Collaborative side-by-side editing and tabular inspection | Ask to analyze CSV or write doc → edit side by side | Split pane (chat + document/code/table view) | Inline edits, export, copy | Document preview and tabular summary | File parser (CSV/XLSX/PDF), isolated execution sandbox | File Analysis & Coding Workspace with side-by-side preview and structured output |
| Model & Tool Selector | Switch reasoning/speed models and tools | Tap top header dropdown → pick model | Clean pill dropdown with capability badges | Switch model mid-app, inspect capabilities | Unified model metadata and availability check | Centralized Model Router + `/api/v1/models` | Provider & Model Picker showing real status (`Configured`/`Requires API Key`) |
| Settings | Configure theme, instructions, privacy | Open settings sheet/page | Grouped list tiles with toggles | Switch dark/light theme, edit custom instructions, export/clear data | Immediate persistence without account | Local store + `/api/v1/preferences` | Separate Appearance, AI, Privacy, and Local Data Management screens |

---

## 2. Google Gemini

| Feature | Purpose | User Workflow | UI Layout & Color Scheme | Interactions | Expected Functionality | Technical Requirements | AI SUPER Implementation |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Multimodal Input | Accept text, image, audio, video, and files in one composer | Tap attach → pick media → ask question | Pill composer with inline media thumbnails and quick tool chips | Preview, remove attachment, voice prompt | Cross-modal understanding | Multipart/resumable upload, MIME validation, provider multimodal payloads | Unified attachment tray supporting docs, images, audio, video, and code |
| Live Voice & Duplex | Continuous voice dialogue with live transcripts | Tap Live icon → speak → see live audio status & captions | Calm dark gradient backdrop with reactive pulse and caption feed | Mute, interrupt, voice selection, disconnect | Real-time status, transcript history | `/api/v1/voice/sessions` + audio streaming adapters | Live Voice screen with connection badge, VAD toggle, voice picker, transcript |
| Video Understanding | Summarize, transcribe, and Q&A over uploaded videos | Upload video (resumable for large files) → inspect timeline & summary | Video header card + upload progress + tabs (Summary, Transcript, Scenes, Q&A) | Resume upload, ask timestamped questions, export SRT/VTT | Streaming chunked upload up to 2 GB without loading whole file into RAM | Chunked resumable upload API, temp disk streaming, background job status | Video Workspace with real chunked upload client/server, scene breakdown, SRT export, Q&A |
| Deep Research | Cross-reference web sources and uploaded memos | Enter research query → review structured report | Clean editorial typography with citation badges | Follow-up research, export markdown report | Source list, comparison table, executive summary | Research orchestrator + citation validator | Research Workspace combining web mode & uploaded file context |
| File & Image Understanding | Extract structured facts from PDFs, spreadsheets, slides, photos | Attach file → prompt extraction/comparison | Split document summary cards + downloadable output | Compare multiple files, copy JSON/CSV/Markdown | Safe parsing of PDF, DOCX, TXT, CSV, XLSX, PPTX, source code | Server-side parsers, upload size/type checks | Document & File Analysis screen with multi-file queue and structured Q&A |
| Productivity Workflows | Rapid task execution & drafting | Quick-action cards from dashboard | Rounded prompt suggestion chips & modular cards | One-tap launch into specialized module | Fast cold-start utility | Direct navigation without login gate | Main Dashboard with instant launch tiles for all core studios |

---

## 3. Claude (Anthropic)

| Feature | Purpose | User Workflow | UI Layout & Color Scheme | Interactions | Expected Functionality | Technical Requirements | AI SUPER Implementation |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Minimalist Writing Interface | Distraction-free reading and long-form writing | Open chat/doc → focus on crisp editorial typography | Warm/calm low-noise spacing, generous line height, clean surface hierarchy | Copy, refine, compare drafts, export | Crisp Markdown, code, tables, LaTeX readability | Custom Markdown renderer + balanced typography tokens | Refined typography scale in both Dark & Light themes |
| Artifacts | Live previewable outputs (code, docs, HTML, tables, reports) | AI emits structured block → open side/modal preview | Toggleable code/preview pane | Copy, download, iterate | Structured artifact viewing without polluting scroll | Block parser for fenced artifacts | Artifact preview sheets inside Chat & Coding Workspace |
| Projects | Scoped knowledge base + custom instructions | Create workspace → attach reference files → start chats | Clean card grid with instruction box and file count | Search within project, export project JSON | Context prepending on every project chat | `projects` + `project_files` + export endpoint | Projects screen with instruction editor, attached files, scoped chats, JSON export |
| Coding Assistance | Explain, review, debug, and generate production code | Open code file → run review/explain/debug | Monospace code editor with syntax coloring and action bar | Language selector, run in sandbox note, diff view | Multi-language code generation & review | Provider coding prompts + isolated sandbox boundary | AI Coding Workspace with file explorer, syntax editor, console output, Git status stub/viewer, agent actions |
| Long-Context Analysis | Digest large documents and multi-file bundles | Upload multiple docs → run comparison/summary | File chip tray + long-context token indicator | Token usage meter, source switching | Context window tracking & truncation warnings | Token estimator + provider context metadata | Live token counter and context-budget badge per selected model |

---

## 4. Google Antigravity

| Feature | Purpose | User Workflow | UI Layout & Color Scheme | Interactions | Expected Functionality | Technical Requirements | AI SUPER Implementation |
| --- | --- | --- | --- | --- | --- | --- | --- |
| AI Coding Workspace | Integrated IDE-like coding environment | Browse files → edit code → invoke agent → review output | IDE split: file explorer + syntax editor + integrated terminal + agent drawer | Switch files, syntax highlight, run agent command, copy/diff | Real multi-file workspace editing in local/sandboxed scope | Local workspace model + backend sandboxed execution guardrails | Coding Workspace screen (Explorer, Editor, Terminal, Agent tabs on mobile; split panes on tablet/web) |
| Multi-Agent Workflows | Delegate specialized tasks to scoped agents | Choose agent → review permissions → execute → inspect logs | Agent cards with status pills, permission chips, and activity timeline | Toggle tools, set step limits, confirm sensitive actions | Permission-gated execution with full audit log | `agent_definitions`, `agent_runs`, approval gates | AI Agents Workspace with 8 specialized agents, tool permissions, execution limits, confirmation dialogs, and activity logs |
| Terminal & Verification | Run/inspect build & test outputs | Run safe command → view stdout/stderr | Dark monospace terminal panel with clear command prompt | Copy logs, clear buffer, run preset safe commands | Strict isolation; never run arbitrary unsandboxed host shell from public users | Isolated execution notice & safe command allowlist | Integrated Terminal console with safe sandboxed preview & confirmation gate |
| Task Artifacts & Feedback | High-level tracking of agent work | Open run log → inspect steps & output artifacts | Timeline cards with expand/collapse details | Approve/reject sensitive steps, export run log | Transparent execution trace | Structured run step storage | Agent run timeline + exportable audit records |

---

## 5. Key Differentiators of AI SUPER

1. **Zero Sign-In Architecture:** Opens Splash → Dashboard immediately. Zero login, signup, OTP, Google/Apple Sign-In, or account walls anywhere.
2. **Anonymous Installation Profile:** Automatically generates a local UUID installation ID (`X-Installation-Id`) for server-side rate limiting and scoped persistence without collecting PII.
3. **True Multi-Provider Router:** Unified server-side gateway for OpenAI, Google Gemini, Anthropic Claude, and OpenAI-compatible/local (e.g., Ollama) providers. Provider credentials stay strictly on the server.
4. **Honest Availability Reporting:** Never fakes live model responses when provider keys are missing. Clearly surfaces configuration status and allows offline local-first workspace management.
5. **Security Without Auth:** Sliding-window rate limits, strict file MIME/size validation, chunked resumable uploads up to 2 GB, HMAC-protected Admin Dashboard completely isolated from public UX, prompt-injection delimiters, and audit logging.
