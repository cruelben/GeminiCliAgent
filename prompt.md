# Contesto di sessione — Agente Gemini CLI (`D:\lab_codes\AgenteCLI`)

## 1. Obiettivo del progetto

L'obiettivo del progetto è mantenere e perfezionare un agente locale composto da un'interfaccia web (`index.html`) e da un bridge HTTP in PowerShell (`bridge.ps1`, avviabile tramite `avvia_bridge.bat`) per dialogare con i modelli Google Gemini (`generateContent`) ed eseguire comandi o operazioni su file e cartelle in una directory di lavoro configurabile su Windows 11.

L'ambiente di esecuzione combina:
* **Frontend:** HTML5, CSS3 e JavaScript vanilla in un singolo file (`index.html`).
* **Bridge locale:** Windows PowerShell con `System.Net.HttpListener` in ascolto su `http://127.0.0.1:8765`.
* **Avvio e configurazione:** script batch (`avvia_bridge.bat`) e file di configurazione `standard.txt` nella directory `D:\lab_codes\AgenteCLI`.

## 2. Architettura e struttura

* **`index.html` (Interfaccia web e client Gemini):**
  * Gestione tema chiaro/scuro, rilevamento automatico della lingua (`it`/`en`), inserimento/mostra/reset dell'API Key e persistenza delle preferenze in `localStorage` (`gemini_cli_web_state_v1`).
  * Scoperta dei modelli tramite `/v1beta/models` e verifica d'uso (`discoverModelsFromApi`, `probeSingleModelWithPrompt`) con timeout di 10 secondi e filtro dei modelli non testuali/specializzati.
  * Gestione della directory di lavoro (`getActiveCwd`, `browseDirectory`, `resetDefaultCwd`) e controllo/avvio del bridge (`checkBridge`, `triggerBridgeLaunch`, `startBridgePolling`).
  * Contatore token e peso sessione (`estimateHistoryTokens`, `updateSessionMeter`), allegati e incolla screenshot con `Ctrl+V` (`handleFiles`, `renderStaged`).
  * Rendering messaggi e blocchi codice (`renderFormattedInto`) con pulsanti `Copia`, `Scarica` e `Anteprima` (per HTML), gestione comandi CLI (`extractAction`, `runBridgeDirect`, `executeBridgeCommand`, `appendBotMessage`), riepilogo e reset conversazione (`handleResetPromptToNewChat`), generazione automatica di `README.md` (`handleGenerateReadmeViaCli`) e aggiornamento di `standard.txt` (`buildStandardFileContent`, `handleSaveStandardTxt`).
* **`bridge.ps1` (Server HTTP locale su porta `8765`):**
  * Legge `standard.txt` con `Read-StandardConfig` (ignorando righe vuote e commenti con `#` o `;`).
  * Espone `GET /health` e `GET /` per restituire stato e configurazione (`defaultCwd`, `apiKey`, `model`, `sessionAllow`).
  * Espone `GET /pick-folder` (`Show-FolderPickerDialog`) per aprire il selettore cartella Windows.
  * Gestisce richieste `POST` per eseguire comandi PowerShell nella directory indicata, ripulendo l'output da eventuali messaggi CLIXML.
* **`avvia_bridge.bat`:**
  * Controlla con `netstat` e `findstr` se la porta `8765` è già in ascolto (`LISTENING`); se non lo è, avvia `bridge.ps1` in una nuova finestra PowerShell con `-ExecutionPolicy Bypass`.
* **`standard.txt` e file di lavoro:**
  * Memorizza la configurazione chiave-valore (`DEFAULT_CWD`, `API_KEY`, `MODEL`, `SESSION_ALLOW`) nella directory del progetto, accanto a file di prova/progetto come `prova.html`.

## 3. Scelte tecniche e vincoli

* **Formato e nomi chiave di `standard.txt`:** `buildStandardFileContent()` deve scrivere chiavi in maiuscolo (`DEFAULT_CWD=`, `API_KEY=`, `MODEL=`, `SESSION_ALLOW=`) così da allinearsi alla lettura di `bridge.ps1` ed evitare configurazioni incomplete o illeggibili al riavvio.
* **Fallback per `API_KEY` in `standard.txt`:** Quando il campo API Key è vuoto al momento del salvataggio di `standard.txt`, `API_KEY=` deve assumere il valore del modello attualmente selezionato/funzionante (`selectedModel`, ad esempio `gemini-3.5-flash-lite`) invece di rimanere vuoto o usare un segnaposto numerico fisso.
* **Comandi CLI e percorsi relativi:** Quando il modello risponde con un blocco JSON `{"command":"...","reason":"..."}` per eseguire comandi o creare/modificare/eliminare file o cartelle, deve usare comandi PowerShell validi e percorsi relativi alla directory di lavoro attiva (evitando percorsi assoluti con lettera di unità come `D:\...`).
* **Raccolta in unico blocco con quattro backtick (` ```` `):** Per evitare che i blocchi di codice interni con tre backtick (` ``` `) spezzino la formattazione durante l'esportazione o la copia, l'intero documento viene racchiuso tra quattro backtick all'inizio e alla fine, mentre `unwrapQuadFence()` rimuove i fence esterni prima di salvare `README.md` su disco.

## 4. Cosa resta da fare

* Verificare l'aggiornamento di `standard.txt` dal pulsante dedicato quando l'API Key è vuota (confermando che `API_KEY=` prenda `selectedModel`) e controllare che il riavvio del bridge e dell'agente carichi correttamente i valori salvati.
* Proseguire con eventuali ulteriori modifiche o nuove funzionalità su `index.html`, `bridge.ps1`, `avvia_bridge.bat` e `standard.txt` nella nuova sessione di lavoro.
`