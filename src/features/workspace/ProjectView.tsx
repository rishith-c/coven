import { useAppStore } from "@/stores/app-store";
import { AGENT_META } from "@/lib/types";
import type { AgentKind } from "@/lib/types";
import { useState } from "react";
import { TerminalView } from "@/features/terminal/TerminalView";
import { Sparkles, Terminal as TerminalIcon, Star, MousePointer, Play, Plus, Circle } from "lucide-react";

const agentIcons: Record<AgentKind, React.ReactNode> = {
  claude: <Sparkles size={11} />,
  codex: <TerminalIcon size={11} />,
  gemini: <Star size={11} />,
  cursor: <MousePointer size={11} />,
};

export function ProjectView({ projectId }: { projectId: string }) {
  const { projects, sessions, addSession, detectedCLIs } = useAppStore();
  const project = projects.find((p) => p.id === projectId);
  const projectSessions = sessions.filter((s) => s.projectId === projectId);
  const [activeSessionId, setActiveSessionId] = useState<string | null>(
    projectSessions[0]?.id ?? null
  );
  const activeSession = sessions.find((s) => s.id === activeSessionId);

  if (!project) return null;

  const availableAgents = (Object.keys(AGENT_META) as AgentKind[]).filter(
    (kind) => detectedCLIs[kind] !== undefined && detectedCLIs[kind] !== null
  );

  const startSession = (kind: AgentKind) => {
    const id = crypto.randomUUID();
    addSession({
      id,
      projectId,
      agentKind: kind,
      displayName: `${AGENT_META[kind].label}`,
      worktreePath: project.rootPath,
      branchName: "main",
      status: "live" as const,
      hasUnread: false,
      createdAt: new Date().toISOString(),
    });
    setActiveSessionId(id);
  };

  return (
    <div className="h-full flex flex-col animate-fade-in">
      {/* Session bar */}
      <div className="flex items-center h-[36px] px-1 bg-[var(--color-surface-inset)] border-b border-[var(--color-separator)] gap-0.5 shrink-0">
        {projectSessions.map((s) => {
          const active = s.id === activeSessionId;
          const statusColor =
            s.status === "live" ? "text-[var(--color-live)]" :
            s.status === "error" ? "text-[var(--color-error)]" :
            "text-[var(--color-text-tertiary)]";

          return (
            <button
              key={s.id}
              onClick={() => setActiveSessionId(s.id)}
              className={`flex items-center gap-1.5 px-2.5 py-1 rounded-[var(--radius-sm)] text-[11px] font-medium transition-colors duration-[var(--duration-fast)] ${
                active
                  ? "bg-[var(--color-surface)] text-[var(--color-text-primary)]"
                  : "text-[var(--color-text-secondary)] hover:text-[var(--color-text-primary)] hover:bg-[var(--color-surface-hover)]"
              }`}
            >
              <Circle size={6} className={statusColor} fill="currentColor" />
              <span className="text-[var(--color-text-tertiary)]">{agentIcons[s.agentKind]}</span>
              <span className="truncate max-w-[100px]">{s.displayName}</span>
            </button>
          );
        })}
        <AgentMenu agents={availableAgents} onSelect={startSession} />
      </div>

      {/* Workspace */}
      <div className="flex-1 overflow-hidden">
        {activeSession ? (
          <TerminalView session={activeSession} />
        ) : (
          <EmptyWorkspace project={project} agents={availableAgents} onStart={startSession} />
        )}
      </div>
    </div>
  );
}

function AgentMenu({ agents, onSelect }: { agents: AgentKind[]; onSelect: (k: AgentKind) => void }) {
  const [open, setOpen] = useState(false);

  return (
    <div className="relative">
      <button
        onClick={() => agents.length > 0 && setOpen(!open)}
        className={`flex items-center p-1 rounded-[var(--radius-sm)] transition-colors duration-[var(--duration-fast)] ${agents.length > 0 ? "text-[var(--color-text-tertiary)] hover:text-[var(--color-text-secondary)] hover:bg-[var(--color-accent-dim)]" : "text-[var(--color-text-tertiary)] opacity-40 cursor-not-allowed"}`}
      >
        <Plus size={11} />
      </button>
      {open && (
        <>
          <div className="fixed inset-0 z-40" onClick={() => setOpen(false)} />
          <div
            className="absolute top-full left-0 mt-1 z-50 bg-[var(--color-surface-elevated)] border border-[var(--color-separator-strong)] rounded-[var(--radius-sm)] py-1 min-w-[160px] animate-scale-in"
            style={{ boxShadow: "0 8px 32px oklch(0 0 0 / 0.5)" }}
          >
            {agents.map((kind) => (
              <button
                key={kind}
                onClick={() => { onSelect(kind); setOpen(false); }}
                className="w-full flex items-center gap-2 px-3 py-[5px] text-[11px] text-[var(--color-text-secondary)] hover:text-[var(--color-text-primary)] hover:bg-[var(--color-accent-dim)] transition-colors duration-[var(--duration-fast)]"
              >
                {agentIcons[kind]}
                {AGENT_META[kind].label}
              </button>
            ))}
          </div>
        </>
      )}
    </div>
  );
}

function EmptyWorkspace({ project, agents, onStart }: { project: { name: string; rootPath: string }; agents: AgentKind[]; onStart: (k: AgentKind) => void }) {
  return (
    <div className="h-full flex items-center justify-center animate-slide-up">
      <div className="text-center max-w-[320px]">
        <h2 className="text-[15px] font-semibold tracking-[-0.01em] mb-0.5">{project.name}</h2>
        <p className="text-[11px] font-mono text-[var(--color-text-tertiary)] mb-6 truncate">{project.rootPath}</p>

        {agents.length > 0 ? (
          <div className="stagger-children">
            {agents.map((kind) => (
              <button
                key={kind}
                onClick={() => onStart(kind)}
                className="w-full flex items-center gap-3 px-4 py-2.5 rounded-[var(--radius-sm)] border border-[var(--color-separator)] hover:border-[var(--color-separator-strong)] hover:bg-[var(--color-accent-dim)] transition-colors duration-[var(--duration-fast)] text-left group"
              >
                <span className="text-[var(--color-text-tertiary)] group-hover:text-[var(--color-text-secondary)] transition-colors">{agentIcons[kind]}</span>
                <span className="text-[12px] font-medium flex-1">{AGENT_META[kind].label}</span>
                <Play size={10} className="text-[var(--color-text-tertiary)] opacity-0 group-hover:opacity-100 transition-opacity" />
              </button>
            ))}
          </div>
        ) : (
          <p className="text-[11px] text-[var(--color-text-tertiary)]">No agent CLIs detected</p>
        )}
      </div>
    </div>
  );
}
