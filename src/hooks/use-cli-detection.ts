import { useEffect } from "react";
import { useAppStore } from "@/stores/app-store";
import type { DetectedCLI, AgentKind } from "@/lib/types";

interface TauriDetectedCLI {
  kind: string;
  path: string;
  version: string | null;
}

export function useCliDetection() {
  const setDetectedCLIs = useAppStore((s) => s.setDetectedCLIs);

  useEffect(() => {
    async function detect() {
      try {
        const { invoke } = await import("@tauri-apps/api/core");
        const results: TauriDetectedCLI[] = await invoke("detect_clis");
        const map: Record<string, DetectedCLI | null> = {};
        for (const r of results) {
          map[r.kind as AgentKind] = {
            kind: r.kind as AgentKind,
            path: r.path,
            version: r.version,
          };
        }
        setDetectedCLIs(map);
      } catch {
        // Running in browser (not Tauri) — skip detection
      }
    }
    detect();
  }, [setDetectedCLIs]);
}
