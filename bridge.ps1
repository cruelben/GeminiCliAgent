param(
    [int]$Port = 8765,
    [string]$DefaultCwd = "D:\lab_codes\AgenteCLI"
)

$prefix = "http://127.0.0.1:$Port/";
$standardFile = Join-Path $PSScriptRoot "standard.txt";
$systemPromptFile = Join-Path $PSScriptRoot "system_prompt.txt";

function Read-StandardConfig([string]$fallbackCwd) {
    $cfg = @{
        defaultCwd   = $fallbackCwd;
        apiKey       = "";
        model        = "gemini-3.5-flash-lite";
        sessionAllow = $true
    };

    if (-not (Test-Path -LiteralPath $standardFile)) {
        return $cfg;
    }

    foreach ($line in (Get-Content -LiteralPath $standardFile -Encoding UTF8)) {
        $trimmed = $line.Trim();
        if ([string]::IsNullOrWhiteSpace($trimmed) -or $trimmed.StartsWith("#") -or $trimmed.StartsWith(";")) {
            continue;
        }
        $idx = $trimmed.IndexOf("=");
        if ($idx -le 0) {
            continue;
        }

        $key = $trimmed.Substring(0, $idx).Trim().ToUpperInvariant();
        $val = $trimmed.Substring($idx + 1).Trim();

        switch ($key) {
            "DEFAULT_CWD" {
                if (-not [string]::IsNullOrWhiteSpace($val)) {
                    $cfg.defaultCwd = $val;
                }
            }
            "API_KEY" {
                $cfg.apiKey = $val;
            }
            "MODEL" {
                if (-not [string]::IsNullOrWhiteSpace($val)) {
                    $cfg.model = $val;
                }
            }
            "SESSION_ALLOW" {
                $cfg.sessionAllow = ($val.ToLowerInvariant() -in @("1", "true", "yes", "si", "on"));
            }
        }
    }

    return $cfg;
}

function Read-ExternalSystemPrompt([string]$activeCwd) {
    if (-not (Test-Path -LiteralPath $systemPromptFile)) {
        return @{ ok = $false; exists = $false; prompt = ""; path = $systemPromptFile };
    }

    $rawPrompt = [System.IO.File]::ReadAllText($systemPromptFile, [System.Text.Encoding]::UTF8);
    $expanded = $rawPrompt.Replace("{cwd}", $activeCwd).Replace("<cwd>", $activeCwd);

    return @{
        ok     = $true;
        exists = $true;
        prompt = $expanded;
        path   = $systemPromptFile
    };
}

$initCfg = Read-StandardConfig $DefaultCwd;
$DefaultCwd = $initCfg.defaultCwd;

$listener = New-Object System.Net.HttpListener;
$listener.Prefixes.Add($prefix);

try {
    $listener.Start();
} catch {
    Write-Host "Errore avvio HttpListener su $prefix : $($_.Exception.Message)" -ForegroundColor Red;
    exit 1;
}

Write-Host "Bridge attivo su $prefix" -ForegroundColor Green;
Write-Host "Directory predefinita: $DefaultCwd" -ForegroundColor Cyan;
Write-Host "File standard: $standardFile" -ForegroundColor DarkCyan;
Write-Host "File system prompt: $systemPromptFile" -ForegroundColor DarkCyan;
Write-Host "Premi Ctrl+C per fermare il bridge.";

function Add-CorsHeaders($response) {
    $response.Headers.Add("Access-Control-Allow-Origin", "*");
    $response.Headers.Add("Access-Control-Allow-Methods", "GET, POST, OPTIONS");
    $response.Headers.Add("Access-Control-Allow-Headers", "Content-Type");
}

function Send-Json($response, $obj, [int]$statusCode = 200) {
    Add-CorsHeaders $response;
    $response.StatusCode = $statusCode;
    $response.ContentType = "application/json; charset=utf-8";
    $json = $obj | ConvertTo-Json -Depth 6 -Compress;
    $bytes = [System.Text.Encoding]::UTF8.GetBytes($json);
    $response.ContentLength64 = $bytes.Length;
    $response.OutputStream.Write($bytes, 0, $bytes.Length);
    $response.OutputStream.Close();
}

