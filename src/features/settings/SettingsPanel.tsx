import { useAppStore } from "@/stores/app-store";
import { AGENT_META } from "@/lib/types";
import type { AgentKind } from "@/lib/types";
import { X, Sparkles, Terminal, Star, MousePointer } from "lucide-react";
import { useEffect, useRef } from "react";

const agentIcons: Record<AgentKind, React.ReactNode> = {
  claude: <Sparkles size={14} />,
  codex: <Terminal size={14} />,
  gemini: <Star size={14} />,
  cursor: <MousePointer size={14} />,
};

export function SettingsPanel({ onClose }: { onClose: () => void }) {
  const { detectedCLIs } = useAppStore();
  const panelRef = useRef<HTMLDivElement>(null);

  useEffect(() => {
    const handler = (e: KeyboardEvent) => {
      if (e.key === "Escape") onClose();
    };
    window.addEventListener("keydown", handler);
    return () => window.removeEventListener("keydown", handler);
  }, [onClose]);

  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center">
      <div className="absolute inset-0 bg-[oklch(0.06 0.005 70/0.8)]" onClick={onClose} />
      <div
        ref={panelRef}
        className="relative z-10 w-[460px] max-h-[70vh] bg-[var(--color-surface-elevated)] border border-[var(--color-separator-strong)] rounded-[var(--radius-lg)] overflow-hidden flex flex-col animate-scale-in"
        style={{ boxShadow: "0 8px 32px oklch(0 0 0 / 0.5)" }}
      >
        {/* Header */}
        <div className="flex items-center justify-between px-5 py-3 border-b border-[var(--color-separator)]">
          <h2 className="text-[15px] font-semibold tracking-[-0.01em]">Settings</h2>
          <button
            onClick={onClose}
            className="p-1 hover:bg-[var(--color-accent-dim)] rounded-[var(--radius-sm)] transition-colors duration-[var(--duration-fast)]"
          >
            <X size={14} className="text-[var(--color-text-tertiary)]" />
          </button>
        </div>

        {/* Content */}
        <div className="flex-1 overflow-y-auto p-5">
          {/* Agents */}
          <section>
            <div className="flex items-center gap-3 mb-3">
              <h3 className="text-[10px] font-medium uppercase tracking-[0.05em] text-[var(--color-text-tertiary)]">
                Agent CLIs
              </h3>
              <div className="flex-1 h-px bg-[var(--color-separator)]" />
            </div>
            <div className="stagger-children">
              {(Object.keys(AGENT_META) as AgentKind[]).map((kind) => {
                const meta = AGENT_META[kind];
                const cli = detectedCLIs[kind];
                const detected = cli !== undefined && cli !== null;

                return (
                  <div
                    key={kind}
                    className="flex items-center gap-3 px-3 py-2.5 rounded-[var(--radius-sm)] border border-[var(--color-separator)] mb-1.5"
                  >
                    <span className={detected ? "text-[var(--color-text-secondary)]" : "text-[var(--color-text-tertiary)]"}>
                      {agentIcons[kind]}
                    </span>
                    <div className="flex-1 min-w-0">
                      <div className="text-[12px] font-medium">{meta.label}</div>
                      <div className="text-[10px] font-mono text-[var(--color-text-tertiary)] truncate">
                        {detected ? (cli.path + (cli.version ? ` ${cli.version}` : "")) : meta.installHint}
                      </div>
                    </div>
                    {detected ? (
                      <span className="w-[6px] h-[6px] rounded-full bg-[var(--color-live)]" />
                    ) : (
                      <span className="text-[10px] font-mono text-[var(--color-text-tertiary)]">missing</span>
                    )}
                  </div>
                );
              })}
            </div>
          </section>

          {/* About */}
          <section className="mt-6">
            <div className="flex items-center gap-3 mb-3">
              <h3 className="text-[10px] font-medium uppercase tracking-[0.05em] text-[var(--color-text-tertiary)]">
                About
              </h3>
              <div className="flex-1 h-px bg-[var(--color-separator)]" />
            </div>
            <div className="flex items-center gap-2 px-3 py-2.5">
              <div className="w-[16px] h-[16px] rounded-full border border-[var(--color-separator-strong)] flex items-center justify-center">
                <div className="w-[4px] h-[4px] rounded-full bg-[var(--color-text-primary)]" />
              </div>
              <span className="text-[12px] font-semibold">Coven</span>
              <span className="text-[10px] font-mono text-[var(--color-text-tertiary)]">v1.0.0</span>
            </div>
          </section>
        </div>
      </div>
    </div>
  );
}
