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
        Stage2Desc       = "[2/3] A procurar e instalar atualizações de apps da Microsoft Store..."
        Stage2OpenStore  = "A abrir a Biblioteca da Microsoft Store e a forçar verificação de atualizações..."
        Stage2Waiting    = "A aguardar que a Microsoft Store conclua as transferências e instalações..."
        Stage2Done       = "[OK] Atualizações da Microsoft Store concluídas (ou nenhuma pendente)."
        StoreSearching   = "A pedir à Microsoft Store todas as atualizações de apps disponíveis..."
        StoreActivity    = "Microsoft Store"
        StoreSearchBar   = "A procurar atualizações de apps"
        StoreSearchAgain = "A Store ou o Instalador de Aplicações foram atualizados - nova pesquisa"
        StoreSummaryBar  = "{0} de {1} concluída(s) - {2}"
        StoreQueued      = "Na fila"
        StoreDownloading = "A transferir {0}% - {1:N1} / {2:N1} MB"
        StoreDownloadingNoSize = "A transferir..."
        StoreInstalling  = "A instalar {0} {1}"
        StorePaused      = "Em pausa ({0})"
        StoreNone        = "[OK] A Microsoft Store não tem atualizações pendentes."
        StoreItemUpdated = "  [OK]    {0}: {1} -> {2}"
        StoreItemError   = "  [ERRO {1}] {0}"
        StoreItemStalled = "  [!]     {0}: sem progresso, ignorada"
        StoreItemSame    = "  [=]     {0}: terminou sem mudança de versão"
        StoreFallback    = "[!] Não foi possível usar o método direto da Store ({0}). A usar a app da Microsoft Store como alternativa..."
        StageError       = "[ERRO] Esta etapa falhou, a continuar com a seguinte: {0}"
        KeepAwakeOn      = "[OK] Enquanto o script corre, o computador não entra em suspensão nem bloqueia o ecrã."
        KeepAwakePolicy  = "[OK] Enquanto o script corre, o computador não entra em suspensão. O bloqueio do ecrã é imposto por política da organização ({0}) e mantém-se ativo; as atualizações continuam mesmo com o ecrã bloqueado."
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
        WuInstalling     = "A instalar {0} atualização(ões)..."
        WuActivity       = "Windows Update"
        WuSearchBar      = "A procurar atualizações {0} {1}"
        WuDownloadBar    = "A transferir: {0}% (atualização {1} de {2}) - {3}"
        WuInstallBar     = "A instalar: {0}% (atualização {1} de {2}) - {3}"
        WuItemDownload   = "A transferir {0}% - {1:N1} / {2:N1} MB"
        WuItemPreparing  = "A preparar {0}"
        WuItemInstall    = "A instalar {0}% {1}"
        WuNoProgress     = "[!] As barras de progresso do Windows Update não estão disponíveis neste sistema; a continuar sem elas."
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
        Stage2Desc       = "[2/3] Checking and installing Microsoft Store app updates..."
        Stage2OpenStore  = "Opening Microsoft Store Library and forcing update scan..."
        Stage2Waiting    = "Waiting for Microsoft Store to finish downloads and installations..."
        Stage2Done       = "[OK] Microsoft Store updates finished (or none pending)."
        StoreSearching   = "Asking Microsoft Store for all available app updates..."
        StoreActivity    = "Microsoft Store"
        StoreSearchBar   = "Searching for app updates"
        StoreSearchAgain = "Store or App Installer was updated - searching again"
        StoreSummaryBar  = "{0} of {1} finished - {2}"
        StoreQueued      = "Queued"
        StoreDownloading = "Downloading {0}% - {1:N1} / {2:N1} MB"
        StoreDownloadingNoSize = "Downloading..."
        StoreInstalling  = "Installing {0} {1}"
        StorePaused      = "Paused ({0})"
        StoreNone        = "[OK] Microsoft Store has no pending updates."
        StoreItemUpdated = "  [OK]    {0}: {1} -> {2}"
        StoreItemError   = "  [ERROR {1}] {0}"
        StoreItemStalled = "  [!]     {0}: no progress, skipped"
        StoreItemSame    = "  [=]     {0}: finished without a version change"
        StoreFallback    = "[!] Direct Store method unavailable ({0}). Falling back to the Microsoft Store app..."
        StageError       = "[ERROR] This stage failed, continuing with the next one: {0}"
        KeepAwakeOn      = "[OK] While the script runs, the computer will not sleep or lock the screen."
        KeepAwakePolicy  = "[OK] While the script runs, the computer will not sleep. Screen lock is enforced by organization policy ({0}) and stays active; updates keep running while the screen is locked."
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
        WuInstalling     = "Installing {0} update(s)..."
        WuActivity       = "Windows Update"
        WuSearchBar      = "Searching for updates {0} {1}"
        WuDownloadBar    = "Downloading: {0}% (update {1} of {2}) - {3}"
        WuInstallBar     = "Installing: {0}% (update {1} of {2}) - {3}"
        WuItemDownload   = "Downloading {0}% - {1:N1} / {2:N1} MB"
        WuItemPreparing  = "Preparing {0}"
        WuItemInstall    = "Installing {0}% {1}"
        WuNoProgress     = "[!] Windows Update progress bars are not available on this system; continuing without them."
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
# MANTER O COMPUTADOR ACORDADO (SEM SUSPENSÃO NEM BLOQUEIO DO ECRÃ)
# =========================================================
# Processo auxiliar escondido que:
#  - pede ao Windows para não suspender nem desligar o ecrã (SetThreadExecutionState);
#  - a cada 50 s simula um movimento de rato de 0 píxeis, que reinicia o contador de inatividade
#    (é isso que evita o bloqueio do ecrã e a proteção de ecrã, que o pedido anterior não trava).
# Não altera nenhuma definição do Windows e termina sozinho quando este script termina.
#
# Se o bloqueio do ecrã for imposto por política da organização (GPO ou Intune/MDM), essa regra é
# respeitada: o script só impede a suspensão do sistema e deixa o ecrã desligar e bloquear normalmente.

