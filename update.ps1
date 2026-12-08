<#
.SYNOPSIS
    Script unificado de atualizações (Winget, Microsoft Store e Windows Update) com Multi-idioma (PT/EN).
    Inclui autoverificação de ExecutionPolicy, Winget, instalação automática do PS7 via GitHub,
    retoma automática sem UAC e Windows Update com atualizações opcionais (sem previews).
#>

$ErrorActionPreference = "Stop"

# =========================================================
# CONFIGURAÇÃO
# =========================================================
$UsarMicrosoftUpdate   = $true    # Inclui atualizações de outros produtos Microsoft (Office, .NET, etc.)
$IncluirFeatureUpdates = $false   # $true = permite upgrades de versão do Windows (ex.: 24H2 -> 25H2)
$MaxReiniciosWU        = 3        # Reinícios automáticos máx. para concluir o Windows Update (só com a opção R)
$FiltroPreview         = 'Preview|Pr[eé]-?visualiza'   # Títulos que correspondem a isto nunca são instalados

# =========================================================
# 0. DETEÇÃO DE IDIOMA DO SISTEMA (PT ou EN)
# =========================================================
$sysLang = (Get-Culture).TwoLetterISOLanguageName
$isPT = ($sysLang -eq 'pt')

$msg = if ($isPT) {
    @{
        PolicyBlock      = "[!] A política de execução atual ({0}) pode bloquear scripts."
        PolicyChanged    = "[OK] Política alterada automaticamente para 'RemoteSigned' (CurrentUser)."
        PolicyErrorTitle = "ERRO: EXECUÇÃO DE SCRIPTS BLOQUEADA NO SISTEMA"
        PolicyErrorDesc  = "O Windows impediu a alteração automática da política de scripts."
        PolicySteps      = "Siga estes passos para autorizar:`n1. Abra o menu Iniciar, escreva 'PowerShell', clique com o botão direito e escolha 'Executar como Administrador'.`n2. Cole e execute o seguinte comando:"
        PressEnter       = "Pressione Enter para sair"
        PsNotFndTitle    = "POWERSHELL 7 NÃO ENCONTRADO"
        PsDownloading    = "A obter a versão estável mais recente diretamente do GitHub oficial..."
        PsDownloadingAs  = "A descarregar {0}..."
        PsInstalling     = "A instalar o PowerShell 7 (poderá surgir um pedido de Administrador)..."
        PsSuccess        = "[OK] PowerShell 7 instalado com sucesso!"
        PsErrorGitHub    = "Falha ao instalar o PowerShell 7 automaticamente: {0}"
        PsManualDL       = "Descarregue manualmente em: https://github.com/PowerShell/PowerShell/releases/latest"
        PsTransferring   = "A transferir execução para o PowerShell 7..."
        WingetMissing    = "[!] Winget não detetado. A tentar registar o App Installer do sistema..."
        WingetErrTitle   = "ERRO: WINGET NÃO ESTÁ INSTALADO OU AUTORIZADO"
        WingetErrDesc    = "O Gestor de Pacotes do Windows (Winget) não está disponível neste computador."
        WingetSteps      = "Instruções para instalar/autorizar o Winget:`n1. Abra a 'Microsoft Store', procure por 'Instalador de Aplicações' (App Installer) e clique em 'Atualizar' ou 'Obter'."
        ConfigTitle      = "CONFIGURAÇÃO INICIAL"
        ConfigPrompt     = "O que deseja que o computador faça no final?"
        OptRestart       = "[R] Reiniciar o computador no final"
        OptShutdown      = "[E] Encerrar (Desligar) o computador no final"
        OptNothing       = "[S] Não fazer nada (manter o PC ligado)"
        OptInput         = "Digite a sua opção (R / E / S)"
        Stage1Desc       = "[1/3] A atualizar repositórios e aplicações (Winget)..."
        Stage2Desc       = "[2/3] A abrir a Microsoft Store e a procurar atualizações de apps..."
        Stage2OpenStore  = "A abrir a Biblioteca da Microsoft Store e a forçar verificação de atualizações..."
        Stage2Waiting    = "A aguardar que a Microsoft Store conclua as transferências e instalações..."
        Stage2Done       = "[OK] Atualizações da Microsoft Store concluídas (ou nenhuma pendente)."
        StoreSearching   = "A pedir à Microsoft Store todas as atualizações de apps disponíveis..."
        StoreFound       = "Microsoft Store: {0} atualização(ões) encontrada(s), {1} concluída(s), {2} com erro."
        StoreFallback    = "[!] Não foi possível usar o método direto da Store ({0}). A usar a app da Microsoft Store como alternativa..."
        StageError       = "[ERRO] Esta etapa falhou, a continuar com a seguinte: {0}"
        NoUpdatesNoBoot  = "Não foi instalada nenhuma atualização, por isso o computador não será reiniciado."
        Stage3Desc       = "[3/3] A procurar e instalar Windows Updates (incluindo opcionais, sem previews)..."
        WuMsUpdateFail   = "[!] Não foi possível ativar o Microsoft Update; a usar apenas o Windows Update."
        WuSearching      = "A procurar atualizações (passagem {0})..."
        WuSkipPreview    = "  [ignorada - preview]            {0}"
        WuSkipUpgrade    = "  [ignorada - nova versão do SO]  {0}"
        WuSkipInput      = "  [ignorada - requer interação]   {0}"
        WuToInstall      = "  [a instalar]                    {0}"
        WuOptional       = " (opcional)"
        WuNone           = "[OK] Não há mais atualizações para instalar."
        WuDownloading    = "A transferir ({0}/{1}): {2}"
        WuInstalling     = "A instalar {0} atualização(ões)..."
        WuResultOk       = "  [OK]    {0}"
        WuResultFail     = "  [FALHOU 0x{1:X8}] {0}"
        WuError          = "[ERRO] Windows Update: {0}"
        WuRebootResume   = "É necessário reiniciar para continuar o Windows Update. O script retoma sozinho depois de iniciar sessão. A reiniciar dentro de 10 segundos..."
        WuRebootPending  = "[!] Algumas atualizações só ficam concluídas depois de reiniciar o computador."
        AllDone          = "Todas as atualizações foram concluídas!"
        Restarting       = "A reiniciar o computador dentro de 10 segundos..."
        ShuttingDown     = "A encerrar o computador dentro de 10 segundos..."
        FinishedOk       = "Operação concluída. O computador permanecerá ligado."
        PressExit        = "Pressione Enter para fechar"
    }
} else {
    @{
        PolicyBlock      = "[!] The current execution policy ({0}) may block scripts."
        PolicyChanged    = "[OK] Policy automatically changed to 'RemoteSigned' (CurrentUser)."
        PolicyErrorTitle = "ERROR: SCRIPT EXECUTION BLOCKED ON SYSTEM"
        PolicyErrorDesc  = "Windows prevented the automatic change of the script execution policy."
        PolicySteps      = "Follow these steps to authorize:`n1. Open the Start menu, type 'PowerShell', right-click and choose 'Run as Administrator'.`n2. Paste and run the following command:"
        PressEnter       = "Press Enter to exit"
        PsNotFndTitle    = "POWERSHELL 7 NOT FOUND"
        PsDownloading    = "Fetching the latest stable version directly from official GitHub..."
        PsDownloadingAs  = "Downloading {0}..."
        PsInstalling     = "Installing PowerShell 7 (an Administrator prompt may appear)..."
        PsSuccess        = "[OK] PowerShell 7 installed successfully!"
        PsErrorGitHub    = "Failed to automatically install PowerShell 7: {0}"
        PsManualDL       = "Download manually at: https://github.com/PowerShell/PowerShell/releases/latest"
        PsTransferring   = "Transferring execution to PowerShell 7..."
        WingetMissing    = "[!] Winget not detected. Attempting to register system App Installer..."
        WingetErrTitle   = "ERROR: WINGET IS NOT INSTALLED OR AUTHORIZED"
        WingetErrDesc    = "The Windows Package Manager (Winget) is not available on this computer."
        WingetSteps      = "Instructions to install/authorize Winget:`n1. Open the 'Microsoft Store', search for 'App Installer' and click 'Update' or 'Get'."
        ConfigTitle      = "INITIAL CONFIGURATION"
        ConfigPrompt     = "What should the computer do when finished?"
        OptRestart       = "[R] Restart the computer at the end"
        OptShutdown      = "[E] Shut down the computer at the end"
        OptNothing       = "[S] Do nothing (keep PC turned on)"
        OptInput         = "Type your option (R / E / S)"
        Stage1Desc       = "[1/3] Updating repositories and applications (Winget)..."
        Stage2Desc       = "[2/3] Opening Microsoft Store and checking for app updates..."
        Stage2OpenStore  = "Opening Microsoft Store Library and forcing update scan..."
        Stage2Waiting    = "Waiting for Microsoft Store to finish downloads and installations..."
        Stage2Done       = "[OK] Microsoft Store updates finished (or none pending)."
        StoreSearching   = "Asking Microsoft Store for all available app updates..."
        StoreFound       = "Microsoft Store: {0} update(s) found, {1} completed, {2} failed."
        StoreFallback    = "[!] Direct Store method unavailable ({0}). Falling back to the Microsoft Store app..."
        StageError       = "[ERROR] This stage failed, continuing with the next one: {0}"
        NoUpdatesNoBoot  = "No updates were installed, so the computer will not be restarted."
        Stage3Desc       = "[3/3] Checking and installing Windows Updates (including optional, no previews)..."
        WuMsUpdateFail   = "[!] Could not enable Microsoft Update; using Windows Update only."
        WuSearching      = "Searching for updates (pass {0})..."
        WuSkipPreview    = "  [skipped - preview]            {0}"
        WuSkipUpgrade    = "  [skipped - new OS version]     {0}"
        WuSkipInput      = "  [skipped - needs user input]   {0}"
        WuToInstall      = "  [installing]                   {0}"
        WuOptional       = " (optional)"
        WuNone           = "[OK] No more updates to install."
        WuDownloading    = "Downloading ({0}/{1}): {2}"
        WuInstalling     = "Installing {0} update(s)..."
        WuResultOk       = "  [OK]    {0}"
        WuResultFail     = "  [FAILED 0x{1:X8}] {0}"
        WuError          = "[ERROR] Windows Update: {0}"
        WuRebootResume   = "A restart is required to continue Windows Update. The script will resume after you sign in. Restarting in 10 seconds..."
        WuRebootPending  = "[!] Some updates will only finish after the computer is restarted."
        AllDone          = "All updates have been completed!"
        Restarting       = "Restarting the computer in 10 seconds..."
        ShuttingDown     = "Shutting down the computer in 10 seconds..."
        FinishedOk       = "Operation completed. The computer will remain powered on."
        PressExit        = "Press Enter to close"
    }
}

