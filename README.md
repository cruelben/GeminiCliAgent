# Gemini CLI Agent

A lightweight, local web interface and PowerShell HTTP bridge for interacting with Google Gemini models (`generateContent`) while executing local Windows 11 / PowerShell actions inside a configurable working directory.

## Overview

The project consists of:

* **`index.html`**: A standalone single-file web application (HTML, CSS, vanilla JavaScript) with light/dark themes, Italian/English auto-detection, model discovery and live usability probing, attachment/screenshot paste (`Ctrl+V`), session token estimation, session context summarization (`Reset prompt`), `README.md` generation, and `standard.txt` configuration updates[cite: 9]
* **Bridge launcher & PowerShell server**: A local HTTP server listening on `127.0.0.1:8765` that reads `standard.txt`, exposes `/health` and `/pick-folder`, and executes PowerShell commands sent via `POST` requests[cite: 7, 8]
* **Workspace files**: Such as `prova.html` located in the working directory (`D:\lab_codes\AgenteCLI`)[cite: 10]

## Key Features

* **Gemini Model Discovery & Probing**: Queries `[https://generativelanguage.googleapis.com/v1beta/models](https://generativelanguage.googleapis.com/v1beta/models)` for models supporting `generateContent` (filtering out specialized non-chat model IDs such as `tts`, `transcribe`, `robotics`, `computer-use`, `live`, `image`, `audio`, and `embedding`), then probes candidate models with a lightweight request (10s timeout) to mark usable models[cite: 9]
* **Local CLI Execution via Bridge**: Parses structured JSON command blocks (`{"command":"...","reason":"..."}`) from model responses and sends commands to `[http://127.0.0.1:8765](http://127.0.0.1:8765)`. Supports both session-wide automatic command execution and per-command approval (`Allow once`, `Allow for session`, `Deny`)[cite: 8, 9]
* **Configuration Persistence (`standard.txt`)**: Stores `DEFAULT_CWD`, `API_KEY`, `MODEL`, and `SESSION_ALLOW` in `standard.txt` alongside `localStorage` preferences[cite: 8, 9]
* **Rich Chat & Code Utilities**: Supports file uploads and clipboard image/screenshot paste (`Ctrl+V`), sticky code block headers with `Copy` and `Download`, one-click new-tab `Preview` for `html`/`htm` blocks, session token usage meter, `Reset prompt` context handoff into a fresh chat, and automated `README.md` generation[cite: 9]

## Project Structure

```text
D:\lab_codes\AgenteCLI\
├── index.html      # Single-file web UI and Gemini API client
├── bridge.ps1      # Local PowerShell HTTP listener on port 8765
├── standard.txt    # Key-value configuration (DEFAULT_CWD, API_KEY, MODEL, SESSION_ALLOW)
└── prova.html      # Sample HTML page in the working directory
```

## Configuration (`standard.txt`)

`bridge.ps1` reads `standard.txt` from `$PSScriptRoot` (ignoring blank lines and `#` / `;` comments) using `KEY=VALUE` pairs[cite: 8]:

```ini
DEFAULT_CWD=D:\lab_codes\AgenteCLI
API_KEY=your_gemini_api_key_here
MODEL=gemini-3.5-flash-lite
SESSION_ALLOW=true
```

When updating `standard.txt` from the UI (`Update standard.txt`), if the API Key input is left blank, `API_KEY` falls back to the active model (`selectedModel`) so a non-empty placeholder value is written[cite: 9].

## Running Locally

1. Ensure `index.html`, `bridge.ps1`, and `standard.txt` are in `D:\lab_codes\AgenteCLI` (or your chosen directory).
2. Start the PowerShell bridge on port `8765`:

```powershell
powershell.exe -NoExit -ExecutionPolicy Bypass -File "D:\lab_codes\AgenteCLI\bridge.ps1" -Port 8765 -DefaultCwd "D:\lab_codes\AgenteCLI"
```

3. Open `index.html` in your browser, enter your Gemini API Key, verify the bridge status (`:8765`), select or check a model, and start prompting[cite: 8, 9].

## Notes & Safety

* The bridge binds to `[http://127.0.0.1:8765](http://127.0.0.1:8765)` and executes PowerShell commands locally on the machine; review `SESSION_ALLOW` and requested commands carefully before running actions that modify or delete files[cite: 8, 9].
* `localStorage` (`gemini_cli_web_state_v1`) stores your API key, selected model, session command toggle, and theme in the browser[cite: 9].