# Devolve uma descrição das políticas de bloqueio encontradas, ou $null se não houver nenhuma.
function Get-LockPolicy {
    function Get-RegValue([string]$Path, [string]$Name) {
        try { (Get-ItemProperty -Path $Path -Name $Name -ErrorAction Stop).$Name } catch { $null }
    }
    $found = @()

    # GPO: "Início de sessão interativo: limite de inatividade do computador"
    $v = Get-RegValue 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System' 'InactivityTimeoutSecs'
    if ($v -and [int]$v -gt 0) { $found += "GPO InactivityTimeoutSecs=$v" }

    # GPO: proteção de ecrã com palavra-passe obrigatória
    foreach ($root in 'HKCU:', 'HKLM:') {
        $v = Get-RegValue "$root\Software\Policies\Microsoft\Windows\Control Panel\Desktop" 'ScreenSaverIsSecure'
        if ("$v" -eq '1') { $found += 'GPO ScreenSaverIsSecure' }
    }

    # Intune/MDM: bloqueio após inatividade
    $v = Get-RegValue 'HKLM:\SOFTWARE\Microsoft\PolicyManager\current\device\DeviceLock' 'MaxInactivityTimeDeviceLock'
    if ($v -and [int]$v -gt 0) { $found += "MDM MaxInactivityTimeDeviceLock=$v" }

    if ($found.Count -gt 0) { return (($found | Select-Object -Unique) -join ', ') }
    return $null
}

