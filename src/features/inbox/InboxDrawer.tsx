import { useState, useEffect } from "react";
import { X, Inbox, Send } from "lucide-react";
import type { InboxMessage } from "@/lib/types";

export function InboxDrawer({ onClose }: { onClose: () => void }) {
  const [messages] = useState<InboxMessage[]>([]);
  const [composing, setComposing] = useState(false);
  const [draft, setDraft] = useState({ to: "", subject: "", body: "" });

  useEffect(() => {
    const handler = (e: KeyboardEvent) => {
      if (e.key === "Escape") onClose();
    };
    window.addEventListener("keydown", handler);
    return () => window.removeEventListener("keydown", handler);
  }, [onClose]);

  return (
    <div
      className="w-[340px] min-w-[340px] h-full flex flex-col bg-[var(--color-surface-elevated)] border-l border-[var(--color-separator)] animate-slide-right"
    >
      {/* Header */}
      <div className="flex items-center justify-between px-4 py-2.5 border-b border-[var(--color-separator)] shrink-0">
        <div className="flex items-center gap-2">
          <Inbox size={13} className="text-[var(--color-text-tertiary)]" />
          <h2 className="text-[15px] font-semibold tracking-[-0.01em]">Inbox</h2>
          {messages.length > 0 && (
            <span className="text-[10px] font-mono bg-[var(--color-accent-dim)] px-1.5 py-0.5 rounded-full text-[var(--color-text-secondary)]">
              {messages.length}
            </span>
          )}
        </div>
        <div className="flex items-center gap-0.5">
          <button
            onClick={() => setComposing(!composing)}
            className="p-1.5 hover:bg-[var(--color-accent-dim)] rounded-[var(--radius-sm)] transition-colors duration-[var(--duration-fast)]"
          >
            <Send size={12} className="text-[var(--color-text-tertiary)]" />
          </button>
          <button
            onClick={onClose}
            className="p-1.5 hover:bg-[var(--color-accent-dim)] rounded-[var(--radius-sm)] transition-colors duration-[var(--duration-fast)]"
          >
            <X size={12} className="text-[var(--color-text-tertiary)]" />
          </button>
        </div>
      </div>

      {/* Compose */}
      {composing && (
        <div className="p-3 border-b border-[var(--color-separator)] space-y-1.5 animate-slide-down">
          <input
            value={draft.to}
            onChange={(e) => setDraft({ ...draft, to: e.target.value })}
            placeholder="To (agent session)"
            className="w-full bg-[var(--color-surface)] border border-[var(--color-separator)] rounded-[var(--radius-sm)] px-2.5 py-1.5 text-[11px] font-mono outline-none focus:border-[var(--color-separator-strong)] transition-colors"
          />
          <input
            value={draft.subject}
            onChange={(e) => setDraft({ ...draft, subject: e.target.value })}
            placeholder="Subject"
            className="w-full bg-[var(--color-surface)] border border-[var(--color-separator)] rounded-[var(--radius-sm)] px-2.5 py-1.5 text-[11px] outline-none focus:border-[var(--color-separator-strong)] transition-colors"
          />
          <textarea
            value={draft.body}
            onChange={(e) => setDraft({ ...draft, body: e.target.value })}
            placeholder="Message"
            rows={3}
            className="w-full bg-[var(--color-surface)] border border-[var(--color-separator)] rounded-[var(--radius-sm)] px-2.5 py-1.5 text-[11px] outline-none focus:border-[var(--color-separator-strong)] transition-colors resize-none"
          />
          <button className="w-full py-1.5 bg-[var(--color-text-primary)] text-[var(--color-surface)] text-[11px] font-medium rounded-[var(--radius-sm)] hover:opacity-90 transition-opacity">
            Send
          </button>
        </div>
      )}

      {/* Messages */}
      <div className="flex-1 overflow-y-auto">
        {messages.length === 0 ? (
          <div className="flex flex-col items-center justify-center h-full text-center px-6">
            <Inbox size={24} className="text-[var(--color-text-tertiary)] mb-3" />
            <p className="text-[12px] text-[var(--color-text-tertiary)]">No messages</p>
            <p className="text-[10px] text-[var(--color-text-tertiary)] mt-1">
              Cross-agent messages appear here
            </p>
          </div>
        ) : (
          <div className="divide-y divide-[var(--color-separator)]">
            {messages.map((msg) => (
              <div key={msg.id} className="px-4 py-2.5 hover:bg-[var(--color-accent-subtle)] transition-colors duration-[var(--duration-fast)]">
                <div className="flex items-center justify-between mb-0.5">
                  <span className="text-[11px] font-medium">{msg.from}</span>
                  <span className="text-[10px] font-mono text-[var(--color-text-tertiary)]">
                    {new Date(msg.ts).toLocaleTimeString([], { hour: "2-digit", minute: "2-digit" })}
                  </span>
                </div>
                <div className="text-[11px] font-medium text-[var(--color-text-secondary)] mb-0.5">
                  {msg.subject}
                </div>
                <div className="text-[10px] text-[var(--color-text-tertiary)] line-clamp-2">
                  {msg.body}
                </div>
              </div>
            ))}
          </div>
        )}
      </div>
    </div>
  );
}