# =========================================================
# 1. VERIFICAÇÃO DE AUTORIZAÇÃO PARA CORRER SCRIPTS
# =========================================================
$currentPolicy = Get-ExecutionPolicy
if ($currentPolicy -in @("Restricted", "AllSigned", "Undefined")) {
    Write-Host ($msg.PolicyBlock -f $currentPolicy) -ForegroundColor Yellow
    try {
        Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser -Force -ErrorAction Stop
        Write-Host $msg.PolicyChanged -ForegroundColor Green
    } catch {
        Write-Host "`n====================================================" -ForegroundColor Red
        Write-Host $msg.PolicyErrorTitle -ForegroundColor Red
        Write-Host "====================================================" -ForegroundColor Red
        Write-Host $msg.PolicyErrorDesc -ForegroundColor White
        Write-Host "`n$($msg.PolicySteps)" -ForegroundColor Yellow
        Write-Host "   Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope LocalMachine -Force" -ForegroundColor Cyan
        Read-Host -Prompt "`n$($msg.PressEnter)"
        exit 1
    }
}

# =========================================================
# 2. VERIFICAÇÃO E INSTALAÇÃO DO POWERSHELL 7 VIA GITHUB
# =========================================================
if ($PSVersionTable.PSVersion.Major -lt 7) {
    $pwshCmd = Get-Command pwsh.exe -ErrorAction SilentlyContinue

    if (-not $pwshCmd) {
        Write-Host "`n====================================================" -ForegroundColor Yellow
        Write-Host $msg.PsNotFndTitle -ForegroundColor Yellow
        Write-Host "====================================================" -ForegroundColor Yellow
        Write-Host $msg.PsDownloading -ForegroundColor Cyan

        try {
            [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
            $release = Invoke-RestMethod -Uri "https://api.github.com/repos/PowerShell/PowerShell/releases/latest" -Headers @{ "User-Agent" = "PowerShell-AutoUpdater" }

            $arch = if ($env:PROCESSOR_ARCHITECTURE -eq "ARM64") { "win-arm64.msi" } else { "win-x64.msi" }
            $asset = $release.assets | Where-Object { $_.name -like "*$arch" } | Select-Object -First 1

            if (-not $asset) { throw "Installer ($arch) not found in latest release." }

            $msiPath = Join-Path $env:TEMP $asset.name
            Write-Host ($msg.PsDownloadingAs -f $asset.name) -ForegroundColor Cyan
            Invoke-WebRequest -Uri $asset.browser_download_url -OutFile $msiPath -UseBasicParsing

            Write-Host $msg.PsInstalling -ForegroundColor Cyan
            $installProc = Start-Process -FilePath "msiexec.exe" -ArgumentList "/i `"$msiPath`" /qn /norestart ADD_EXPLORER_CONTEXT_MENU_OPENPOWERSHELL=1 ADD_PATH=1" -Verb RunAs -Wait -PassThru

            Remove-Item $msiPath -Force -ErrorAction SilentlyContinue

            if ($installProc.ExitCode -ne 0) {
                throw "MSI installer returned exit code $($installProc.ExitCode)."
            }

            $env:Path = [System.Environment]::GetEnvironmentVariable("Path", "Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path", "User")
            Write-Host $msg.PsSuccess -ForegroundColor Green
        } catch {
            Write-Host "`n[ERRO] $($msg.PsErrorGitHub -f $_)" -ForegroundColor Red
            Write-Host $msg.PsManualDL -ForegroundColor Yellow
            Read-Host -Prompt $msg.PressEnter
            exit 1
        }
    }

    Write-Host $msg.PsTransferring -ForegroundColor Cyan
    Start-Process "pwsh.exe" -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`"" -Verb RunAs
    exit
}

# =========================================================
# 3. GARANTIR PRIVILÉGIOS DE ADMINISTRADOR NO POWERSHELL 7
# =========================================================
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Start-Process "pwsh.exe" -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`"" -Verb RunAs
    exit
}

# =========================================================
# 4. VERIFICAÇÃO E AUTORIZAÇÃO DO WINGET
# =========================================================
if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
    Write-Host "`n$($msg.WingetMissing)" -ForegroundColor Yellow
    try {
        Add-AppxPackage -RegisterByFamilyName -MainPackage Microsoft.DesktopAppInstaller_8wekyb3d8bbwe -ErrorAction Stop
        Start-Sleep -Seconds 2
    } catch {}

    if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
        Write-Host "`n====================================================" -ForegroundColor Red
        Write-Host $msg.WingetErrTitle -ForegroundColor Red
        Write-Host "====================================================" -ForegroundColor Red
        Write-Host $msg.WingetErrDesc -ForegroundColor White
        Write-Host "`n$($msg.WingetSteps)" -ForegroundColor Yellow
        Read-Host -Prompt $msg.PressEnter
        exit 1
    }
}