function Show-FolderPickerDialog([string]$initialPath, [string]$fallbackDir) {
    $startDir = if (-not [string]::IsNullOrWhiteSpace($initialPath) -and (Test-Path -LiteralPath $initialPath)) {
        $initialPath;
    } elseif (Test-Path -LiteralPath $fallbackDir) {
        $fallbackDir;
    } else {
        "D:\";
    }

    $escapedInit = $startDir.Replace("'", "''");
    $psScript = @"
Add-Type -AssemblyName System.Windows.Forms;
[System.Windows.Forms.Application]::EnableVisualStyles();
`$wshell = New-Object -ComObject WScript.Shell;
`$null = `$wshell.AppActivate('Cerca cartella');
`$dlg = New-Object System.Windows.Forms.FolderBrowserDialog;
`$dlg.Description = 'Seleziona la directory di lavoro';
`$dlg.SelectedPath = '$escapedInit';
`$dlg.ShowNewFolderButton = `$true;
`$top = New-Object System.Windows.Forms.Form;
`$top.TopMost = `$true;
`$top.ShowInTaskbar = `$false;
`$top.StartPosition = [System.Windows.Forms.FormStartPosition]::CenterScreen;
`$top.Show();
`$res = `$dlg.ShowDialog(`$top);
`$top.Close();
`$top.Dispose();
if (`$res -eq [System.Windows.Forms.DialogResult]::OK -and -not [string]::IsNullOrWhiteSpace(`$dlg.SelectedPath)) {
    [Console]::OutputEncoding = [System.Text.Encoding]::UTF8;
    [Console]::Write(`$dlg.SelectedPath);
}
"@

    $encoded = [Convert]::ToBase64String([System.Text.Encoding]::Unicode.GetBytes($psScript));
    $psi = New-Object System.Diagnostics.ProcessStartInfo;
    $psi.FileName = "powershell.exe";
    $psi.Arguments = "-NoProfile -STA -ExecutionPolicy Bypass -EncodedCommand $encoded";
    $psi.RedirectStandardOutput = $true;
    $psi.RedirectStandardError = $true;
    $psi.UseShellExecute = $false;
    $psi.CreateNoWindow = $true;

    $proc = New-Object System.Diagnostics.Process;
    $proc.StartInfo = $psi;
    [void]$proc.Start();
    $out = $proc.StandardOutput.ReadToEnd().Trim();
    $proc.WaitForExit();

    if ($proc.ExitCode -eq 0 -and -not [string]::IsNullOrWhiteSpace($out)) {
        return @{ ok = $true; cancelled = $false; path = $out };
    }
    return @{ ok = $true; cancelled = $true; path = $null };
}

while ($listener.IsListening) {
    try {
        $ctx = $listener.GetContext();
        $req = $ctx.Request;
        $res = $ctx.Response;
        $path = $req.Url.AbsolutePath.ToLowerInvariant();
        $currentCfg = Read-StandardConfig $DefaultCwd;
        $activeDefaultCwd = $currentCfg.defaultCwd;

        if ($req.HttpMethod -eq "OPTIONS") {
            Add-CorsHeaders $res;
            $res.StatusCode = 204;
            $res.Close();
            continue;
        }

        if ($req.HttpMethod -eq "GET" -and ($path -eq "/health" -or $path -eq "/")) {
            Send-Json $res @{
                ok           = $true;
                status       = "ok";
                port         = $Port;
                defaultCwd   = $currentCfg.defaultCwd;
                apiKey       = $currentCfg.apiKey;
                model        = $currentCfg.model;
                sessionAllow = $currentCfg.sessionAllow
            } 200;
            continue;
        }

        if ($req.HttpMethod -eq "GET" -and $path -eq "/system-prompt") {
            $cwdParam = $req.QueryString["cwd"];
            $targetCwd = if (-not [string]::IsNullOrWhiteSpace($cwdParam)) { $cwdParam } else { $activeDefaultCwd };
            $promptResult = Read-ExternalSystemPrompt $targetCwd;
            Send-Json $res $promptResult 200;
            continue;
        }

        if ($req.HttpMethod -eq "GET" -and $path -eq "/pick-folder") {
            $initParam = $req.QueryString["initial"];
            $pickResult = Show-FolderPickerDialog $initParam $activeDefaultCwd;
            Send-Json $res $pickResult 200;
            continue;
        }

        if ($req.HttpMethod -eq "POST") {
            $reader = New-Object System.IO.StreamReader($req.InputStream, [System.Text.Encoding]::UTF8);
            $rawBody = $reader.ReadToEnd();
            $reader.Close();

            $payload = $null;
            if (-not [string]::IsNullOrWhiteSpace($rawBody)) {
                $payload = $rawBody | ConvertFrom-Json;
            }

            $cmd = if ($payload -and $payload.command) { [string]$payload.command } else { "" };
            $cwd = if ($payload -and $payload.cwd -and (Test-Path -LiteralPath $payload.cwd)) { [string]$payload.cwd } else { $activeDefaultCwd };

            if ([string]::IsNullOrWhiteSpace($cmd)) {
                Send-Json $res @{ ok = $false; output = "Comando vuoto." } 400;
                continue;
            }

            Write-Host "[$(Get-Date -Format 'HH:mm:ss')] ($cwd) > $cmd" -ForegroundColor Yellow;

            $escapedCwd = $cwd.Replace("'", "''");
            $wrappedCmd = "`$ProgressPreference = 'SilentlyContinue'; Set-Location -LiteralPath '$escapedCwd'; $cmd";
            $encodedCmd = [Convert]::ToBase64String([System.Text.Encoding]::Unicode.GetBytes($wrappedCmd));

            $psi = New-Object System.Diagnostics.ProcessStartInfo;
            $psi.FileName = "powershell.exe";
            $psi.Arguments = "-NoProfile -ExecutionPolicy Bypass -EncodedCommand $encodedCmd";
            $psi.WorkingDirectory = $cwd;
            $psi.RedirectStandardOutput = $true;
            $psi.RedirectStandardError = $true;
            $psi.UseShellExecute = $false;
            $psi.CreateNoWindow = $true;

            $proc = New-Object System.Diagnostics.Process;
            $proc.StartInfo = $psi;
            [void]$proc.Start();
            $stdOut = $proc.StandardOutput.ReadToEnd();
            $stdErr = $proc.StandardError.ReadToEnd();
            $proc.WaitForExit();

            $cleanErr = ($stdErr -split "`r?`n" | Where-Object {
                $_ -notmatch '^#< CLIXML' -and
                $_ -notmatch '<Objs\b' -and
                $_ -notmatch 'Preparazione dei moduli per il primo utilizzo'
            }) -join "`n";

            $hasError = ($proc.ExitCode -ne 0);
            $combined = ($stdOut + "`n" + $cleanErr).Trim();

            Send-Json $res @{
                ok       = (-not $hasError);
                cwd      = $cwd;
                exitCode = $proc.ExitCode;
                output   = $combined
            } 200;
            continue;
        }

        Send-Json $res @{ ok = $false; status = "not_found"; path = $path } 404;
    } catch [System.Net.HttpListenerException] {
        break;
    } catch {
        try {
            Send-Json $ctx.Response @{ ok = $false; output = $_.Exception.Message } 500;
        } catch {}
    }
}

$listener.Stop();
$listener.Close();