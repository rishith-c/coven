import { useState, useEffect } from "react";
import { useAppStore } from "@/stores/app-store";
import { AGENT_META } from "@/lib/types";
import type { AgentKind, DetectedCLI } from "@/lib/types";
import { Sparkles, Terminal, Star, MousePointer, ArrowRight, Loader2 } from "lucide-react";

const agentIcons: Record<AgentKind, React.ReactNode> = {
  claude: <Sparkles size={18} />,
  codex: <Terminal size={18} />,
  gemini: <Star size={18} />,
  cursor: <MousePointer size={18} />,
};

type Step = "welcome" | "detecting" | "ready";

export function Onboarding({ onComplete }: { onComplete: () => void }) {
  const { detectedCLIs } = useAppStore();
  const [step, setStep] = useState<Step>("welcome");

  const detectedCount = Object.values(detectedCLIs).filter(Boolean).length;

  useEffect(() => {
    if (step === "detecting") {
      const timer = setTimeout(() => setStep("ready"), 1800);
      return () => clearTimeout(timer);
    }
  }, [step]);

  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center bg-[var(--color-surface)]">
      {step === "welcome" && (
        <div className="text-center max-w-[440px]">
          {/* Circumpunct: brand entrance */}
          <div
            className="w-14 h-14 rounded-full border border-[var(--color-separator-strong)] flex items-center justify-center mx-auto mb-8 animate-onboard-circle"
          >
            <div className="w-[14px] h-[14px] rounded-full bg-[var(--color-text-primary)]" />
          </div>

          <h1
            className="text-[22px] font-semibold tracking-[-0.03em] mb-2 animate-onboard-text"
            style={{ animationDelay: "200ms" }}
          >
            Coven
          </h1>
          <p
            className="text-[13px] text-[var(--color-text-secondary)] mb-10 leading-relaxed max-w-[300px] mx-auto animate-onboard-text"
            style={{ animationDelay: "350ms" }}
          >
            Orchestrate AI coding agents from a single workspace.
          </p>

          <div className="animate-onboard-text" style={{ animationDelay: "500ms" }}>
            <button
              onClick={() => setStep("detecting")}
              className="inline-flex items-center gap-2 px-5 py-2 bg-[var(--color-text-primary)] text-[var(--color-surface)] rounded-[var(--radius-sm)] text-[13px] font-medium hover:opacity-90 transition-opacity"
            >
              Get started
              <ArrowRight size={14} />
            </button>
          </div>
        </div>
      )}

      {step === "detecting" && (
        <div className="text-center animate-fade-in">
          <Loader2
            size={24}
            className="mx-auto mb-6 text-[var(--color-text-tertiary)] animate-spin-slow"
          />
          <h2 className="text-[15px] font-semibold tracking-[-0.01em] mb-1">Scanning</h2>
          <p className="text-[11px] font-mono text-[var(--color-text-tertiary)]">
            detecting installed agent CLIs
          </p>
        </div>
      )}

      {step === "ready" && (
        <div className="text-center max-w-[440px] animate-fade-in">
          <div className="mb-6">
            <h2 className="text-[15px] font-semibold tracking-[-0.01em] mb-1">
              {detectedCount > 0
                ? `${detectedCount} agent${detectedCount > 1 ? "s" : ""} found`
                : "No agents detected"}
            </h2>
            <p className="text-[11px] text-[var(--color-text-tertiary)]">
              {detectedCount > 0
                ? "Ready to start."
                : "Install an agent CLI to begin."}
            </p>
          </div>

          <div className="text-left mb-8 stagger-children">
            {(Object.keys(AGENT_META) as AgentKind[]).map((kind) => {
              const meta = AGENT_META[kind];
              const cli = detectedCLIs[kind] as DetectedCLI | null | undefined;
              const detected = cli !== undefined && cli !== null;

              return (
                <div
                  key={kind}
                  className="flex items-center gap-3 px-4 py-2.5 rounded-[var(--radius-sm)] border border-[var(--color-separator)] mb-1.5"
                >
                  <span className={detected ? "text-[var(--color-text-secondary)]" : "text-[var(--color-text-tertiary)]"}>
                    {agentIcons[kind]}
                  </span>
                  <div className="flex-1 min-w-0">
                    <div className="text-[12px] font-medium">{meta.label}</div>
                    <div className="text-[10px] font-mono text-[var(--color-text-tertiary)] truncate">
                      {detected ? cli.path : meta.installHint}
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

          <button
            onClick={onComplete}
            className="inline-flex items-center gap-2 px-5 py-2 bg-[var(--color-text-primary)] text-[var(--color-surface)] rounded-[var(--radius-sm)] text-[13px] font-medium hover:opacity-90 transition-opacity"
          >
            {detectedCount > 0 ? "Start" : "Continue"}
            <ArrowRight size={14} />
          </button>
        </div>
      )}
    </div>
  );
}