try {
    winget source update --disable-interactivity | Out-Null
} catch {}

# =========================================================
# 5. GESTÃO DE ESTADO E RETOMA SEM UAC (SCHEDULED TASK)
# =========================================================
$StateDir     = "$env:ProgramData\AutoUpdateScript"
$ChoiceFile   = "$StateDir\Choice.txt"
$StageFile    = "$StateDir\Stage.txt"
$WuRoundsFile = "$StateDir\WuRounds.txt"
$UpdatedFile  = "$StateDir\Updated.txt"     # existe se algo foi atualizado desde o último reinício
$SnapFile     = "$StateDir\Snapshot1.txt"
$TaskName     = "AutoUpdateScript_Resume"

if (-not (Test-Path $StateDir)) { New-Item -Path $StateDir -ItemType Directory -Force | Out-Null }

function Set-AutoResumeTask {
    param([bool]$Enable)
    if ($Enable) {
        $action  = New-ScheduledTaskAction -Execute "pwsh.exe" -Argument "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`""
        $trigger = New-ScheduledTaskTrigger -AtLogOn
        $principal = New-ScheduledTaskPrincipal -UserId $env:USERNAME -LogonType Interactive -RunLevel Highest
        $settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan -Hours 4)
        Register-ScheduledTask -TaskName $TaskName -Action $action -Trigger $trigger -Principal $principal -Settings $settings -Force | Out-Null
    } else {
        Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false -ErrorAction SilentlyContinue
    }
}

