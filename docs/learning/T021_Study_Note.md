---
title: T021 Chat Shell with Mock Responses — Study Note
task_id: T021
sprint: SP01
branch: 34-t021-chat-shell-with-mock-responses
owner: Isira
status: review
version: 0.1
last_updated: 2026-11-29
related_docs: [../design.md, ../setup.md, ../task.md, ../changelog.md]
requirements: ["Grounded conversation interface shell with mock answers (SRS FR-11–15)"]
interfaces: []
---

# T021 Chat Shell with Mock Responses

## 1. Purpose
- T021 implements the grounded conversation interface shell for follow-up Q&A in Subsystem SS4 (*Routing, Fusion, Enrichment & Interaction*) [design.md §2; SRS §2.1.2].
- It provides the UI and state management foundation for downstream conversation tasks: T046 (Conversation layer v1) and T047 (Chat wiring and persistence boundary).

## 2. Scope
- In scope (UI & State Management):
  - Data model for chat messages (`chat_message.dart`).
  - Mock chat repository returning grounded responses for user questions (`mock_chat_repository.dart`).
  - Riverpod `NotifierProvider` state management (`chat_provider.dart`).
  - Figma-faithful UI widgets: `ChatTopBar`, `ResultContextHeader`, `ChatBubble`, `SuggestedQuestionPills`, and `ChatInputBar`.
  - Main host screen (`chat_screen.dart`) with tablet responsive layout support (`ResponsiveLayout`).
  - Widget tests verifying initial context rendering, message history, suggested question pill taps, and mock assistant responses.
- Out of scope: Live Gemini backend proxy streaming or local database chat persistence (handled in T046/T047).

## 3. Concepts and How It Works
- **Grounded Result Context Header:** Displays the active result item (`Oat Biscuits`, `94%` confidence badge) as a top anchor above message history.
- **Visual Styling:** Matches Figma design specifications (purple right-aligned user speech bubbles, white left-aligned card response bubbles with source attribution footers, and suggested quick question pills).
- **State Management:** Riverpod 3.x `Notifier<ChatState>` manages message history and loading state.

## 4. Verification and Evidence
- `dart format .` — verified clean formatting.
- `flutter analyze` — 0 errors, 0 warnings.
- `flutter test test/features/chat/chat_screen_test.dart` — passed all widget tests.
