import { useAppStore } from "@/stores/app-store";
import { Plus, Pin, Clock, Settings, FolderOpen, Trash2, ChevronDown } from "lucide-react";
import { useState } from "react";

export function Sidebar({ onOpenSettings }: { onOpenSettings?: () => void }) {
  const { projects, sidebarOpen, addTab, addProject, removeProject, updateProject } = useAppStore();
  const [contextMenu, setContextMenu] = useState<{ id: string; x: number; y: number } | null>(null);
  const [pinnedOpen, setPinnedOpen] = useState(true);
  const [recentsOpen, setRecentsOpen] = useState(true);

  if (!sidebarOpen) return null;

  const pinned = projects.filter((p) => p.pinned);
  const recent = projects
    .filter((p) => !p.pinned)
    .sort((a, b) => new Date(b.lastOpenedAt).getTime() - new Date(a.lastOpenedAt).getTime())
    .slice(0, 12);

  const openProject = (p: typeof projects[0]) => {
    updateProject(p.id, { lastOpenedAt: new Date().toISOString() });
    addTab({ id: `project-${p.id}`, type: "project", projectId: p.id, label: p.name });
  };

  const handleAddProject = async () => {
    const id = crypto.randomUUID();
    const name = `Project ${projects.length + 1}`;
    addProject({
      id,
      name,
      rootPath: `/tmp/coven-projects/${id}`,
      createdAt: new Date().toISOString(),
      lastOpenedAt: new Date().toISOString(),
      pinned: false,
    });
  };

  return (
    <div className="w-[240px] min-w-[240px] h-full bg-[var(--color-surface-inset)] border-r border-[var(--color-separator)] flex flex-col animate-fade-in">
      {/* Brand */}
      <div className="px-4 pt-4 pb-1">
        <div className="flex items-center gap-2">
          <div className="w-5 h-5 rounded-full border border-[var(--color-text-tertiary)] flex items-center justify-center">
            <div className="w-[6px] h-[6px] rounded-full bg-[var(--color-text-primary)]" />
          </div>
          <span className="text-[13px] font-semibold tracking-[-0.01em]">Coven</span>
        </div>
      </div>

      {/* New project */}
      <button
        onClick={handleAddProject}
        className="mx-2 mt-3 mb-1 flex items-center gap-1.5 px-2.5 py-[5px] text-[11px] font-medium text-[var(--color-text-secondary)] hover:text-[var(--color-text-primary)] hover:bg-[var(--color-accent-dim)] rounded-[var(--radius-sm)] transition-colors duration-[var(--duration-fast)]"
      >
        <Plus size={12} strokeWidth={2} />
        <span>New project</span>
      </button>

      {/* Sections */}
      <div className="flex-1 overflow-y-auto px-1 mt-1">
        {pinned.length > 0 && (
          <Section
            title="Pinned"
            icon={<Pin size={9} />}
            open={pinnedOpen}
            onToggle={() => setPinnedOpen(!pinnedOpen)}
          >
            <div className="stagger-children">
              {pinned.map((p) => (
                <ProjectRow
                  key={p.id}
                  project={p}
                  onClick={() => openProject(p)}
                  onContextMenu={(e) => { e.preventDefault(); setContextMenu({ id: p.id, x: e.clientX, y: e.clientY }); }}
                />
              ))}
            </div>
          </Section>
        )}

        <Section
          title="Recents"
          icon={<Clock size={9} />}
          open={recentsOpen}
          onToggle={() => setRecentsOpen(!recentsOpen)}
        >
          {recent.length === 0 ? (
            <p className="px-3 py-2 text-[11px] text-[var(--color-text-tertiary)]">No recent projects</p>
          ) : (
            <div className="stagger-children">
              {recent.map((p) => (
                <ProjectRow
                  key={p.id}
                  project={p}
                  onClick={() => openProject(p)}
                  onContextMenu={(e) => { e.preventDefault(); setContextMenu({ id: p.id, x: e.clientX, y: e.clientY }); }}
                />
              ))}
            </div>
          )}
        </Section>
      </div>

      {/* Footer */}
      <button
        onClick={onOpenSettings}
        className="mx-2 mb-2 flex items-center gap-1.5 px-2.5 py-[5px] text-[11px] text-[var(--color-text-tertiary)] hover:text-[var(--color-text-secondary)] rounded-[var(--radius-sm)] transition-colors duration-[var(--duration-fast)]"
      >
        <Settings size={12} />
        <span>Settings</span>
      </button>

      {/* Context menu */}
      {contextMenu && (
        <>
          <div className="fixed inset-0 z-50" onClick={() => setContextMenu(null)} />
          <div
            className="fixed z-50 bg-[var(--color-surface-elevated)] border border-[var(--color-separator-strong)] rounded-[var(--radius-sm)] py-1 min-w-[160px] animate-scale-in"
            style={{ left: contextMenu.x, top: contextMenu.y, boxShadow: "0 8px 32px oklch(0 0 0 / 0.5)" }}
          >
            <CtxItem icon={<Pin size={11} />} label={projects.find(p => p.id === contextMenu.id)?.pinned ? "Unpin" : "Pin"} onClick={() => { updateProject(contextMenu.id, { pinned: !projects.find(p => p.id === contextMenu.id)?.pinned }); setContextMenu(null); }} />
            <CtxItem icon={<FolderOpen size={11} />} label="Show in Finder" onClick={() => setContextMenu(null)} />
            <div className="h-px bg-[var(--color-separator)] my-1" />
            <CtxItem icon={<Trash2 size={11} />} label="Remove" onClick={() => { removeProject(contextMenu.id); setContextMenu(null); }} danger />
          </div>
        </>
      )}
    </div>
  );
}

