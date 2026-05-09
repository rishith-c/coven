import { useState, useEffect } from "react";
import { useAppStore } from "@/stores/app-store";
import { useCliDetection } from "@/hooks/use-cli-detection";
import { TabBar } from "@/features/tabs/TabBar";
import { Sidebar } from "@/features/sidebar/Sidebar";
import { HomeView } from "@/features/home/HomeView";
import { ProjectView } from "@/features/workspace/ProjectView";
import { SettingsPanel } from "@/features/settings/SettingsPanel";
import { Onboarding } from "@/features/onboarding/Onboarding";
import { InboxDrawer } from "@/features/inbox/InboxDrawer";
import { Inbox } from "lucide-react";

export function App() {
  useCliDetection();
  const { tabs, activeTabId, sidebarOpen, toggleSidebar } = useAppStore();
  const activeTab = tabs.find((t) => t.id === activeTabId);
  const [settingsOpen, setSettingsOpen] = useState(false);
  const [inboxOpen, setInboxOpen] = useState(false);
  const [onboarded, setOnboarded] = useState(() => {
    try { return localStorage.getItem("coven:onboarded") === "1"; } catch { return false; }
  });

  useEffect(() => {
    const handler = (e: KeyboardEvent) => {
      if (e.metaKey && e.key === "\\") {
        e.preventDefault();
        toggleSidebar();
      }
      if (e.metaKey && e.shiftKey && e.key === "i") {
        e.preventDefault();
        setInboxOpen((v) => !v);
      }
      if (e.metaKey && e.key === ",") {
        e.preventDefault();
        setSettingsOpen((v) => !v);
      }
    };
    window.addEventListener("keydown", handler);
    return () => window.removeEventListener("keydown", handler);
  }, [toggleSidebar]);

  if (!onboarded) {
    return (
      <Onboarding
        onComplete={() => {
          localStorage.setItem("coven:onboarded", "1");
          setOnboarded(true);
        }}
      />
    );
  }

  return (
    <div className="h-full flex flex-col bg-[var(--color-surface)]">
      <TabBar>
        <button
          onClick={() => setInboxOpen(!inboxOpen)}
          className={`flex items-center p-1.5 mr-1 rounded-[var(--radius-sm)] transition-colors duration-[var(--duration-fast)] ${
            inboxOpen
              ? "text-[var(--color-text-primary)] bg-[var(--color-accent-dim)]"
              : "text-[var(--color-text-tertiary)] hover:text-[var(--color-text-secondary)]"
          }`}
        >
          <Inbox size={13} />
        </button>
      </TabBar>
      <div className="flex-1 flex overflow-hidden">
        {sidebarOpen && <Sidebar onOpenSettings={() => setSettingsOpen(true)} />}
        <main className="flex-1 overflow-hidden">
          {activeTab?.type === "home" && <HomeView />}
          {activeTab?.type === "project" && activeTab.projectId && (
            <ProjectView projectId={activeTab.projectId} />
          )}
        </main>
        {inboxOpen && <InboxDrawer onClose={() => setInboxOpen(false)} />}
      </div>
      {settingsOpen && <SettingsPanel onClose={() => setSettingsOpen(false)} />}
    </div>
  );
}
