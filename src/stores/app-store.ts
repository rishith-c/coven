import { create } from "zustand";
import type { Tab, Project, AgentSession, DetectedCLI } from "@/lib/types";

interface AppState {
  tabs: Tab[];
  activeTabId: string;
  projects: Project[];
  sessions: AgentSession[];
  detectedCLIs: Record<string, DetectedCLI | null>;
  sidebarOpen: boolean;

  addTab: (tab: Tab) => void;
  closeTab: (id: string) => void;
  setActiveTab: (id: string) => void;
  reorderTabs: (from: number, to: number) => void;

  addProject: (project: Project) => void;
  removeProject: (id: string) => void;
  updateProject: (id: string, patch: Partial<Project>) => void;

  addSession: (session: AgentSession) => void;
  removeSession: (id: string) => void;
  updateSession: (id: string, patch: Partial<AgentSession>) => void;

  setDetectedCLIs: (clis: Record<string, DetectedCLI | null>) => void;
  toggleSidebar: () => void;
}

export const useAppStore = create<AppState>((set) => ({
  tabs: [{ id: "home", type: "home", label: "Home" }],
  activeTabId: "home",
  projects: [],
  sessions: [],
  detectedCLIs: {},
  sidebarOpen: true,

  addTab: (tab) =>
    set((s) => ({
      tabs: [...s.tabs, tab],
      activeTabId: tab.id,
    })),

  closeTab: (id) =>
    set((s) => {
      if (id === "home") return s;
      const idx = s.tabs.findIndex((t) => t.id === id);
      const next = s.tabs.filter((t) => t.id !== id);
      const newActive =
        s.activeTabId === id
          ? next[Math.min(idx, next.length - 1)]?.id ?? "home"
          : s.activeTabId;
      return { tabs: next, activeTabId: newActive };
    }),

  setActiveTab: (id) => set({ activeTabId: id }),

  reorderTabs: (from, to) =>
    set((s) => {
      const tabs = [...s.tabs];
      const [moved] = tabs.splice(from, 1);
      tabs.splice(to, 0, moved);
      return { tabs };
    }),

  addProject: (project) =>
    set((s) => ({ projects: [...s.projects, project] })),

  removeProject: (id) =>
    set((s) => ({ projects: s.projects.filter((p) => p.id !== id) })),

  updateProject: (id, patch) =>
    set((s) => ({
      projects: s.projects.map((p) => (p.id === id ? { ...p, ...patch } : p)),
    })),

  addSession: (session) =>
    set((s) => ({ sessions: [...s.sessions, session] })),

  removeSession: (id) =>
    set((s) => ({ sessions: s.sessions.filter((ses) => ses.id !== id) })),

  updateSession: (id, patch) =>
    set((s) => ({
      sessions: s.sessions.map((ses) =>
        ses.id === id ? { ...ses, ...patch } : ses
      ),
    })),

  setDetectedCLIs: (clis) => set({ detectedCLIs: clis }),
  toggleSidebar: () => set((s) => ({ sidebarOpen: !s.sidebarOpen })),
}));
