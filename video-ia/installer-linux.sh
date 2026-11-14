#!/usr/bin/env bash
# Installe ComfyUI (generation video IA open source) sous Linux avec une carte NVIDIA.
# Lancement : bash installer-linux.sh
set -euo pipefail
DEST="${HOME}/ComfyUI"

echo "== Verification de la carte NVIDIA =="
if ! command -v nvidia-smi >/dev/null; then
  echo "Pas de carte NVIDIA detectee (ou pilote absent). Installe le pilote puis relance." >&2
  exit 1
fi
nvidia-smi --query-gpu=name,memory.total --format=csv,noheader

for cmd in git python3; do
  command -v "$cmd" >/dev/null || { echo "Installe d'abord : $cmd (ex. sudo apt install git python3 python3-venv)" >&2; exit 1; }
done

echo "== Telechargement de ComfyUI dans $DEST =="
if [ -d "$DEST" ]; then git -C "$DEST" pull; else git clone https://github.com/comfyanonymous/ComfyUI.git "$DEST"; fi
MGR="$DEST/custom_nodes/ComfyUI-Manager"
[ -d "$MGR" ] || git clone https://github.com/Comfy-Org/ComfyUI-Manager.git "$MGR"

echo "== Environnement Python et PyTorch CUDA (plusieurs Go, patience) =="
cd "$DEST"
[ -d venv ] || python3 -m venv venv
PY="$DEST/venv/bin/python"
"$PY" -m pip install --upgrade pip
"$PY" -m pip install torch torchvision torchaudio --index-url https://download.pytorch.org/whl/cu128
"$PY" -m pip install -r requirements.txt
"$PY" -m pip install -r "$MGR/requirements.txt"

cat > "$HOME/lancer-comfyui.sh" <<LAUNCH
#!/usr/bin/env bash
cd "$DEST" && exec "$PY" main.py --listen 127.0.0.1
LAUNCH
chmod +x "$HOME/lancer-comfyui.sh"

echo "== Termine =="
echo "Lancer : ~/lancer-comfyui.sh puis ouvrir http://127.0.0.1:8188"
echo "Dans ComfyUI : Workflow > Browse Templates > Video > LTX-2.3 ou Wan 2.2."
