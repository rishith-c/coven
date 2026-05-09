import { useAppStore } from "@/stores/app-store";
import { AGENT_META } from "@/lib/types";
import type { AgentKind } from "@/lib/types";
import { Plus, Sparkles, Terminal, Star, MousePointer, ArrowRight } from "lucide-react";

const agentIcons: Record<AgentKind, React.ReactNode> = {
  claude: <Sparkles size={14} />,
  codex: <Terminal size={14} />,
  gemini: <Star size={14} />,
  cursor: <MousePointer size={14} />,
};

export function HomeView() {
  const { projects, sessions, detectedCLIs, addTab, addProject, updateProject } = useAppStore();

  const recentProjects = [...projects]
    .sort((a, b) => new Date(b.lastOpenedAt).getTime() - new Date(a.lastOpenedAt).getTime())
    .slice(0, 8);

  const activeSessions = sessions.filter((s) => s.status === "live");
  const detectedCount = Object.values(detectedCLIs).filter(Boolean).length;

  const openProject = (p: typeof projects[0]) => {
    updateProject(p.id, { lastOpenedAt: new Date().toISOString() });
    addTab({ id: `project-${p.id}`, type: "project", projectId: p.id, label: p.name });
  };

  const handleNewProject = () => {
    const id = crypto.randomUUID();
    addProject({
      id,
      name: `Project ${projects.length + 1}`,
      rootPath: `/tmp/coven-projects/${id}`,
      createdAt: new Date().toISOString(),
      lastOpenedAt: new Date().toISOString(),
      pinned: false,
    });
  };

  return (
    <div className="h-full overflow-y-auto">
      <div className="max-w-[640px] mx-auto px-8 py-12">
        {/* Header: brand mark + status line */}
        <div className="mb-10 animate-slide-up">
          <div className="flex items-center gap-3 mb-3">
            <div className="w-7 h-7 rounded-full border border-[var(--color-separator-strong)] flex items-center justify-center">
              <div className="w-2 h-2 rounded-full bg-[var(--color-text-primary)]" />
            </div>
            <h1 className="text-[22px] font-semibold tracking-[-0.02em]">Coven</h1>
          </div>
          <div className="flex items-center gap-4 text-[11px] font-mono text-[var(--color-text-tertiary)]">
            <span>{detectedCount} agent{detectedCount !== 1 ? "s" : ""} detected</span>
            <span className="w-px h-3 bg-[var(--color-separator-strong)]" />
            <span>{activeSessions.length} active session{activeSessions.length !== 1 ? "s" : ""}</span>
            <span className="w-px h-3 bg-[var(--color-separator-strong)]" />
            <span>{projects.length} project{projects.length !== 1 ? "s" : ""}</span>
          </div>
        </div>

        {/* Agents: compact inline row, not cards */}
        <section className="mb-8 animate-slide-up" style={{ animationDelay: "40ms" }}>
          <div className="flex items-center gap-3 mb-3">
            <h2 className="text-[10px] font-medium uppercase tracking-[0.05em] text-[var(--color-text-tertiary)]">
              Agents
            </h2>
            <div className="flex-1 h-px bg-[var(--color-separator)]" />
          </div>
          <div className="flex flex-wrap gap-x-5 gap-y-1">
            {(Object.keys(AGENT_META) as AgentKind[]).map((kind) => {
              const meta = AGENT_META[kind];
              const cli = detectedCLIs[kind];
              const detected = cli !== undefined && cli !== null;

              return (
                <div key={kind} className="flex items-center gap-2 py-1">
                  <span className={`transition-colors ${detected ? "text-[var(--color-text-secondary)]" : "text-[var(--color-text-tertiary)]"}`}>
                    {agentIcons[kind]}
                  </span>
                  <span className={`text-[12px] ${detected ? "text-[var(--color-text-secondary)]" : "text-[var(--color-text-tertiary)]"}`}>
                    {meta.label}
                  </span>
                  {detected ? (
                    <span className="w-1.5 h-1.5 rounded-full bg-[var(--color-live)]" />
                  ) : (
                    <span className="text-[10px] font-mono text-[var(--color-text-tertiary)]">
                      missing
                    </span>
                  )}
                </div>
              );
            })}
          </div>
        </section>

        {/* Active sessions */}
        {activeSessions.length > 0 && (
          <section className="mb-8 animate-slide-up" style={{ animationDelay: "80ms" }}>
            <div className="flex items-center gap-3 mb-3">
              <h2 className="text-[10px] font-medium uppercase tracking-[0.05em] text-[var(--color-text-tertiary)]">
                Live
              </h2>
              <div className="flex-1 h-px bg-[var(--color-separator)]" />
            </div>
            <div className="stagger-children">
              {activeSessions.map((s) => {
                const project = projects.find((p) => p.id === s.projectId);
                return (
                  <button
                    key={s.id}
                    onClick={() => project && openProject(project)}
                    className="w-full flex items-center gap-3 px-3 py-2 rounded-[var(--radius-sm)] hover:bg-[var(--color-accent-dim)] transition-colors duration-[var(--duration-fast)] text-left group"
                  >
                    <span className="w-[6px] h-[6px] rounded-full bg-[var(--color-live)] animate-pulse-live" />
                    <span className="text-[12px] text-[var(--color-text-secondary)] group-hover:text-[var(--color-text-primary)] transition-colors">{s.displayName}</span>
                    <span className="text-[11px] font-mono text-[var(--color-text-tertiary)] ml-auto">{project?.name}</span>
                    <ArrowRight size={10} className="text-[var(--color-text-tertiary)] opacity-0 group-hover:opacity-100 transition-opacity" />
                  </button>
                );
              })}
            </div>
          </section>
        )}

        {/* Projects */}
        <section className="animate-slide-up" style={{ animationDelay: "120ms" }}>
          <div className="flex items-center gap-3 mb-3">
            <h2 className="text-[10px] font-medium uppercase tracking-[0.05em] text-[var(--color-text-tertiary)]">
              Projects
            </h2>
            <div className="flex-1 h-px bg-[var(--color-separator)]" />
            <button
              onClick={handleNewProject}
              className="flex items-center gap-1 text-[11px] text-[var(--color-text-tertiary)] hover:text-[var(--color-text-secondary)] transition-colors"
            >
              <Plus size={11} />
              New
            </button>
          </div>

          {recentProjects.length === 0 ? (
            <div className="py-12 text-center">
              <p className="text-[12px] text-[var(--color-text-tertiary)] mb-4">No projects yet</p>
              <button
                onClick={handleNewProject}
                className="inline-flex items-center gap-2 px-4 py-2 text-[12px] font-medium bg-[var(--color-text-primary)] text-[var(--color-surface)] rounded-[var(--radius-sm)] hover:opacity-90 transition-opacity"
              >
                <Plus size={12} />
                Create project
              </button>
            </div>
          ) : (
            <div className="stagger-children">
              {recentProjects.map((p) => (
                <button
                  key={p.id}
                  onClick={() => openProject(p)}
                  className="w-full flex items-center gap-3 px-3 py-2 rounded-[var(--radius-sm)] hover:bg-[var(--color-accent-dim)] transition-colors duration-[var(--duration-fast)] text-left group"
                >
                  <div className="w-[6px] h-[6px] rounded-full bg-[var(--color-text-tertiary)] group-hover:bg-[var(--color-text-secondary)] transition-colors" />
                  <span className="text-[12px] text-[var(--color-text-secondary)] group-hover:text-[var(--color-text-primary)] transition-colors flex-1 truncate">{p.name}</span>
                  <span className="text-[10px] font-mono text-[var(--color-text-tertiary)] truncate max-w-[180px]">{p.rootPath}</span>
                  <ArrowRight size={10} className="text-[var(--color-text-tertiary)] opacity-0 group-hover:opacity-100 transition-opacity shrink-0" />
                </button>
              ))}
            </div>
          )}
        </section>
      </div>
    </div>
  );
}
