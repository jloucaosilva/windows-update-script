<#
.SYNOPSIS
    Script unificado de atualizações (Winget, Microsoft Store e Windows Update) com Multi-idioma (PT/EN).
    Inclui autoverificação de ExecutionPolicy, Winget, instalação automática do PS7 via GitHub
    e retoma automática sem UAC caso o Terminal ou PowerShell sejam fechados a meio.
#>

$ErrorActionPreference = "Stop"

# =========================================================
# 0. DETEÇÃO DE IDIOMA DO SISTEMA (PT ou EN)
# =========================================================
$sysLang = (Get-Culture).TwoLetterISOLanguageName
$isPT = ($sysLang -eq 'pt')

$msg = if ($isPT) {
    @{
        PolicyBlock      = "[!] A política de execução atual (%s) pode bloquear scripts."
        PolicyErrorTitle = "ERRO: EXECUÇÃO DE SCRIPTS BLOQUEADA NO SISTEMA"
        PolicyErrorDesc  = "O Windows impediu a alteração automática da política de scripts."
        PolicySteps      = "Siga estes passos para autorizar:`n1. Abra o menu Iniciar, escreva 'PowerShell', clique com o botão direito e escolha 'Executar como Administrador'.`n2. Cole e execute o seguinte comando:"
        PressEnter       = "Pressione Enter para sair"
        PsNotFndTitle    = "POWERSHELL 7 NÃO ENCONTRADO"
        PsDownloading    = "A obter a versão estável mais recente diretamente do GitHub oficial..."
        PsDownloadingAs  = "A descarregar %s..."
        PsInstalling     = "A instalar o PowerShell 7 (poderá surgir um pedido de Administrador)..."
        PsSuccess        = "[OK] PowerShell 7 instalado com sucesso!"
        PsErrorGitHub    = "Falha ao instalar o PowerShell 7 automaticamente: %s"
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
        Stage3Desc       = "[3/3] A procurar e instalar Windows Updates..."
        Stage3Install    = "A instalar módulo PSWindowsUpdate pela primeira vez..."
        AllDone          = "Todas as atualizações foram concluídas!"
        Restarting       = "A reiniciar o computador dentro de 10 segundos..."
        ShuttingDown     = "A encerrar o computador dentro de 10 segundos..."
        FinishedOk       = "Operação concluída. O computador permanecerá ligado."
        PressExit        = "Pressione Enter para fechar"
    }
} else {
    @{
        PolicyBlock      = "[!] The current execution policy (%s) may block scripts."
        PolicyErrorTitle = "ERROR: SCRIPT EXECUTION BLOCKED ON SYSTEM"
        PolicyErrorDesc  = "Windows prevented the automatic change of the script execution policy."
        PolicySteps      = "Follow these steps to authorize:`n1. Open the Start menu, type 'PowerShell', right-click and choose 'Run as Administrator'.`n2. Paste and run the following command:"
        PressEnter       = "Press Enter to exit"
        PsNotFndTitle    = "POWERSHELL 7 NOT FOUND"
        PsDownloading    = "Fetching the latest stable version directly from official GitHub..."
        PsDownloadingAs  = "Downloading %s..."
        PsInstalling     = "Installing PowerShell 7 (an Administrator prompt may appear)..."
        PsSuccess        = "[OK] PowerShell 7 installed successfully!"
        PsErrorGitHub    = "Failed to automatically install PowerShell 7: %s"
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
        Stage3Desc       = "[3/3] Checking and installing Windows Updates..."
        Stage3Install    = "Installing PSWindowsUpdate module for the first time..."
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
        Write-Host ($isPT ? "[OK] Política alterada automaticamente para 'RemoteSigned' (CurrentUser)." : "[OK] Policy automatically changed to 'RemoteSigned' (CurrentUser).") -ForegroundColor Green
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
    winget source update --disable-interactivity --accept-source-agreements | Out-Null
} catch {}

# =========================================================
# 5. GESTÃO DE ESTADO E RETOMA SEM UAC (SCHEDULED TASK)
# =========================================================
$StateDir   = "$env:ProgramData\AutoUpdateScript"
$ChoiceFile = "$StateDir\Choice.txt"
$StageFile  = "$StateDir\Stage.txt"
$TaskName   = "AutoUpdateScript_Resume"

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
Set-AutoResumeTask -Enable $true

# =========================================================
# ETAPA 1: WINGET UPDATE + UPGRADE
# =========================================================
if ($stage -le 1) {
    Write-Host "`n====================================================" -ForegroundColor Cyan
    Write-Host " $($msg.Stage1Desc)" -ForegroundColor Cyan
    Write-Host "====================================================" -ForegroundColor Cyan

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

    winget source update --disable-interactivity --accept-source-agreements
    
    winget upgrade --all `
        --include-unknown `
        --disable-interactivity `
        --accept-source-agreements `
        --accept-package-agreements `
        --silent

    if ($watcherProc -and -not $watcherProc.HasExited) {
        Stop-Process -Id $watcherProc.Id -Force -ErrorAction SilentlyContinue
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
    Write-Host $msg.Stage2OpenStore -ForegroundColor Yellow

    # 1. Garante que o serviço de instalação da Store está ativo
    Start-Service -Name "InstallService" -ErrorAction SilentlyContinue

    # 2. Abre a Microsoft Store diretamente na página de Transferências e Atualizações
    Start-Process "ms-windows-store://downloadsandupdates"
    Start-Sleep -Seconds 4

    # 3. Dispara o motor nativo da Store para procurar e instalar todas as atualizações de apps UWP/Store
    try {
        $session = New-CimSession
        $params = New-Object Microsoft.Management.Infrastructure.CimMethodParametersCollection
        Invoke-CimMethod -CimSession $session -Namespace "root\cimv2\mdm\dmmap" -ClassName "MDM_EnterpriseModernAppManagement_AppManagement01" -MethodName "UpdateScanMethod" -Arguments $params -ErrorAction Stop | Out-Null
    } catch {}

    # 4. Monitoriza os processos de instalação da Store (svchost do InstallService / AppInstaller / Store)
    Write-Host $msg.Stage2Waiting -ForegroundColor Cyan
    Start-Sleep -Seconds 15 # Tempo inicial para a Store pesquisar no servidor

    $timeoutSeconds = 600 # Máximo de 10 minutos de espera para evitar bloqueios infinitos
    $elapsed = 0

    while ($elapsed -lt $timeoutSeconds) {
        # Verifica se existem instaladores de pacotes UWP ou processos ativos de transferência da Store
        $appInstallerRunning = Get-Process -Name "AppInstaller", "backgroundTaskHost" -ErrorAction SilentlyContinue | Where-Object { $_.CPU -gt 1 }
        $installService = Get-CimInstance -ClassName Win32_Service -Filter "Name='InstallService'" -ErrorAction SilentlyContinue
        
        # Verifica atividade de rede/CPU do serviço InstallService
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

        # Se o serviço da Store não teve atividade significativa de CPU nos últimos 5 segundos, assume que terminou
        if (($cpuAfter - $cpuBefore) -lt 0.2 -and -not $appInstallerRunning) {
            break
        }
    }

    # Fecha a janela da Microsoft Store após concluir
    Get-Process -Name "WinStore.App" -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    Write-Host $msg.Stage2Done -ForegroundColor Green

    Set-Content -Path $StageFile -Value "3"
    $stage = 3
}

# =========================================================
# ETAPA 3: WINDOWS UPDATE
# =========================================================
if ($stage -le 3) {
    Write-Host "`n====================================================" -ForegroundColor Cyan
    Write-Host " $($msg.Stage3Desc)" -ForegroundColor Cyan
    Write-Host "====================================================" -ForegroundColor Cyan

    if (-not (Get-Module -ListAvailable -Name PSWindowsUpdate)) {
        Write-Host $msg.Stage3Install -ForegroundColor Yellow
        
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        Register-PSRepository -Default -ErrorAction SilentlyContinue
        Set-PSRepository -Name 'PSGallery' -InstallationPolicy Trusted -ErrorAction SilentlyContinue
        
        Install-PackageProvider -Name NuGet -MinimumVersion 2.8.5.201 -Force | Out-Null
        Install-Module -Name PSWindowsUpdate -Force -Confirm:$false
    }

    Import-Module PSWindowsUpdate
    Get-WindowsUpdate -AcceptAll -Install -IgnoreReboot -Verbose

    Set-Content -Path $StageFile -Value "4"
}

# =========================================================
# CONCLUSÃO E LIMPEZA
# =========================================================
$acaoFinal = Get-Content $ChoiceFile

Set-AutoResumeTask -Enable $false
Remove-Item -Path $StateDir -Recurse -Force -ErrorAction SilentlyContinue

Write-Host "`n====================================================" -ForegroundColor Green
Write-Host " $($msg.AllDone)" -ForegroundColor Green
Write-Host "====================================================" -ForegroundColor Green

switch ($acaoFinal) {
    'R' {
        Write-Host $msg.Restarting -ForegroundColor Yellow
        Start-Sleep -Seconds 10
        Restart-Computer -Force
    }
    'E' {
        Write-Host $msg.ShuttingDown -ForegroundColor Yellow
        Start-Sleep -Seconds 10
        Stop-Computer -Force
    }
    'S' {
        Write-Host $msg.FinishedOk -ForegroundColor Green
        Read-Host -Prompt $msg.PressExit
    }
}
