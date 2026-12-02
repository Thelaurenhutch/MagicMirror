#!/usr/bin/env bash
# One-shot MagicMirror setup for Raspberry Pi OS (64-bit, desktop).
# Run on the Pi:  bash ~/MagicMirror/pi-setup.sh
set -e

MM_DIR="$HOME/MagicMirror"
BRANCH="claude/vibrant-carson-g23jb7"

echo "== 1/5 System packages + Node 22 =="
sudo apt update
sudo apt install -y git curl
if ! command -v node >/dev/null || [ "$(node -p 'process.versions.node.split(".")[0]')" -lt 22 ]; then
	curl -fsSL https://deb.nodesource.com/setup_22.x | sudo -E bash -
	sudo apt install -y nodejs
fi
node -v

echo "== 2/5 MagicMirror =="
if [ ! -d "$MM_DIR/.git" ]; then
	git clone -b "$BRANCH" https://github.com/thelaurenhutch/MagicMirror "$MM_DIR"
else
	git -C "$MM_DIR" pull
fi
cd "$MM_DIR"
npm run install-mm

echo "== 3/5 Add-on modules =="
cd "$MM_DIR/modules"
for repo in MMRIZE/MMM-CalDAV raywo/MMM-NowPlayingOnSpotify cbrooker/MMM-Todoist; do
	name="${repo#*/}"
	[ -d "$name" ] || git clone "https://github.com/$repo"
	(cd "$name" && npm install --omit=dev)
done

echo "== 4/5 CalDAV credentials file =="
if [ ! -f "$MM_DIR/modules/MMM-CalDAV/.env" ]; then
	cp "$MM_DIR/config/.env.example" "$MM_DIR/modules/MMM-CalDAV/.env"
	echo ">> Edit modules/MMM-CalDAV/.env with your NEW iCloud app password."
fi

echo "== 5/5 Autostart with pm2 =="
sudo npm install -g pm2
cd "$MM_DIR"
npm run config:check || true
pm2 delete mm 2>/dev/null || true
pm2 start npm --name mm -- start
pm2 save
sudo env PATH="$PATH" "$(command -v pm2)" startup systemd -u "$USER" --hp "$HOME"

echo
echo "Done. MagicMirror is running and will start on boot."
echo "Still to do: Todoist token in config/config.js, Spotify auth (see SPOTIFY_SETUP.md)."
echo "Logs: pm2 logs mm   |   Restart: pm2 restart mm"
