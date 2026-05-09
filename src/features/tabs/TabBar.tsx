import { useAppStore } from "@/stores/app-store";
import { X, Home, Sparkles, Terminal, Star, MousePointer } from "lucide-react";
import type { AgentKind } from "@/lib/types";

const agentIcons: Record<AgentKind, React.ReactNode> = {
  claude: <Sparkles size={11} />,
  codex: <Terminal size={11} />,
  gemini: <Star size={11} />,
  cursor: <MousePointer size={11} />,
};

export function TabBar({ children }: { children?: React.ReactNode }) {
  const { tabs, activeTabId, setActiveTab, closeTab, sessions } = useAppStore();

  return (
    <div
      data-tauri-drag-region
      className="flex items-end h-[36px] bg-[var(--color-surface-inset)] select-none pl-[78px] shrink-0"
    >
      {tabs.map((tab) => {
        const active = tab.id === activeTabId;
        const session = sessions.find((s) => s.projectId === tab.projectId);
        const hasUnread = session?.hasUnread;
        const icon =
          tab.type === "home" ? (
            <Home size={11} />
          ) : session ? (
            agentIcons[session.agentKind]
          ) : (
            <div className="w-[11px] h-[11px] rounded-sm bg-[var(--color-text-tertiary)]" />
          );

        return (
          <button
            key={tab.id}
            onClick={() => setActiveTab(tab.id)}
            className={`group relative flex items-center gap-1.5 h-[32px] px-3 text-[12px] font-medium rounded-t-[var(--radius-sm)] min-w-[110px] max-w-[180px] transition-colors duration-[var(--duration-fast)] ${
              active
                ? "bg-[var(--color-surface)] text-[var(--color-text-primary)] border-x border-t border-[var(--color-separator-strong)]"
                : "text-[var(--color-text-secondary)] hover:text-[var(--color-text-primary)] hover:bg-[var(--color-surface-hover)]"
            }`}
          >
            <span className={`transition-colors duration-[var(--duration-fast)] ${active ? "text-[var(--color-text-primary)]" : "text-[var(--color-text-tertiary)]"}`}>
              {icon}
            </span>
            <span className="truncate flex-1 text-left">{tab.label}</span>
            {hasUnread && !active && (
              <span className="w-1.5 h-1.5 rounded-full bg-[var(--color-live)] animate-pulse-live" />
            )}
            {tab.type !== "home" && (
              <span
                onClick={(e) => { e.stopPropagation(); closeTab(tab.id); }}
                className="opacity-0 group-hover:opacity-100 hover:bg-[var(--color-accent-dim)] rounded p-0.5 transition-opacity duration-[var(--duration-fast)]"
              >
                <X size={10} />
              </span>
            )}
            {active && (
              <div className="absolute bottom-0 left-0 right-0 h-px bg-[var(--color-surface)]" />
            )}
          </button>
        );
      })}

      <div className="flex-1" data-tauri-drag-region />
      {children}
    </div>
  );
}