# =========================================================
# FUNÇÕES AUXILIARES: DETETAR SE ALGO FOI REALMENTE ATUALIZADO
# =========================================================
function Set-UpdatedFlag { Set-Content -Path $UpdatedFile -Value "1" }

# Lista de apps da Store/Appx (via Windows PowerShell, onde o módulo Appx funciona sempre)
function Get-AppxSnapshot {
    try {
        @(powershell.exe -NoProfile -NonInteractive -Command 'Get-AppxPackage | ForEach-Object { $_.PackageFullName }') |
            Where-Object { $_ } | Sort-Object -Unique
    } catch { @() }
}

# Programas instalados (nome + versão) + apps Appx
function Get-SoftwareSnapshot {
    $paths = @(
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*',
        'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*',
        'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*'
    )
    $reg = Get-ItemProperty -Path $paths -ErrorAction SilentlyContinue |
        Where-Object { $_.DisplayName } |
        ForEach-Object { "$($_.DisplayName)|$($_.DisplayVersion)" }
    @(@($reg) + @(Get-AppxSnapshot)) | Sort-Object -Unique
}

function Test-SnapshotChanged {
    param([string[]]$Before, [string[]]$After)
    return ((@($Before) -join "`n") -ne (@($After) -join "`n"))
}

# =========================================================
# FUNÇÕES DO WINDOWS UPDATE (API nativa do Windows Update Agent)
# =========================================================
$MicrosoftUpdateServiceId = '7971f918-a847-4430-9279-4a52d1efe18d'
$UpgradesCategoryId       = '3689bdc8-b205-4af4-8d4a-a63924c5e9d5'   # Categoria "Upgrades" (novas versões do Windows)

