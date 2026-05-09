export type AgentKind = "claude" | "codex" | "gemini" | "cursor";

export type SessionStatus = "idle" | "live" | "error" | "archived";

export interface DetectedCLI {
  kind: AgentKind;
  path: string;
  version: string | null;
}

export interface Project {
  id: string;
  name: string;
  rootPath: string;
  createdAt: string;
  lastOpenedAt: string;
  pinned: boolean;
}

export interface AgentSession {
  id: string;
  projectId: string;
  agentKind: AgentKind;
  displayName: string;
  worktreePath: string;
  branchName: string;
  status: SessionStatus;
  hasUnread: boolean;
  createdAt: string;
}

export interface InboxMessage {
  id: string;
  from: string;
  to: string;
  ts: string;
  subject: string;
  body: string;
  ref?: string;
}

export interface Tab {
  id: string;
  type: "home" | "project";
  projectId?: string;
  label: string;
}

export const AGENT_META: Record<AgentKind, { label: string; icon: string; binary: string; installHint: string }> = {
  claude: { label: "Claude Code", icon: "sparkles", binary: "claude", installHint: "npm i -g @anthropic-ai/claude-code" },
  codex: { label: "Codex", icon: "terminal", binary: "codex", installHint: "npm i -g @openai/codex" },
  gemini: { label: "Gemini", icon: "star", binary: "gemini", installHint: "npm i -g @anthropic-ai/gemini-cli" },
  cursor: { label: "Cursor", icon: "mouse-pointer", binary: "cursor-agent", installHint: "Install from cursor.com" },
};