function Start-KeepAwake {
    $keepAwakeScript = @'
param([int]$ParentPid, [switch]$SystemOnly)
Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public static class KeepAwake {
    [DllImport("kernel32.dll")] public static extern uint SetThreadExecutionState(uint esFlags);
    [StructLayout(LayoutKind.Sequential)]
    struct MOUSEINPUT { public int dx; public int dy; public uint mouseData; public uint dwFlags; public uint time; public IntPtr dwExtraInfo; }
    [StructLayout(LayoutKind.Sequential)]
    struct INPUT { public uint type; public MOUSEINPUT mi; }
    [DllImport("user32.dll", SetLastError = true)] static extern uint SendInput(uint nInputs, INPUT[] inputs, int cbSize);
    public static void Nudge() {
        var inputs = new INPUT[1];
        inputs[0].type = 0;               // INPUT_MOUSE
        inputs[0].mi.dwFlags = 0x0001;    // MOUSEEVENTF_MOVE, deslocamento 0,0
        SendInput(1, inputs, Marshal.SizeOf(typeof(INPUT)));
    }
}
"@
# Normal:   ES_CONTINUOUS | ES_SYSTEM_REQUIRED | ES_DISPLAY_REQUIRED + atividade simulada
# Política: ES_CONTINUOUS | ES_SYSTEM_REQUIRED (o ecrã pode desligar e bloquear)
$flags = if ($SystemOnly) { [uint32]2147483649 } else { [uint32]2147483651 }
while (Get-Process -Id $ParentPid -ErrorAction SilentlyContinue) {
    $null = [KeepAwake]::SetThreadExecutionState($flags)
    if (-not $SystemOnly) { try { [KeepAwake]::Nudge() } catch {} }
    Start-Sleep -Seconds 50
}
$null = [KeepAwake]::SetThreadExecutionState([uint32]2147483648)   # ES_CONTINUOUS: repõe o normal
'@
    try {
        $path = "$StateDir\KeepAwake.ps1"
        Set-Content -Path $path -Value $keepAwakeScript -Encoding utf8BOM
        $lockPolicy = Get-LockPolicy
        $extra = if ($lockPolicy) { ' -SystemOnly' } else { '' }
        $script:KeepAwakeProc = Start-Process "powershell.exe" -WindowStyle Hidden -PassThru `
            -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$path`" -ParentPid $PID$extra"
        if ($lockPolicy) { Write-Host ($msg.KeepAwakePolicy -f $lockPolicy) -ForegroundColor DarkGray }
        else             { Write-Host $msg.KeepAwakeOn -ForegroundColor DarkGray }
    } catch {}
}

