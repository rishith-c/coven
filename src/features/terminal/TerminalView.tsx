import { useEffect, useRef } from "react";
import { Terminal } from "@xterm/xterm";
import { FitAddon } from "@xterm/addon-fit";
import type { AgentSession } from "@/lib/types";

const termTheme = {
  background: "oklch(0.14 0.005 70)",
  foreground: "oklch(0.93 0.005 70)",
  cursor: "oklch(0.93 0.005 70)",
  selectionBackground: "oklch(0.93 0 0 / 0.12)",
  black: "oklch(0.14 0.005 70)",
  red: "oklch(0.63 0.22 25)",
  green: "oklch(0.72 0.19 145)",
  yellow: "oklch(0.78 0.16 85)",
  blue: "oklch(0.60 0.16 260)",
  magenta: "oklch(0.60 0.18 310)",
  cyan: "oklch(0.72 0.12 200)",
  white: "oklch(0.64 0.006 70)",
  brightBlack: "oklch(0.42 0.005 70)",
  brightRed: "oklch(0.70 0.20 25)",
  brightGreen: "oklch(0.78 0.18 145)",
  brightYellow: "oklch(0.84 0.14 85)",
  brightBlue: "oklch(0.68 0.14 260)",
  brightMagenta: "oklch(0.68 0.16 310)",
  brightCyan: "oklch(0.78 0.10 200)",
  brightWhite: "oklch(0.93 0.005 70)",
};

export function TerminalView({ session }: { session: AgentSession }) {
  const containerRef = useRef<HTMLDivElement>(null);
  const termRef = useRef<Terminal | null>(null);

  useEffect(() => {
    if (!containerRef.current) return;

    const term = new Terminal({
      fontFamily: "var(--font-mono), 'Geist Mono', monospace",
      fontSize: 13,
      lineHeight: 1.5,
      theme: termTheme,
      cursorBlink: true,
      cursorStyle: "bar",
      scrollback: 10000,
      allowProposedApi: true,
    });

    const fit = new FitAddon();
    term.loadAddon(fit);
    term.open(containerRef.current);
    fit.fit();
    termRef.current = term;

    term.writeln(`\x1b[90m${session.agentKind} \x1b[0m\x1b[90m·\x1b[0m \x1b[90m${session.branchName}\x1b[0m \x1b[90m·\x1b[0m \x1b[90m${session.worktreePath}\x1b[0m`);
    term.writeln("");
    term.write("$ ");

    const resizeObserver = new ResizeObserver(() => {
      requestAnimationFrame(() => fit.fit());
    });
    resizeObserver.observe(containerRef.current);

    return () => {
      resizeObserver.disconnect();
      term.dispose();
      termRef.current = null;
    };
  }, [session.id]);

  return (
    <div
      ref={containerRef}
      className="h-full w-full bg-[var(--color-surface)] animate-fade-in"
    />
  );
}
