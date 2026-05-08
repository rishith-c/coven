#!/bin/bash
# Quick check for claude CLI availability — mirrors ClaudeDocAgent.claudePath() logic
if command -v claude &> /dev/null; then
    echo "✓ claude found: $(which claude)"
    claude --version
else
    echo "✗ claude not found on PATH"
    echo "Install: npm install -g @anthropic-ai/claude-code"
    exit 1
fi