function Test-RebootPending {
    try { return [bool](New-Object -ComObject Microsoft.Update.SystemInfo).RebootRequired } catch { return $false }
}

# Instala obrigatórias + opcionais (exceto previews). Devolve $true se for preciso reiniciar.
function Invoke-WindowsUpdateAll {
    $session = New-Object -ComObject Microsoft.Update.Session
    $session.ClientApplicationID = 'AutoUpdateScript'
    $searcher = $session.CreateUpdateSearcher()

    if ($UsarMicrosoftUpdate) {
        try {
            $serviceManager = New-Object -ComObject Microsoft.Update.ServiceManager
            $null = $serviceManager.AddService2($MicrosoftUpdateServiceId, 7, '')
            $searcher.ServerSelection = 3   # ssOthers
            $searcher.ServiceID = $MicrosoftUpdateServiceId
        } catch {
            Write-Host $msg.WuMsUpdateFail -ForegroundColor Yellow
        }
    }

    $rebootRequired = $false

    # Várias passagens: algumas atualizações só aparecem depois de outras estarem instaladas.
    for ($pass = 1; $pass -le 3; $pass++) {
        Write-Host "`n$($msg.WuSearching -f $pass)" -ForegroundColor Cyan

        # BrowseOnly=0 -> atualizações normais | BrowseOnly=1 -> atualizações opcionais
        $found = [ordered]@{}
        foreach ($criteria in @(
            "IsInstalled=0 and IsHidden=0 and BrowseOnly=0",
            "IsInstalled=0 and IsHidden=0 and BrowseOnly=1"
        )) {
            $result = $searcher.Search($criteria)
            foreach ($u in $result.Updates) { $found[$u.Identity.UpdateID] = $u }
        }

        $toInstall = New-Object -ComObject Microsoft.Update.UpdateColl
        foreach ($u in $found.Values) {
            $categoryIds = @($u.Categories | ForEach-Object { $_.CategoryID })
            $label = $u.Title + $(if ($u.BrowseOnly) { $msg.WuOptional } else { '' })

            if ($u.Title -match $FiltroPreview) {
                Write-Host ($msg.WuSkipPreview -f $label) -ForegroundColor DarkGray
            } elseif (-not $IncluirFeatureUpdates -and ($categoryIds -contains $UpgradesCategoryId)) {
                Write-Host ($msg.WuSkipUpgrade -f $label) -ForegroundColor DarkGray
            } elseif ($u.InstallationBehavior.CanRequestUserInput) {
                Write-Host ($msg.WuSkipInput -f $label) -ForegroundColor DarkGray
            } else {
                if (-not $u.EulaAccepted) { $u.AcceptEula() }
                $null = $toInstall.Add($u)
                Write-Host ($msg.WuToInstall -f $label) -ForegroundColor White
            }
        }

        if ($toInstall.Count -eq 0) {
            Write-Host $msg.WuNone -ForegroundColor Green
            break
        }

        # Transferência (uma a uma, para mostrar progresso)
        for ($i = 0; $i -lt $toInstall.Count; $i++) {
            $u = $toInstall.Item($i)
            if ($u.IsDownloaded) { continue }
            Write-Host ($msg.WuDownloading -f ($i + 1), $toInstall.Count, $u.Title) -ForegroundColor Cyan
            $single = New-Object -ComObject Microsoft.Update.UpdateColl
            $null = $single.Add($u)
            $downloader = $session.CreateUpdateDownloader()
            $downloader.Updates = $single
            try { $null = $downloader.Download() } catch {
                Write-Host ($msg.WuResultFail -f $u.Title, $_.Exception.HResult) -ForegroundColor Red
            }
        }

        # Instalação (em lote, só as que ficaram transferidas)
        $ready = New-Object -ComObject Microsoft.Update.UpdateColl
        foreach ($u in $toInstall) { if ($u.IsDownloaded) { $null = $ready.Add($u) } }
        if ($ready.Count -eq 0) { break }

        Write-Host ($msg.WuInstalling -f $ready.Count) -ForegroundColor Cyan
        $installer = $session.CreateUpdateInstaller()
        $installer.ForceQuiet = $true
        $installer.Updates = $ready
        $installResult = $installer.Install()

        $succeeded = 0
        for ($i = 0; $i -lt $ready.Count; $i++) {
            $r = $installResult.GetUpdateResult($i)
            if ($r.ResultCode -in 2, 3) {   # 2 = Succeeded, 3 = SucceededWithErrors
                $succeeded++
                Write-Host ($msg.WuResultOk -f $ready.Item($i).Title) -ForegroundColor Green
            } else {
                Write-Host ($msg.WuResultFail -f $ready.Item($i).Title, $r.HResult) -ForegroundColor Red
            }
        }

        $script:WuInstalledCount += $succeeded
        if ($installResult.RebootRequired) { $rebootRequired = $true; break }
        if ($succeeded -eq 0) { break }   # evita repetir indefinidamente as mesmas falhas
    }

    return $rebootRequired
}

