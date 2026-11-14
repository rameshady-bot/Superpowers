# Installe ComfyUI (generation video IA open source) sous Windows avec une carte NVIDIA.
# Lancement : clic droit > "Executer avec PowerShell"
$ErrorActionPreference = "Stop"
$Dest = Join-Path $HOME "ComfyUI"

Write-Host "== Verification de la carte NVIDIA ==" -ForegroundColor Cyan
if (-not (Get-Command nvidia-smi -ErrorAction SilentlyContinue)) {
    Write-Host "Pas de carte NVIDIA detectee (ou pilote absent). Installe le pilote NVIDIA puis relance." -ForegroundColor Red
    Read-Host "Entree pour quitter"; exit 1
}
nvidia-smi --query-gpu=name,memory.total --format=csv,noheader

Write-Host "== Git et Python 3.12 ==" -ForegroundColor Cyan
if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    winget install --id Git.Git -e --accept-source-agreements --accept-package-agreements
    $env:Path += ";C:\Program Files\Git\cmd"
}
$pyOk = $false
try { py -3.12 --version | Out-Null; $pyOk = $true } catch {}
if (-not $pyOk) {
    winget install --id Python.Python.3.12 -e --accept-source-agreements --accept-package-agreements
}

Write-Host "== Telechargement de ComfyUI dans $Dest ==" -ForegroundColor Cyan
if (-not (Test-Path $Dest)) { git clone https://github.com/comfyanonymous/ComfyUI.git $Dest }
else { git -C $Dest pull }

$Mgr = Join-Path $Dest "custom_nodes\ComfyUI-Manager"
if (-not (Test-Path $Mgr)) { git clone https://github.com/Comfy-Org/ComfyUI-Manager.git $Mgr }

Write-Host "== Environnement Python et PyTorch CUDA (plusieurs Go, patience) ==" -ForegroundColor Cyan
Set-Location $Dest
if (-not (Test-Path "venv")) { py -3.12 -m venv venv }
$Py = Join-Path $Dest "venv\Scripts\python.exe"
& $Py -m pip install --upgrade pip
& $Py -m pip install torch torchvision torchaudio --index-url https://download.pytorch.org/whl/cu128
& $Py -m pip install -r requirements.txt
& $Py -m pip install -r (Join-Path $Mgr "requirements.txt")

$Bat = Join-Path ([Environment]::GetFolderPath("Desktop")) "Lancer ComfyUI.bat"
"@echo off`r`ncd /d `"$Dest`"`r`nstart http://127.0.0.1:8188`r`n`"$Py`" main.py`r`n" | Set-Content -Encoding ASCII $Bat

Write-Host "== Termine. Raccourci cree sur le Bureau : 'Lancer ComfyUI.bat' ==" -ForegroundColor Green
Write-Host "Dans ComfyUI : Workflow > Browse Templates > Video > choisis LTX-2.3 ou Wan 2.2. Les modeles se telechargent tout seuls."
& $Bat