function Section({ title, icon, open, onToggle, children }: { title: string; icon: React.ReactNode; open: boolean; onToggle: () => void; children: React.ReactNode }) {
  return (
    <div className="mb-1">
      <button
        onClick={onToggle}
        className="w-full flex items-center gap-1 px-2.5 py-[5px] text-[10px] font-medium uppercase tracking-[0.05em] text-[var(--color-text-tertiary)] hover:text-[var(--color-text-secondary)] transition-colors duration-[var(--duration-fast)]"
      >
        <span className="transition-transform duration-[var(--duration-fast)]" style={{ transform: open ? "rotate(0deg)" : "rotate(-90deg)" }}>
          <ChevronDown size={10} />
        </span>
        {icon}
        {title}
      </button>
      {open && children}
    </div>
  );
}

function ProjectRow({ project, onClick, onContextMenu }: { project: { id: string; name: string }; onClick: () => void; onContextMenu: (e: React.MouseEvent) => void }) {
  return (
    <button
      onClick={onClick}
      onContextMenu={onContextMenu}
      className="w-full flex items-center gap-2 px-2.5 py-[5px] mx-0.5 rounded-[var(--radius-sm)] text-[12px] text-[var(--color-text-secondary)] hover:text-[var(--color-text-primary)] hover:bg-[var(--color-accent-dim)] transition-colors duration-[var(--duration-fast)] text-left group"
    >
      <div className="w-[5px] h-[5px] rounded-full bg-[var(--color-text-tertiary)] group-hover:bg-[var(--color-text-secondary)] transition-colors duration-[var(--duration-fast)]" />
      <span className="truncate">{project.name}</span>
    </button>
  );
}

function CtxItem({ icon, label, onClick, danger }: { icon: React.ReactNode; label: string; onClick: () => void; danger?: boolean }) {
  return (
    <button
      onClick={onClick}
      className={`w-full flex items-center gap-2 px-3 py-[5px] text-[12px] transition-colors duration-[var(--duration-fast)] ${danger ? "text-[var(--color-error)] hover:bg-[var(--color-error)]/8" : "text-[var(--color-text-secondary)] hover:text-[var(--color-text-primary)] hover:bg-[var(--color-accent-dim)]"}`}
    >
      {icon}
      {label}
    </button>
  );
}