# =========================================================
# 6. CONFIGURAÇÃO INICIAL (PERGUNTA AO UTILIZADOR)
# =========================================================
if (-not (Test-Path $ChoiceFile)) {
    Clear-Host
    Write-Host "====================================================" -ForegroundColor Yellow
    Write-Host " $($msg.ConfigTitle)" -ForegroundColor Yellow
    Write-Host "====================================================" -ForegroundColor Yellow
    Write-Host $msg.ConfigPrompt -ForegroundColor White
    Write-Host $msg.OptRestart -ForegroundColor Cyan
    Write-Host $msg.OptShutdown -ForegroundColor Cyan
    Write-Host $msg.OptNothing -ForegroundColor Cyan
    Write-Host ""

    do {
        $escolha = Read-Host $msg.OptInput
    } while ($escolha -notmatch '^[RrEeSs]$')

    Set-Content -Path $ChoiceFile -Value $escolha.ToUpper()
    Set-Content -Path $StageFile -Value "1"
}

$stage = [int](Get-Content $StageFile)
$acaoFinal = (Get-Content $ChoiceFile).Trim()
Set-AutoResumeTask -Enable $true

# =========================================================
# ETAPA 1: WINGET UPDATE + UPGRADE
# =========================================================
if ($stage -le 1) {
    Write-Host "`n====================================================" -ForegroundColor Cyan
    Write-Host " $($msg.Stage1Desc)" -ForegroundColor Cyan
    Write-Host "====================================================" -ForegroundColor Cyan

    try {
        # Fotografia do software instalado ANTES (guardada em ficheiro, porque o winget pode
        # atualizar o próprio PowerShell 7 e obrigar o script a recomeçar).
        if (Test-Path $SnapFile) { $before = Get-Content $SnapFile }
        else { $before = Get-SoftwareSnapshot; Set-Content -Path $SnapFile -Value $before }

        $watcherScript = @"
Start-Sleep -Seconds 4
while (Get-Process -Name 'msiexec','winget' -ErrorAction SilentlyContinue) { Start-Sleep -Seconds 2 }
if (Test-Path '$StageFile') {
    Start-ScheduledTask -TaskName '$TaskName' -ErrorAction SilentlyContinue
}
"@
        $watcherPath = "$StateDir\Watcher.ps1"
        Set-Content -Path $watcherPath -Value $watcherScript
        $watcherProc = Start-Process "powershell.exe" -ArgumentList "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$watcherPath`"" -PassThru

        winget source update --disable-interactivity

        winget upgrade --all `
            --include-unknown `
            --disable-interactivity `
            --accept-source-agreements `
            --accept-package-agreements `
            --silent

        if ($watcherProc -and -not $watcherProc.HasExited) {
            Stop-Process -Id $watcherProc.Id -Force -ErrorAction SilentlyContinue
        }

        if (Test-SnapshotChanged -Before $before -After (Get-SoftwareSnapshot)) { Set-UpdatedFlag }
    } catch {
        Write-Host ($msg.StageError -f $_.Exception.Message) -ForegroundColor Red
    }

    Set-Content -Path $StageFile -Value "2"
    $stage = 2
}

# =========================================================
# ETAPA 2: MICROSOFT STORE (ABRIR + PROCURAR E ATUALIZAR APPS)
# =========================================================
if ($stage -le 2) {
    Write-Host "`n====================================================" -ForegroundColor Cyan
    Write-Host " $($msg.Stage2Desc)" -ForegroundColor Cyan
    Write-Host "====================================================" -ForegroundColor Cyan

    try {
        $appxBefore = Get-AppxSnapshot
        Start-Service -Name "InstallService" -ErrorAction SilentlyContinue

        # Método principal: API oficial da Store (AppInstallManager). Só está acessível no
        # Windows PowerShell 5.1 (WinRT), por isso corre num processo à parte e devolve um JSON.
        $storeHelper = @'
param([string]$ResultFile, [int]$TimeoutSeconds = 900)
$ErrorActionPreference = 'Stop'
$res = @{ found = 0; completed = 0; failed = 0; error = $null }
try {
    Add-Type -AssemblyName System.Runtime.WindowsRuntime
    $asTask = [System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object {
        $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and
        $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' } | Select-Object -First 1
    $null = [Windows.ApplicationModel.Store.Preview.InstallControl.AppInstallManager, Windows.ApplicationModel.Store.Preview, ContentType = WindowsRuntime]
    $null = [Windows.ApplicationModel.Store.Preview.InstallControl.AppInstallItem, Windows.ApplicationModel.Store.Preview, ContentType = WindowsRuntime]
    $mgr = New-Object Windows.ApplicationModel.Store.Preview.InstallControl.AppInstallManager
    $listType = [System.Collections.Generic.IReadOnlyList[Windows.ApplicationModel.Store.Preview.InstallControl.AppInstallItem]]
    $task = $asTask.MakeGenericMethod($listType).Invoke($null, @($mgr.SearchForAllUpdatesAsync()))
    if (-not $task.Wait(300000)) { throw 'Timeout while searching for Store updates.' }
    $items = @($task.Result)
    $res.found = $items.Count

    $finalStates = @('Completed', 'Canceled', 'Error')
    $lastLine = @{}
    $sw = [Diagnostics.Stopwatch]::StartNew()
    while ($items.Count -gt 0 -and $sw.Elapsed.TotalSeconds -lt $TimeoutSeconds) {
        $pending = 0
        foreach ($it in $items) {
            $st = $it.GetCurrentStatus()
            $state = "$($st.InstallState)"
            $line = '  {0}: {1} {2:N0}%' -f $it.PackageFamilyName, $state, $st.PercentComplete
            if ($lastLine[$it.ProductId] -ne $line) { Write-Host $line; $lastLine[$it.ProductId] = $line }
            if ($finalStates -notcontains $state) { $pending++ }
        }
        if ($pending -eq 0) { break }
        Start-Sleep -Seconds 3
    }
    foreach ($it in $items) {
        $state = "$($it.GetCurrentStatus().InstallState)"
        if ($state -eq 'Completed') { $res.completed++ } elseif ($state -eq 'Error') { $res.failed++ }
    }
} catch {
    $res.error = $_.Exception.Message
}
$res | ConvertTo-Json | Set-Content -Path $ResultFile -Encoding UTF8
'@
        $helperPath = "$StateDir\StoreUpdate.ps1"
        $storeResultFile = "$StateDir\StoreResult.json"
        Set-Content -Path $helperPath -Value $storeHelper
        Remove-Item $storeResultFile -Force -ErrorAction SilentlyContinue

        Write-Host $msg.StoreSearching -ForegroundColor Yellow
        Start-Process "powershell.exe" -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$helperPath`" -ResultFile `"$storeResultFile`"" -NoNewWindow -Wait

        $storeRes = if (Test-Path $storeResultFile) { Get-Content $storeResultFile -Raw | ConvertFrom-Json } else { $null }

        if ($storeRes -and -not $storeRes.error) {
            Write-Host ($msg.StoreFound -f $storeRes.found, $storeRes.completed, $storeRes.failed) -ForegroundColor Cyan
        } else {
            # Alternativa: abrir a Store e forçar a verificação via MDM
            $reason = if ($storeRes) { $storeRes.error } else { "no result" }
            Write-Host ($msg.StoreFallback -f $reason) -ForegroundColor Yellow
            Write-Host $msg.Stage2OpenStore -ForegroundColor Yellow
            Start-Process "ms-windows-store://downloadsandupdates"
            Start-Sleep -Seconds 4

            try {
                # UpdateScanMethod é um método de instância: tem de ser chamado sobre o objeto
                Get-CimInstance -Namespace "root\cimv2\mdm\dmmap" -ClassName "MDM_EnterpriseModernAppManagement_AppManagement01" -ErrorAction Stop |
                    Invoke-CimMethod -MethodName "UpdateScanMethod" -ErrorAction Stop | Out-Null
            } catch {}

            Write-Host $msg.Stage2Waiting -ForegroundColor Cyan
            Start-Sleep -Seconds 15

            $timeoutSeconds = 600
            $elapsed = 0
            while ($elapsed -lt $timeoutSeconds) {
                $appInstallerRunning = Get-Process -Name "AppInstaller", "backgroundTaskHost" -ErrorAction SilentlyContinue | Where-Object { $_.CPU -gt 1 }
                $installService = Get-CimInstance -ClassName Win32_Service -Filter "Name='InstallService'" -ErrorAction SilentlyContinue

                $installProc = if ($installService -and $installService.ProcessId -gt 0) {
                    Get-Process -Id $installService.ProcessId -ErrorAction SilentlyContinue
                } else { $null }
                $cpuBefore = if ($installProc) { $installProc.CPU } else { 0 }
                Start-Sleep -Seconds 5
                $elapsed += 5

                $installProcAfter = if ($installService -and $installService.ProcessId -gt 0) {
                    Get-Process -Id $installService.ProcessId -ErrorAction SilentlyContinue
                } else { $null }
                $cpuAfter = if ($installProcAfter) { $installProcAfter.CPU } else { 0 }

                if (($cpuAfter - $cpuBefore) -lt 0.2 -and -not $appInstallerRunning) { break }
            }

            Get-Process -Name "WinStore.App" -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
        }

        if (($storeRes -and $storeRes.completed -gt 0) -or (Test-SnapshotChanged -Before $appxBefore -After (Get-AppxSnapshot))) {
            Set-UpdatedFlag
        }
        Write-Host $msg.Stage2Done -ForegroundColor Green
    } catch {
        Write-Host ($msg.StageError -f $_.Exception.Message) -ForegroundColor Red
    }

    Set-Content -Path $StageFile -Value "3"
    $stage = 3
}

# =========================================================
# ETAPA 3: WINDOWS UPDATE (OBRIGATÓRIAS + OPCIONAIS, SEM PREVIEWS)
# =========================================================
if ($stage -le 3) {
    Write-Host "`n====================================================" -ForegroundColor Cyan
    Write-Host " $($msg.Stage3Desc)" -ForegroundColor Cyan
    Write-Host "====================================================" -ForegroundColor Cyan

    # Desliga "Obter as atualizações mais recentes assim que estiverem disponíveis" (Windows 11),
    # que ativa antecipadamente funcionalidades ainda em pré-visualização.
    try {
        $uxKey = 'HKLM:\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings'
        if (-not (Test-Path $uxKey)) { New-Item -Path $uxKey -Force | Out-Null }
        Set-ItemProperty -Path $uxKey -Name 'IsContinuousInnovationOptedIn' -Value 0 -Type DWord -Force
    } catch {}

    $wuRebootRequired = $false
    $script:WuInstalledCount = 0
    try {
        $wuRebootRequired = Invoke-WindowsUpdateAll
    } catch {
        Write-Host ($msg.WuError -f $_.Exception.Message) -ForegroundColor Red
    }
    if ($script:WuInstalledCount -gt 0) { Set-UpdatedFlag }

    # Com a opção R: reinicia e retoma o Windows Update após o login, até não haver mais nada.
    if ($wuRebootRequired -and $acaoFinal -eq 'R') {
        $rounds = if (Test-Path $WuRoundsFile) { [int](Get-Content $WuRoundsFile) } else { 0 }
        if ($rounds -lt $MaxReiniciosWU) {
            Set-Content -Path $WuRoundsFile -Value ($rounds + 1)
            # O reinício aplica tudo o que já foi instalado; só volta a contar o que vier depois
            Remove-Item -Path $UpdatedFile -Force -ErrorAction SilentlyContinue
            Write-Host "`n$($msg.WuRebootResume)" -ForegroundColor Yellow
            Start-Sleep -Seconds 10
            Restart-Computer -Force
            exit
        }
    }

    Set-Content -Path $StageFile -Value "4"
}

# =========================================================
# CONCLUSÃO E LIMPEZA
# =========================================================
$houveUpdates     = Test-Path $UpdatedFile
$reinicioPendente = Test-RebootPending

Set-AutoResumeTask -Enable $false
Remove-Item -Path $StateDir -Recurse -Force -ErrorAction SilentlyContinue

Write-Host "`n====================================================" -ForegroundColor Green
Write-Host " $($msg.AllDone)" -ForegroundColor Green
Write-Host "====================================================" -ForegroundColor Green

switch ($acaoFinal) {
    'R' {
        # Só reinicia se algo foi atualizado (ou se o Windows tiver um reinício pendente)
        if ($houveUpdates -or $reinicioPendente) {
            Write-Host $msg.Restarting -ForegroundColor Yellow
            Start-Sleep -Seconds 10
            Restart-Computer -Force
        } else {
            Write-Host $msg.NoUpdatesNoBoot -ForegroundColor Green
            Read-Host -Prompt $msg.PressExit
        }
    }
    'E' {
        # Encerra sempre, haja ou não atualizações
        Write-Host $msg.ShuttingDown -ForegroundColor Yellow
        Start-Sleep -Seconds 10
        Stop-Computer -Force
    }
    'S' {
        if ($reinicioPendente) { Write-Host $msg.WuRebootPending -ForegroundColor Yellow }
        Write-Host $msg.FinishedOk -ForegroundColor Green
        Read-Host -Prompt $msg.PressExit
    }
}
