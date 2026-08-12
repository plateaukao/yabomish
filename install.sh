#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"

G='\033[32m'; Y='\033[33m'; N='\033[0m'
ok()   { printf "${G}[OK] %s${N}\n" "$1"; }
warn() { printf "${Y}[!!] %s${N}\n" "$1"; }

[ -d YabomishIM.app ] && [ -d YabomishPrefs.app ] || { echo "請在解壓後的資料夾內執行 ./install.sh"; exit 1; }

echo "安裝 Yabomish 輸入法（需要管理員密碼）..."
killall YabomishIM 2>/dev/null || true; sleep 1

sudo rm -rf "/Library/Input Methods/YabomishIM.app"
sudo cp -R YabomishIM.app "/Library/Input Methods/"
sudo chmod -R a+rX "/Library/Input Methods/YabomishIM.app"
ok "YabomishIM.app -> /Library/Input Methods/"

rm -rf /Applications/YabomishPrefs.app
cp -R YabomishPrefs.app /Applications/
ok "YabomishPrefs.app -> /Applications/"

# 使用者資料夾與預設自訂指令
USER_DIR="$HOME/Library/Application Support/Yabomish"
mkdir -p "$USER_DIR/tables"
if [ -f resources/yabomish_capture.sh ]; then
    cp resources/yabomish_capture.sh "$USER_DIR/" && chmod +x "$USER_DIR/yabomish_capture.sh"
fi
[ ! -f "$USER_DIR/commands.json" ] && [ -f resources/commands-example.json ] && cp resources/commands-example.json "$USER_DIR/commands.json"

# 註冊並啟動（免登出）
if [ -x /System/Library/Frameworks/InputMethodKit.framework/Versions/A/Resources/imklaunchagent ]; then
    /System/Library/Frameworks/InputMethodKit.framework/Versions/A/Resources/imklaunchagent 2>/dev/null || true
fi
open "/Library/Input Methods/YabomishIM.app" 2>/dev/null || true
sleep 2
pgrep -q YabomishIM && ok "輸入法已啟動" || warn "系統未自動啟動，請登出再登入"

ok "完成！系統設定 → 鍵盤 → 輸入方式 → + → 繁體中文 → Yabomish"
[ -f "$USER_DIR/liu.cin" ] || [ -f "$USER_DIR/liu.bin" ] || warn "首次切換到 Yabomish 時會引導匯入 liu.cin 字表"