function Stop-KeepAwake {
    if ($script:KeepAwakeProc -and -not $script:KeepAwakeProc.HasExited) {
        Stop-Process -Id $script:KeepAwakeProc.Id -Force -ErrorAction SilentlyContinue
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

# Versão instalada de cada app Appx: PackageFamilyName -> Version
function Get-AppxVersions {
    $map = @{}
    try {
        foreach ($line in @(powershell.exe -NoProfile -NonInteractive -Command 'Get-AppxPackage | ForEach-Object { $_.PackageFamilyName + "|" + $_.Version }')) {
            $parts = "$line" -split '\|', 2
            if ($parts.Count -eq 2) { $map[$parts[0]] = $parts[1] }
        }
    } catch {}
    return $map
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

# Objetos de retorno para as chamadas assíncronas do Windows Update (validados com o test-update.ps1).
# Não fazem nada: o progresso é lido por consulta (GetProgress), o que evita problemas de threads.
$WuaCallbackSource = @'
using System;
using System.Runtime.InteropServices;
using System.Threading;

namespace WuaCb
{
    [ComImport, Guid("88AEE058-D4B0-4725-A2F1-814A67AE964C"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    public interface ISearchCompletedCallback
    { void Invoke([MarshalAs(UnmanagedType.IUnknown)] object job, [MarshalAs(UnmanagedType.IUnknown)] object args); }

    [ComImport, Guid("8C3F1CDD-6173-4591-AEBD-A56A53CA77C1"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    public interface IDownloadProgressChangedCallback
    { void Invoke([MarshalAs(UnmanagedType.IUnknown)] object job, [MarshalAs(UnmanagedType.IUnknown)] object args); }

    [ComImport, Guid("77254866-9F5B-4C8E-B9E2-C77A8530D64B"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    public interface IDownloadCompletedCallback
    { void Invoke([MarshalAs(UnmanagedType.IUnknown)] object job, [MarshalAs(UnmanagedType.IUnknown)] object args); }

    [ComImport, Guid("E01402D5-F8DA-43BA-A012-38894BD048F1"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    public interface IInstallationProgressChangedCallback
    { void Invoke([MarshalAs(UnmanagedType.IUnknown)] object job, [MarshalAs(UnmanagedType.IUnknown)] object args); }

    [ComImport, Guid("45F4F6F3-D602-4F98-9A8A-3EFA152AD2D3"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    public interface IInstallationCompletedCallback
    { void Invoke([MarshalAs(UnmanagedType.IUnknown)] object job, [MarshalAs(UnmanagedType.IUnknown)] object args); }

    [ComVisible(true), ClassInterface(ClassInterfaceType.None)]
    public class Callback : ISearchCompletedCallback, IDownloadProgressChangedCallback, IDownloadCompletedCallback,
                            IInstallationProgressChangedCallback, IInstallationCompletedCallback
    {
        public int Calls;
        void ISearchCompletedCallback.Invoke(object j, object a)             { Interlocked.Increment(ref Calls); }
        void IDownloadProgressChangedCallback.Invoke(object j, object a)     { Interlocked.Increment(ref Calls); }
        void IDownloadCompletedCallback.Invoke(object j, object a)           { Interlocked.Increment(ref Calls); }
        void IInstallationProgressChangedCallback.Invoke(object j, object a) { Interlocked.Increment(ref Calls); }
        void IInstallationCompletedCallback.Invoke(object j, object a)       { Interlocked.Increment(ref Calls); }
    }
}
'@

$script:WuAsync = $false
try {
    if (-not ('WuaCb.Callback' -as [type])) { Add-Type -TypeDefinition $WuaCallbackSource }
    $script:WuAsync = $true
} catch {}

$Spinner = '|', '/', '-', '\'

function Format-Elapsed([TimeSpan]$ts) {
    if ($ts.TotalHours -ge 1) { return '{0:hh\:mm\:ss}' -f $ts } else { return '{0:mm\:ss}' -f $ts }
}

# Pesquisa com indicador de atividade (a pesquisa não tem percentagem)
function Invoke-WuSearch($searcher, [string]$criteria) {
    if (-not $script:WuAsync) { return $searcher.Search($criteria) }
    $cb  = [WuaCb.Callback]::new()
    $job = $searcher.BeginSearch($criteria, $cb, 'search')
    $sw  = [Diagnostics.Stopwatch]::StartNew(); $tick = 0
    while (-not $job.IsCompleted) {
        Write-Progress -Id 30 -Activity $msg.WuActivity `
            -Status ($msg.WuSearchBar -f $Spinner[$tick++ % 4], (Format-Elapsed $sw.Elapsed)) -PercentComplete 0
        Start-Sleep -Milliseconds 500
    }
    Write-Progress -Id 30 -Activity $msg.WuActivity -Completed
    return $searcher.EndSearch($job)
}

# Transferência com barra geral + barra da atualização em curso. Devolve o IDownloadResult.
function Invoke-WuDownload($session, $updates) {
    $downloader = $session.CreateUpdateDownloader()
    $downloader.Updates = $updates
    if (-not $script:WuAsync) { return $downloader.Download() }

    $cb  = [WuaCb.Callback]::new()
    $job = $downloader.BeginDownload($cb, $cb, 'download')
    $sw  = [Diagnostics.Stopwatch]::StartNew(); $tick = 0
    while (-not $job.IsCompleted) {
        $p = $job.GetProgress()
        $idx = [math]::Max(0, [math]::Min([int]$p.CurrentUpdateIndex, $updates.Count - 1))
        Write-Progress -Id 30 -Activity $msg.WuActivity `
            -Status ($msg.WuDownloadBar -f $p.PercentComplete, ($idx + 1), $updates.Count, (Format-Elapsed $sw.Elapsed)) `
            -PercentComplete ([math]::Min(100, [int]$p.PercentComplete))

        $done  = [double]$p.CurrentUpdateBytesDownloaded
        $total = [double]$p.CurrentUpdateBytesToDownload
        $status = if ($total -gt 0) {
            $msg.WuItemDownload -f [int](100 * $done / $total), ($done / 1MB), ($total / 1MB)
        } else { $msg.WuItemPreparing -f $Spinner[$tick % 4] }
        $itemPct = if ($total -gt 0) { [math]::Min(100, [int](100 * $done / $total)) } else { 0 }
        Write-Progress -Id 31 -ParentId 30 -Activity $updates.Item($idx).Title -Status $status -PercentComplete $itemPct
        $tick++
        Start-Sleep -Milliseconds 500
    }
    Write-Progress -Id 31 -Activity ' ' -Completed
    Write-Progress -Id 30 -Activity $msg.WuActivity -Completed
    return $downloader.EndDownload($job)
}

# Instalação com barra geral + barra da atualização em curso. Devolve o IInstallationResult.
function Invoke-WuInstall($session, $updates) {
    $installer = $session.CreateUpdateInstaller()
    $installer.ForceQuiet = $true
    $installer.Updates = $updates
    if (-not $script:WuAsync) { return $installer.Install() }

    while ($installer.IsBusy) { Start-Sleep -Seconds 2 }   # outra instalação em curso no sistema
    $cb  = [WuaCb.Callback]::new()
    $job = $installer.BeginInstall($cb, $cb, 'install')
    $sw  = [Diagnostics.Stopwatch]::StartNew(); $tick = 0
    while (-not $job.IsCompleted) {
        $p = $job.GetProgress()
        $idx = [math]::Max(0, [math]::Min([int]$p.CurrentUpdateIndex, $updates.Count - 1))
        Write-Progress -Id 30 -Activity $msg.WuActivity `
            -Status ($msg.WuInstallBar -f $p.PercentComplete, ($idx + 1), $updates.Count, (Format-Elapsed $sw.Elapsed)) `
            -PercentComplete ([math]::Min(100, [int]$p.PercentComplete))
        Write-Progress -Id 31 -ParentId 30 -Activity $updates.Item($idx).Title `
            -Status ($msg.WuItemInstall -f $p.CurrentUpdatePercentComplete, $Spinner[$tick++ % 4]) `
            -PercentComplete ([math]::Min(100, [int]$p.CurrentUpdatePercentComplete))
        Start-Sleep -Milliseconds 500
    }
    Write-Progress -Id 31 -Activity ' ' -Completed
    Write-Progress -Id 30 -Activity $msg.WuActivity -Completed
    return $installer.EndInstall($job)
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
    if (-not $script:WuAsync) { Write-Host $msg.WuNoProgress -ForegroundColor Yellow }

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
            $result = Invoke-WuSearch $searcher $criteria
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

        # Transferência (todas as que ainda não estão transferidas, com barra)
        $toDownload = New-Object -ComObject Microsoft.Update.UpdateColl
        foreach ($u in $toInstall) { if (-not $u.IsDownloaded) { $null = $toDownload.Add($u) } }
        if ($toDownload.Count -gt 0) {
            try {
                $dres = Invoke-WuDownload $session $toDownload
                for ($i = 0; $i -lt $toDownload.Count; $i++) {
                    $r = $dres.GetUpdateResult($i)
                    if ($r.ResultCode -notin 2, 3) {
                        Write-Host ($msg.WuResultFail -f $toDownload.Item($i).Title, $r.HResult) -ForegroundColor Red
                    }
                }
            } catch {
                Write-Host ($msg.WuError -f $_.Exception.Message) -ForegroundColor Red
            }
        }

        # Instalação (só as que ficaram transferidas, com barra)
        $ready = New-Object -ComObject Microsoft.Update.UpdateColl
        foreach ($u in $toInstall) { if ($u.IsDownloaded) { $null = $ready.Add($u) } }
        if ($ready.Count -eq 0) { break }

        Write-Host ($msg.WuInstalling -f $ready.Count) -ForegroundColor Cyan
        $installResult = Invoke-WuInstall $session $ready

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
Start-KeepAwake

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
# ETAPA 2: MICROSOFT STORE (PROCURAR E ATUALIZAR APPS, COM BARRAS)
# =========================================================
if ($stage -le 2) {
    Write-Host "`n====================================================" -ForegroundColor Cyan
    Write-Host " $($msg.Stage2Desc)" -ForegroundColor Cyan
    Write-Host "====================================================" -ForegroundColor Cyan

    try {
        $appxBefore   = Get-AppxSnapshot
        $appxVerBefore = Get-AppxVersions
        Start-Service -Name "InstallService" -ErrorAction SilentlyContinue

        # Processo auxiliar no Windows PowerShell 5.1 (único com acesso à API da Store).
        # Não desenha nada: escreve o estado de cada app num ficheiro JSON, e é este script
        # (PowerShell 7) que desenha as barras, para ficarem todas com o mesmo aspeto.
        $storeHelper = @'
param([string]$StatusFile, [int]$MonitorTimeoutSeconds = 2700, [int]$StallSeconds = 600)
$ErrorActionPreference = 'Stop'
$status  = @{ phase = 'init'; pass = 0; error = $null; done = $false; items = @() }
$records = New-Object System.Collections.ArrayList

function Save-Status {
    $status.items = @($records | ForEach-Object { New-Object PSObject -Property $_ })
    try { [IO.File]::WriteAllText($StatusFile, ($status | ConvertTo-Json -Depth 4 -Compress)) } catch {}
}

try {
    Add-Type -TypeDefinition @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public static class IndirectString {
    [DllImport("shlwapi.dll", CharSet = CharSet.Unicode)]
    static extern int SHLoadIndirectString(string src, StringBuilder outBuf, int cchOut, IntPtr reserved);
    public static string Load(string source) {
        var sb = new StringBuilder(1024);
        return SHLoadIndirectString(source, sb, sb.Capacity, IntPtr.Zero) == 0 ? sb.ToString() : null;
    }
}
"@
} catch {}

$pkgCache = @{}
function Get-FriendlyName([string]$pfn) {
    $fallback = $pfn.Split('_')[0]
    try {
        if ($pkgCache.Count -eq 0) { foreach ($p in Get-AppxPackage) { $pkgCache[$p.PackageFamilyName] = $p } }
        $pkg = $pkgCache[$pfn]
        if (-not $pkg) { return $fallback }
        $m  = Get-AppxPackageManifest -Package $pkg.PackageFullName
        $dn = [string]$m.Package.Properties.DisplayName
        if (-not $dn) { return $fallback }
        if ($dn -notlike 'ms-resource:*') { return $dn }
        $res = $dn.Substring(12)
        if     ($res.StartsWith('//')) { $uri = "ms-resource:$res" }
        elseif ($res.StartsWith('/'))  { $uri = "ms-resource://$($pkg.Name)$res" }
        elseif ($res.Contains('/'))    { $uri = "ms-resource://$($pkg.Name)/$res" }
        else                           { $uri = "ms-resource://$($pkg.Name)/resources/$res" }
        $n = [IndirectString]::Load("@{$($pkg.PackageFullName)?$uri}")
        if ($n) { return $n } else { return $fallback }
    } catch { return $fallback }
}

try {
    Add-Type -AssemblyName System.Runtime.WindowsRuntime
    $asTask = [System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object {
        $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and
        $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' } | Select-Object -First 1
    $null = [Windows.ApplicationModel.Store.Preview.InstallControl.AppInstallManager, Windows.ApplicationModel.Store.Preview, ContentType = WindowsRuntime]
    $null = [Windows.ApplicationModel.Store.Preview.InstallControl.AppInstallItem, Windows.ApplicationModel.Store.Preview, ContentType = WindowsRuntime]
    $mgr = New-Object Windows.ApplicationModel.Store.Preview.InstallControl.AppInstallManager
    $listType = [System.Collections.Generic.IReadOnlyList[Windows.ApplicationModel.Store.Preview.InstallControl.AppInstallItem]]

    # Até 3 pesquisas: repete se a própria Store ou o Instalador de Aplicações forem atualizados
    for ($pass = 1; $pass -le 3; $pass++) {
        $status.pass = $pass; $status.phase = 'search'; Save-Status
        $task = $asTask.MakeGenericMethod($listType).Invoke($null, @($mgr.SearchForAllUpdatesAsync()))
        if (-not $task.Wait(300000)) { throw 'Timeout while searching for Store updates.' }
        $found = @($task.Result)
        if ($found.Count -eq 0) { break }

        $pkgCache.Clear()
        $tracked = @{}
        foreach ($it in $found) {
            $pfn = $it.PackageFamilyName
            if ($tracked.ContainsKey($pfn)) { continue }
            $rec = @{ pfn = $pfn; name = (Get-FriendlyName $pfn); pass = $pass; state = 'Pending'
                      bytes = 0; total = 0; error = ''; finished = $false; seen = $false }
            $tracked[$pfn] = @{ rec = $rec; item = $it; sig = '' }
            $null = $records.Add($rec)
        }

        $status.phase = 'monitor'; Save-Status
        $start = [DateTime]::UtcNow
        $lastChange = [DateTime]::UtcNow

        while ($true) {
            # A fila da Store: uma app que sai da fila terminou
            $queue = @{}
            try { foreach ($q in @($mgr.AppInstallItems)) { $queue[$q.PackageFamilyName] = $q } } catch {}

            $active = 0
            foreach ($e in $tracked.Values) {
                $rec = $e.rec
                if ($rec.finished) { continue }
                $q = $queue[$rec.pfn]
                if ($q) { $rec.seen = $true }
                elseif ($rec.seen -or ([DateTime]::UtcNow - $start).TotalSeconds -gt 60) {
                    $rec.finished = $true
                    $rec.state = $(if ($rec.seen) { 'Left' } else { 'NotQueued' })
                    $lastChange = [DateTime]::UtcNow
                    continue
                }
                $src = if ($q) { $q } else { $e.item }
                try {
                    $st = $src.GetCurrentStatus()
                    $rec.state = "$($st.InstallState)"
                    $b = [double]$st.BytesDownloaded
                    $t = [double]$st.DownloadSizeInBytes
                    if ($t -gt 1) { $rec.bytes = $b; $rec.total = $t }   # fora da transferência a Store devolve 0 de 1
                    if ($st.ErrorCode) { $rec.error = '0x{0:X8}' -f $st.ErrorCode.HResult }
                } catch {}

                if ($rec.state -eq 'Completed' -or $rec.state -eq 'Canceled' -or $rec.state -eq 'Error') {
                    $rec.finished = $true; $lastChange = [DateTime]::UtcNow; continue
                }
                $sig = "$($rec.state)|$($rec.bytes)"
                if ($sig -ne $e.sig) { $e.sig = $sig; $lastChange = [DateTime]::UtcNow }
                $active++
            }
            Save-Status
            if ($active -eq 0) { break }

            # Nenhuma app mexeu durante muito tempo, ou excedeu o tempo total: desiste das restantes
            $stalled = ([DateTime]::UtcNow - $lastChange).TotalSeconds -gt $StallSeconds
            $timeout = ([DateTime]::UtcNow - $start).TotalSeconds -gt $MonitorTimeoutSeconds
            if ($stalled -or $timeout) {
                foreach ($e in $tracked.Values) {
                    if (-not $e.rec.finished) { $e.rec.finished = $true; $e.rec.state = 'Stalled' }
                }
                Save-Status
                break
            }
            Start-Sleep -Milliseconds 800
        }

        $again = @($tracked.Keys | Where-Object { $_ -like 'Microsoft.WindowsStore_*' -or $_ -like 'Microsoft.DesktopAppInstaller_*' })
        if ($again.Count -eq 0) { break }
    }
} catch {
    $status.error = $_.Exception.Message
}
$status.phase = 'done'; $status.done = $true; Save-Status
'@
        $helperPath = "$StateDir\StoreUpdate.ps1"
        $statusFile = "$StateDir\StoreStatus.json"
        Set-Content -Path $helperPath -Value $storeHelper -Encoding utf8BOM
        Remove-Item $statusFile -Force -ErrorAction SilentlyContinue

        $proc = Start-Process "powershell.exe" -WindowStyle Hidden -PassThru `
            -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$helperPath`" -StatusFile `"$statusFile`""

        # ---- Barras de progresso ----
        $storeStatus = $null
        $barIds = @{}; $nextBarId = 50; $closedBars = @{}; $installStart = @{}
        $sw = [Diagnostics.Stopwatch]::StartNew(); $tick = 0

        while ($true) {
            $exited = $proc.HasExited
            try {
                $s = Get-Content $statusFile -Raw -ErrorAction Stop | ConvertFrom-Json
                if ($s) { $storeStatus = $s }
            } catch {}   # ficheiro a meio de ser escrito: usa o estado anterior
            $tick++

            if (-not $storeStatus -or $storeStatus.phase -in 'init', 'search') {
                $label = if ($storeStatus -and $storeStatus.pass -gt 1) { $msg.StoreSearchAgain } else { $msg.StoreSearchBar }
                Write-Progress -Id 20 -Activity $msg.StoreActivity -PercentComplete 0 `
                    -Status ("{0} {1} {2}" -f $label, $Spinner[$tick % 4], (Format-Elapsed $sw.Elapsed))
            } else {
                $items = @($storeStatus.items)
                $fin = @($items | Where-Object { $_.finished }).Count
                Write-Progress -Id 20 -Activity $msg.StoreActivity `
                    -Status ($msg.StoreSummaryBar -f $fin, $items.Count, (Format-Elapsed $sw.Elapsed)) `
                    -PercentComplete ([int](100 * $fin / [math]::Max(1, $items.Count)))

                foreach ($it in $items) {
                    $key = "$($it.pass)|$($it.pfn)"
                    if (-not $barIds.ContainsKey($key)) { $barIds[$key] = $nextBarId++ }
                    $id = $barIds[$key]

                    if ($it.finished) {
                        if (-not $closedBars[$key]) { Write-Progress -Id $id -ParentId 20 -Activity $it.name -Completed; $closedBars[$key] = $true }
                        continue
                    }
                    $pct = 0
                    switch -Regex ($it.state) {
                        '^Downloading$' {
                            if ($it.total -gt 1) {
                                $pct = [int](100 * $it.bytes / $it.total)
                                $st  = $msg.StoreDownloading -f $pct, ($it.bytes / 1MB), ($it.total / 1MB)
                            } else { $st = $msg.StoreDownloadingNoSize }
                        }
                        '^(Installing|RestoringData)$' {
                            if (-not $installStart[$key]) { $installStart[$key] = [DateTime]::Now }
                            $pct = 100
                            $st  = $msg.StoreInstalling -f $Spinner[$tick % 4], (Format-Elapsed ([DateTime]::Now - $installStart[$key]))
                        }
                        '^Paused' { $st = $msg.StorePaused -f $it.state }
                        default   { $st = $msg.StoreQueued }
                    }
                    Write-Progress -Id $id -ParentId 20 -Activity $it.name -Status $st -PercentComplete ([math]::Min(100, [math]::Max(0, $pct)))
                }
            }

            if ($exited) { break }
            if ($sw.Elapsed.TotalMinutes -gt 60) { Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue; break }
            Start-Sleep -Milliseconds 700
        }
        foreach ($id in $barIds.Values) { Write-Progress -Id $id -Activity ' ' -Completed }
        Write-Progress -Id 20 -Activity $msg.StoreActivity -Completed

        if ($storeStatus -and $storeStatus.done -and -not $storeStatus.error) {
            # ---- Resumo: compara a versão instalada antes e depois ----
            $items = @($storeStatus.items)
            if ($items.Count -eq 0) {
                Write-Host $msg.StoreNone -ForegroundColor Green
            } else {
                $appxVerAfter = Get-AppxVersions
                $byPfn = [ordered]@{}
                foreach ($it in $items) { $byPfn[$it.pfn] = $it }
                foreach ($it in $byPfn.Values) {
                    $vb = $appxVerBefore[$it.pfn]; $va = $appxVerAfter[$it.pfn]
                    if ($va -and $vb -and $va -ne $vb) {
                        Write-Host ($msg.StoreItemUpdated -f $it.name, $vb, $va) -ForegroundColor Green
                    } elseif ($it.state -eq 'Error') {
                        Write-Host ($msg.StoreItemError -f $it.name, $it.error) -ForegroundColor Red
                    } elseif ($it.state -eq 'Stalled') {
                        Write-Host ($msg.StoreItemStalled -f $it.name) -ForegroundColor Yellow
                    } else {
                        Write-Host ($msg.StoreItemSame -f $it.name) -ForegroundColor DarkGray
                    }
                }
            }
        } else {
            # Alternativa: abrir a Store e forçar a verificação via MDM
            $reason = if ($storeStatus -and $storeStatus.error) { $storeStatus.error } else { "no result" }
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
                Write-Progress -Id 20 -Activity $msg.StoreActivity -PercentComplete 0 `
                    -Status ("{0} {1} {2}" -f $msg.Stage2Waiting, $Spinner[[int]($elapsed / 5) % 4], (Format-Elapsed ([TimeSpan]::FromSeconds($elapsed))))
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
            Write-Progress -Id 20 -Activity $msg.StoreActivity -Completed

            Get-Process -Name "WinStore.App" -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
        }

        if (Test-SnapshotChanged -Before $appxBefore -After (Get-AppxSnapshot)) { Set-UpdatedFlag }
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

Stop-KeepAwake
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
