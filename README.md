# AgenteCLI (
Gemini CLI Agent)

**AgenteCLI** is a powerful, lightweight, local-first web and bridge assistant designed for Windows 11. It interfaces directly with the Google Gemini REST API while offering seamless integration with your local machine's file system and PowerShell environment via a lightweight HTTP bridge.

---

## Features

- **Dual Mode Operation:** Runs standalone in the browser (pure chat/online mode) or fully integrated with a local Windows PowerShell bridge (`local-Cli` mode).
- **Interactive Chat Interface:** Fully localized (Italian and English auto-detection), clean typography, support for code block syntax highlighting, quick previewing of HTML code in new tabs, and fast scrolling/navigation.
- **Model Discovery & Compatibility Probing:** Automatically queries and tests available Gemini models against your API key with timeout handling and compatibility badges.
- **Local CLI Bridge (`bridge.ps1` & `.bat`):** Securely executes authorized PowerShell commands and file operations within your active working directory.
- **Session Weight & Token Meter:** Visualizes estimated token usage relative to a threshold, with quick actions to reset or summarize sessions.
- **Session Reset & Context Continuation:** Compresses chat history (omitting raw source code to save tokens) and injects a compact technical summary into a fresh session.
- **Automatic README Generation:** Summarizes your session and writes a comprehensive `README.md` file directly to your active working directory.
- **Visual Theme Editor (`Customize Tool`):** Live macro-card preview for customizing light and dark color palettes, exporting/importing `theme.json`, and updating DOM styles on the fly.
- **Robust Attachment Handling:** Drag-and-drop or paste screenshots/files (`Ctrl+V`) with automatic MIME type resolution for text, code, images, and documents.

---

## Project Structure

```text
AgenteCLI/
├── avvia_bridge.bat      # Batch script to check port 8765 and start bridge.ps1
├── bridge.ps1            # PowerShell HTTP listener & command execution bridge
├── index.html            # Main web interface (Gemini CLI Agent)
├── customize_tool.html   # Visual theme editor (Customize Tool)
├── standard.txt          # Default configuration (working directory, API key, model)
├── system_prompt.txt     # System prompt template with {cwd} interpolation
├── theme.json            # External theme configuration for light/dark palettes
└── icon.ico              # Application favicon
```

---

## Installation & Setup

1. **Clone or Download** this repository into your target folder (e.g., `D:\lab_codes\AgenteCLI`).
2. **Configure `standard.txt`:**
   Set your working directory and default model. Leave `API_KEY=` blank for safety before sharing or committing to version control:
   ```env
   DEFAULT_CWD=D:\lab_codes\AgenteCLI
   API_KEY=
   MODEL=gemini-2.5-pro
   SESSION_ALLOW=true
   ```
3. **Start the Local Bridge:**
   Double-click `avvia_bridge.bat` (or run it from a terminal). It verifies if port `8765` is active and launches `bridge.ps1` in a background PowerShell window with execution policy bypass.
4. **Launch the UI:**
   Open `index.html` in your web browser. The bridge status indicator in the sidebar will turn green (`Bridge online · :8765`), enabling full local CLI integration.

---

## Usage

- **API Key & Models:** Enter your Gemini API key in the sidebar and click **Check** to probe and discover usable models for your account.
- **Chatting & Commands:** Type your prompt or paste screenshots with `Ctrl+V`. When operating in local CLI mode, asking the agent to create, modify, or execute files will trigger safe PowerShell execution within your working directory.
- **Theme Customization:** Open `customize_tool.html` to modify color variables in real time using the macro-card preview, save presets, or sync themes back to `theme.json` and `index.html`.
- **Session Management:** Use **Reset prompt** to clean up the conversation context or **README.md** to auto-generate project documentation based on your chat history.