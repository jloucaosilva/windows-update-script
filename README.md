<p align="right">
  🇬🇧 <b>English</b> | 🇵🇹 <a href="README-pt.md">Português</a>
</p>

# 🔄 Windows Auto-Updater (Winget + Store + Windows Update)

A fully autonomous PowerShell script to update your Windows operating system and all installed applications at once, with zero manual intervention required mid-process. It also automatically detects your system language (**Portuguese** or **English**).

---

## 🎯 What does this script do and why?

Keeping a Windows PC up to date normally requires opening three separate tools (Terminal/Winget, Microsoft Store, and Windows Update Settings), clicking through multiple confirmations, and waiting for each step to finish before starting the next.

This script automates the entire workflow in a single run:

1. **Environment Self-Check & Preparation:**
   * **Language Detection:** Automatically detects the Windows display language and runs in **Portuguese** (if PT) or **English** (for all other languages).
   * **Execution Policy:** Checks if Windows allows running scripts (`ExecutionPolicy`) and automatically adjusts it to `RemoteSigned` if blocked.
   * **PowerShell 7:** If the machine does not have PowerShell 7 (`pwsh`) installed yet, the script fetches the latest stable release directly from the **official GitHub repository**, installs it silently, and transfers execution to it.
   * **Winget:** Checks if the Windows Package Manager is active (and attempts to register it if missing).
2. **Initial Power Action Choice:**
   * Asks right at startup what to do once everything is finished: **Restart (`R`)**, **Shut Down (`E`)**, or **Keep the PC on (`S`)**, allowing you to leave the computer unattended.
3. **3-Stage Silent Update Process:**
   * **[1/3] Applications (Winget):** Updates package sources and installs all available app updates, automatically accepting all license agreements and terms (`--accept-source-agreements`, `--accept-package-agreements`, `--disable-interactivity`, `--silent`).
   * **[2/3] Microsoft Store:** Updates Store apps via the `msstore` catalog and triggers a background scan for system UWP applications.
   * **[3/3] Windows Update:** Installs/imports the official `PSWindowsUpdate` module, searches, downloads, and installs all pending Windows updates while suppressing premature reboots until the script finishes all stages.
4. **Automatic Crash/Close Recovery (Anti-Termination):**
   * If Winget updates **PowerShell 7** or **Windows Terminal** itself, the installer forcefully closes the active console window. To prevent the workflow from dying halfway through, the script spawns a hidden background watcher and a temporary Scheduled Task that automatically reopens the script as Administrator and resumes right from the exact stage it left off, preserving your initial power choice.

---

## ⚠️ Important Warnings

* **Administrator Privileges:** This script **requires Administrator permissions** to install system updates, modify packages, and manage Windows Update. Upon launching, it will automatically request UAC elevation.
* **Forced Restart / Shutdown:** If you choose options `R` (Restart) or `E` (Shut Down), the computer will execute the action **10 seconds after all updates complete** (`-Force`). Save all open work before running the script.
* **First Run:** The very first time you run this script on a clean machine, it may take an extra 1–2 minutes while it downloads and installs PowerShell 7 and the `PSWindowsUpdate` module.

---

## 🚀 How to Install and Create a Desktop Shortcut (Double-Click)

For security reasons, Windows opens `.ps1` files in Notepad when double-clicked. To run it like a standard program with a **double-click**, create a desktop shortcut following these steps:

### Step 1: Save the Script in a Fixed Folder
Save the script file in a permanent folder on your computer (avoid leaving it in *Downloads* so it doesn't get deleted accidentally).
* **Example location:** `C:\Scripts\AutoUpdate.ps1`

### Step 2: Create the Shortcut
1. Go to your **Desktop**, right-click on an empty space.
2. Select **New** > **Shortcut**.

### Step 3: Configure the Location (Target)
In the **"Type the location of the item"** field, paste the following command (adjusting the path to match where you saved your file):

```text
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "C:\Scripts\AutoUpdate.ps1"
