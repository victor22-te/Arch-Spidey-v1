#!/usr/bin/env bash
# ==============================================================================
# SPIDER-MAN 2099 // LYLA CYBER-HUD - ARCH LINUX + GNOME INSTALLER
# Restaura o instala toda la personalización en cualquier equipo con Arch + GNOME
# ==============================================================================
set -e

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET_USER="$(whoami)"
TARGET_HOME="$HOME"

echo -e "\e[1;31m╔══════════════════════════════════════════════════════════════╗\e[0m"
echo -e "\e[1;31m║  󱇪  INSTALADOR SPIDER-MAN 2099 // LYLA CYBER-HUD (ARCH OS)   ║\e[0m"
echo -e "\e[1;31m╚══════════════════════════════════════════════════════════════╝\e[0m"

# 1. Instalar paquetes base necesarios si estamos en Arch Linux y faltan
NEEDED_PKGS=()
for pkg in kitty fastfetch starship ttf-jetbrains-mono-nerd librsvg imagemagick python-gobject gtk4 gstreamer gst-plugins-base gst-plugins-good gst-plugins-bad gst-libav dconf; do
    if ! pacman -Qi "$pkg" &>/dev/null; then
        NEEDED_PKGS+=("$pkg")
    fi
done

if [ "${#NEEDED_PKGS[@]}" -gt 0 ]; then
    echo -e "\e[1;36m[] Instalando paquetes necesarios con pacman: ${NEEDED_PKGS[*]}...\e[0m"
    sudo pacman -S --needed --noconfirm "${NEEDED_PKGS[@]}" || true
fi

# 2. Crear directorios destino
echo -e "\e[1;36m[󰯊] Creando estructura de directorios en $TARGET_HOME...\e[0m"
mkdir -p "$TARGET_HOME/.config"/{kitty,fastfetch,gtk-3.0,gtk-4.0,autostart}
mkdir -p "$TARGET_HOME/.local/bin"
mkdir -p "$TARGET_HOME/.local/share"/{applications,icons/hicolor/scalable/apps,gnome-shell/extensions,themes}
mkdir -p "$TARGET_HOME/.themes"
mkdir -p "$TARGET_HOME/Pictures" "$TARGET_HOME/Imágenes"

# 3. Copiar configuraciones de ~/.config
echo -e "\e[1;36m[󰯊] Restaurando Kitty, Fastfetch, Starship y temas GTK3/GTK4...\e[0m"
cp -r "$REPO_DIR/config/kitty/"* "$TARGET_HOME/.config/kitty/"
cp -r "$REPO_DIR/config/fastfetch/"* "$TARGET_HOME/.config/fastfetch/"
cp "$REPO_DIR/config/starship.toml" "$TARGET_HOME/.config/starship.toml"
cp -r "$REPO_DIR/config/gtk-3.0/"* "$TARGET_HOME/.config/gtk-3.0/"
cp -r "$REPO_DIR/config/gtk-4.0/"* "$TARGET_HOME/.config/gtk-4.0/"
cp "$REPO_DIR/config/autostart/lyla-widget.desktop" "$TARGET_HOME/.config/autostart/"
if [ -d "$REPO_DIR/config/burn-my-windows" ]; then
    mkdir -p "$TARGET_HOME/.config/burn-my-windows"
    cp -r "$REPO_DIR/config/burn-my-windows/"* "$TARGET_HOME/.config/burn-my-windows/"
fi

# 4. Copiar archivos de Home (.bashrc y .face)
cp "$REPO_DIR/home/.bashrc" "$TARGET_HOME/.bashrc"
cp "$REPO_DIR/home/.face" "$TARGET_HOME/.face"
chmod 644 "$TARGET_HOME/.face"

# 5. Copiar scripts, iconos, lanzadores, extensión GNOME y tema completo
echo -e "\e[1;36m[󰯊] Instalando scripts LYLA HUD, extensión GNOME y tema SpiderMan-2099-Cyber...\e[0m"
cp "$REPO_DIR/local/bin/spider-hud" "$TARGET_HOME/.local/bin/"
cp "$REPO_DIR/local/bin/lyla-widget" "$TARGET_HOME/.local/bin/"
cp "$REPO_DIR/local/bin/mic-volume" "$TARGET_HOME/.local/bin/"
chmod +x "$TARGET_HOME/.local/bin/spider-hud" "$TARGET_HOME/.local/bin/lyla-widget" "$TARGET_HOME/.local/bin/mic-volume"

cp "$REPO_DIR/local/share/applications/"*.desktop "$TARGET_HOME/.local/share/applications/"
cp "$REPO_DIR/local/share/icons/hicolor/scalable/apps/spiderman-2099.svg" "$TARGET_HOME/.local/share/icons/hicolor/scalable/apps/"
cp -r "$REPO_DIR/local/share/gnome-shell/extensions/"* "$TARGET_HOME/.local/share/gnome-shell/extensions/"
mkdir -p "$TARGET_HOME/.local/share/glib-2.0/schemas"
cp -r "$REPO_DIR/local/share/glib-2.0/schemas/"* "$TARGET_HOME/.local/share/glib-2.0/schemas/" 2>/dev/null || true
glib-compile-schemas "$TARGET_HOME/.local/share/glib-2.0/schemas" 2>/dev/null || true
cp -r "$REPO_DIR/local/share/themes/"* "$TARGET_HOME/.local/share/themes/"
cp -r "$REPO_DIR/local/share/themes/"* "$TARGET_HOME/.themes/"
# (Los 5 temas shell de LYLA: SpiderMan-2099-Cyber, SpiderMan-Miles-Morales,
#  SpiderMan-Symbiote, SpiderMan-Classic y Lyla-Default. La extensión
#  spider-hud carga el que corresponde al tema activo de LYLA.)

# 6. Copiar Wallpapers y Avatar
echo -e "\e[1;36m[󰯊] Copiando fondos de pantalla y avatar Spider-Man 2099...\e[0m"
cp "$REPO_DIR/wallpapers/"* "$TARGET_HOME/Pictures/"
cp "$REPO_DIR/wallpapers/"* "$TARGET_HOME/Imágenes/" 2>/dev/null || true
cp "$REPO_DIR/wallpapers/spiderman_2099_cyber.jpg" "$TARGET_HOME/Pictures/spiderman_cyberpunk.jpg" 2>/dev/null || true
cp "$REPO_DIR/wallpapers/spiderman_2099_cyber.jpg" "$TARGET_HOME/Imágenes/spiderman_cyberpunk.jpg" 2>/dev/null || true

# 7. Adaptar rutas si el usuario en el nuevo dispositivo no se llama 'spider-man'
if [ "$TARGET_HOME" != "/home/spider-man" ]; then
    echo -e "\e[1;33m[] Adaptando rutas de /home/spider-man a $TARGET_HOME...\e[0m"
    sed -i "s|/home/spider-man|$TARGET_HOME|g" \
        "$TARGET_HOME/.bashrc" \
        "$TARGET_HOME/.config/kitty/kitty.conf" \
        "$TARGET_HOME/.config/autostart/lyla-widget.desktop" \
        "$TARGET_HOME/.local/bin/lyla-widget" \
        "$TARGET_HOME/.local/share/applications/lyla-widget.desktop" \
        "$TARGET_HOME/.local/share/applications/spider-hud.desktop" \
        "$TARGET_HOME/.local/share/gnome-shell/extensions/spider-hud@spiderman.2099/extension.js"
fi

# 8. Aplicar configuraciones de GNOME (gsettings / dconf) y Avatar AccountsService
echo -e "\e[1;36m[󰯊] Aplicando configuraciones de GNOME, fondos y atajos de teclado...\e[0m"

# 8.1 Restaurar volcados dconf completos si existen en el repositorio
if [ -d "$REPO_DIR/gnome" ]; then
    echo -e "\e[1;36m[󰯊] Cargando volcados dconf para extensiones y entorno GNOME...\e[0m"
    [ -f "$REPO_DIR/gnome/interface.dconf" ] && dconf load /org/gnome/desktop/interface/ < "$REPO_DIR/gnome/interface.dconf" 2>/dev/null || true
    [ -f "$REPO_DIR/gnome/background.dconf" ] && dconf load /org/gnome/desktop/background/ < "$REPO_DIR/gnome/background.dconf" 2>/dev/null || true
    [ -f "$REPO_DIR/gnome/screensaver.dconf" ] && dconf load /org/gnome/desktop/screensaver/ < "$REPO_DIR/gnome/screensaver.dconf" 2>/dev/null || true
    [ -f "$REPO_DIR/gnome/wm-preferences.dconf" ] && dconf load /org/gnome/desktop/wm/preferences/ < "$REPO_DIR/gnome/wm-preferences.dconf" 2>/dev/null || true
    [ -f "$REPO_DIR/gnome/wm-keybindings.dconf" ] && dconf load /org/gnome/desktop/wm/keybindings/ < "$REPO_DIR/gnome/wm-keybindings.dconf" 2>/dev/null || true
    [ -f "$REPO_DIR/gnome/media-keys.dconf" ] && dconf load /org/gnome/settings-daemon/plugins/media-keys/ < "$REPO_DIR/gnome/media-keys.dconf" 2>/dev/null || true
    [ -f "$REPO_DIR/gnome/shell.dconf" ] && dconf load /org/gnome/shell/ < "$REPO_DIR/gnome/shell.dconf" 2>/dev/null || true
    [ -f "$REPO_DIR/gnome/dash-to-dock.dconf" ] && dconf load /org/gnome/shell/extensions/dash-to-dock/ < "$REPO_DIR/gnome/dash-to-dock.dconf" 2>/dev/null || true
    [ -f "$REPO_DIR/gnome/burn-my-windows.dconf" ] && dconf load /org/gnome/shell/extensions/burn-my-windows/ < "$REPO_DIR/gnome/burn-my-windows.dconf" 2>/dev/null || true
    [ -f "$REPO_DIR/gnome/hidetopbar.dconf" ] && dconf load /org/gnome/shell/extensions/hidetopbar/ < "$REPO_DIR/gnome/hidetopbar.dconf" 2>/dev/null || true
    [ -f "$REPO_DIR/gnome/hanabi.dconf" ] && dconf load /io/github/jeffshee/hanabi-extension/ < "$REPO_DIR/gnome/hanabi.dconf" 2>/dev/null || true
fi

# 8.2 Configuraciones base y apariencia general
gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'
gsettings set org.gnome.desktop.interface gtk-theme 'SpiderMan-2099-Cyber'
gsettings set org.gnome.desktop.interface accent-color 'red' 2>/dev/null || true
gsettings set org.gnome.desktop.interface monospace-font-name 'JetBrainsMono Nerd Font 11'
gsettings set org.gnome.desktop.interface show-battery-percentage true
gsettings set org.gnome.desktop.interface clock-show-seconds true
gsettings set org.gnome.desktop.interface clock-show-weekday true
gsettings set org.gnome.desktop.wm.preferences button-layout 'appmenu:minimize,maximize,close'
gsettings set org.gnome.desktop.sound allow-volume-above-100-percent true

gsettings set org.gnome.desktop.background picture-uri "file://$TARGET_HOME/Pictures/spiderman_2099_cyber.jpg"
gsettings set org.gnome.desktop.background picture-uri-dark "file://$TARGET_HOME/Pictures/spiderman_2099_cyber.jpg"
gsettings set org.gnome.desktop.background picture-options 'zoom'
gsettings set org.gnome.desktop.screensaver picture-uri "file://$TARGET_HOME/Pictures/spiderman_2099_cyber.jpg"
gsettings set org.gnome.desktop.screensaver picture-options 'zoom'

gsettings set org.gnome.shell disable-user-extensions false
gsettings set org.gnome.shell disable-extension-version-validation true
gsettings set org.gnome.shell enabled-extensions "['spider-hud@spiderman.2099', 'user-theme@gnome-shell-extensions.gcampax.github.com', 'burn-my-windows@schneegans.github.com', 'dash-to-dock@micxgx.gmail.com', 'CoverflowAltTab@palatis.blogspot.com', 'hanabi-extension@jeffshee.github.io', 'caffeine@patapon.info', 'hidetopbar@mathieu.bidon.ca']"
gsettings --schemadir "$TARGET_HOME/.local/share/glib-2.0/schemas" set org.gnome.shell.extensions.user-theme name 'SpiderMan-2099-Cyber' 2>/dev/null || true

# Configuración Dash to Dock (Cyberpunk Floating Dock centrado al fondo con autohide)
DOCK_SCHEMA="$TARGET_HOME/.local/share/gnome-shell/extensions/dash-to-dock@micxgx.gmail.com/schemas"
if [ -d "$DOCK_SCHEMA" ]; then
    gsettings --schemadir "$DOCK_SCHEMA" set org.gnome.shell.extensions.dash-to-dock dock-position 'BOTTOM' 2>/dev/null || true
    gsettings --schemadir "$DOCK_SCHEMA" set org.gnome.shell.extensions.dash-to-dock dock-fixed false 2>/dev/null || true
    gsettings --schemadir "$DOCK_SCHEMA" set org.gnome.shell.extensions.dash-to-dock autohide true 2>/dev/null || true
    gsettings --schemadir "$DOCK_SCHEMA" set org.gnome.shell.extensions.dash-to-dock intellihide true 2>/dev/null || true
    gsettings --schemadir "$DOCK_SCHEMA" set org.gnome.shell.extensions.dash-to-dock intellihide-mode 'FOCUS_APPLICATION_WINDOWS' 2>/dev/null || true
    gsettings --schemadir "$DOCK_SCHEMA" set org.gnome.shell.extensions.dash-to-dock extend-height false 2>/dev/null || true
    gsettings --schemadir "$DOCK_SCHEMA" set org.gnome.shell.extensions.dash-to-dock custom-theme-shrink true 2>/dev/null || true
    gsettings --schemadir "$DOCK_SCHEMA" set org.gnome.shell.extensions.dash-to-dock dash-max-icon-size 48 2>/dev/null || true
    gsettings --schemadir "$DOCK_SCHEMA" set org.gnome.shell.extensions.dash-to-dock click-action 'minimize-or-previews' 2>/dev/null || true
    gsettings --schemadir "$DOCK_SCHEMA" set org.gnome.shell.extensions.dash-to-dock show-windows-preview true 2>/dev/null || true
    gsettings --schemadir "$DOCK_SCHEMA" set org.gnome.shell.extensions.dash-to-dock apply-glossy-effect true 2>/dev/null || true
fi

# Configuración Hide Top Bar (Autohide / Intellihide sensible al cursor con detector de bordes a 0ms)
gsettings --schemadir "$TARGET_HOME/.local/share/glib-2.0/schemas" set org.gnome.shell.extensions.hidetopbar mouse-sensitive true 2>/dev/null || true
gsettings --schemadir "$TARGET_HOME/.local/share/glib-2.0/schemas" set org.gnome.shell.extensions.hidetopbar mouse-sensitive-fullscreen-window true 2>/dev/null || true
gsettings --schemadir "$TARGET_HOME/.local/share/glib-2.0/schemas" set org.gnome.shell.extensions.hidetopbar enable-intellihide true 2>/dev/null || true
gsettings --schemadir "$TARGET_HOME/.local/share/glib-2.0/schemas" set org.gnome.shell.extensions.hidetopbar pressure-threshold 50 2>/dev/null || true
gsettings --schemadir "$TARGET_HOME/.local/share/glib-2.0/schemas" set org.gnome.shell.extensions.hidetopbar animation-time-autohide 0.2 2>/dev/null || true

# Configuración Hanabi Live Wallpaper
dconf write /io/github/jeffshee/hanabi-extension/video-path "'$TARGET_HOME/Pictures/spiderman_2099_live.mp4'"
dconf write /io/github/jeffshee/hanabi-extension/content-fit 1
dconf write /io/github/jeffshee/hanabi-extension/mute true
dconf write /io/github/jeffshee/hanabi-extension/pause-on-battery 1
dconf write /io/github/jeffshee/hanabi-extension/pause-on-maximize-or-fullscreen 1
dconf write /io/github/jeffshee/hanabi-extension/random-start-position true

# Perfil Burn My Windows
dconf write /org/gnome/shell/extensions/burn-my-windows/active-profile "'$TARGET_HOME/.config/burn-my-windows/profiles/1793842214492039.conf'" 2>/dev/null || true
gsettings set org.gnome.shell favorite-apps "['kitty.desktop', 'lyla-widget.desktop', 'spider-hud.desktop', 'org.gnome.Nautilus.desktop', 'org.gnome.Epiphany.desktop', 'org.gnome.Settings.desktop']"

# Atajos de teclado
gsettings set org.gnome.shell.keybindings toggle-quick-settings "['<Super><Shift>s']"
gsettings set org.gnome.desktop.wm.keybindings minimize "['<Super>Down']"
gsettings set org.gnome.settings-daemon.plugins.media-keys custom-keybindings "[]"

KEY_PATH="/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings"
gsettings set org.gnome.settings-daemon.plugins.media-keys.custom-keybinding:${KEY_PATH}/spider0/ name 'Cyber-Terminal (Super+Enter)'
gsettings set org.gnome.settings-daemon.plugins.media-keys.custom-keybinding:${KEY_PATH}/spider0/ command '/usr/bin/kitty'
gsettings set org.gnome.settings-daemon.plugins.media-keys.custom-keybinding:${KEY_PATH}/spider0/ binding '<Super>Return'

gsettings set org.gnome.settings-daemon.plugins.media-keys.custom-keybinding:${KEY_PATH}/spider1/ name 'LYLA Tactical Monitor (Super+S)'
gsettings set org.gnome.settings-daemon.plugins.media-keys.custom-keybinding:${KEY_PATH}/spider1/ command "/usr/bin/kitty --title \"LYLA // SPIDER-MAN 2099 TACTICAL HUD\" -e $TARGET_HOME/.local/bin/spider-hud"
gsettings set org.gnome.settings-daemon.plugins.media-keys.custom-keybinding:${KEY_PATH}/spider1/ binding '<Super>s'

gsettings set org.gnome.settings-daemon.plugins.media-keys.custom-keybinding:${KEY_PATH}/spider2/ name 'LYLA 2099 Widget (Super+H)'
gsettings set org.gnome.settings-daemon.plugins.media-keys.custom-keybinding:${KEY_PATH}/spider2/ command "$TARGET_HOME/.local/bin/lyla-widget"
gsettings set org.gnome.settings-daemon.plugins.media-keys.custom-keybinding:${KEY_PATH}/spider2/ binding '<Super>h'

gsettings set org.gnome.settings-daemon.plugins.media-keys.custom-keybinding:${KEY_PATH}/spider3/ name 'Cyber-Terminal (Ctrl+Alt+T)'
gsettings set org.gnome.settings-daemon.plugins.media-keys.custom-keybinding:${KEY_PATH}/spider3/ command '/usr/bin/kitty'
gsettings set org.gnome.settings-daemon.plugins.media-keys.custom-keybinding:${KEY_PATH}/spider3/ binding '<Control><Alt>t'

gsettings set org.gnome.settings-daemon.plugins.media-keys.custom-keybinding:${KEY_PATH}/spider4/ name 'LYLA Tactical Monitor (Ctrl+Alt+S)'
gsettings set org.gnome.settings-daemon.plugins.media-keys.custom-keybinding:${KEY_PATH}/spider4/ command "/usr/bin/kitty --title \"LYLA // SPIDER-MAN 2099 TACTICAL HUD\" -e $TARGET_HOME/.local/bin/spider-hud"
gsettings set org.gnome.settings-daemon.plugins.media-keys.custom-keybinding:${KEY_PATH}/spider4/ binding '<Control><Alt>s'

gsettings set org.gnome.settings-daemon.plugins.media-keys.custom-keybinding:${KEY_PATH}/spider5/ name 'Subir Volumen Micrófono (Win+U)'
gsettings set org.gnome.settings-daemon.plugins.media-keys.custom-keybinding:${KEY_PATH}/spider5/ command "$TARGET_HOME/.local/bin/mic-volume up 5"
gsettings set org.gnome.settings-daemon.plugins.media-keys.custom-keybinding:${KEY_PATH}/spider5/ binding '<Super>u'

gsettings set org.gnome.settings-daemon.plugins.media-keys.custom-keybinding:${KEY_PATH}/spider6/ name 'Bajar Volumen Micrófono (Win+D)'
gsettings set org.gnome.settings-daemon.plugins.media-keys.custom-keybinding:${KEY_PATH}/spider6/ command "$TARGET_HOME/.local/bin/mic-volume down 5"
gsettings set org.gnome.settings-daemon.plugins.media-keys.custom-keybinding:${KEY_PATH}/spider6/ binding '<Super>d'

gsettings set org.gnome.settings-daemon.plugins.media-keys custom-keybindings "['${KEY_PATH}/spider0/', '${KEY_PATH}/spider1/', '${KEY_PATH}/spider2/', '${KEY_PATH}/spider3/', '${KEY_PATH}/spider4/', '${KEY_PATH}/spider5/', '${KEY_PATH}/spider6/']"

# Avatar en AccountsService (Pantalla de bloqueo y login)
chmod o+x "$TARGET_HOME" "$TARGET_HOME/Pictures" 2>/dev/null || true
USER_OBJ=$(gdbus call --system --dest org.freedesktop.Accounts --object-path /org/freedesktop/Accounts --method org.freedesktop.Accounts.FindUserByName "$TARGET_USER" 2>/dev/null | sed -E "s/.*'([^']+)'.*/\1/")
if [ -n "$USER_OBJ" ]; then
    gdbus call --system --dest org.freedesktop.Accounts --object-path "$USER_OBJ" --method org.freedesktop.Accounts.User.SetIconFile "$TARGET_HOME/Pictures/spiderman_2099_avatar.png" >/dev/null 2>&1 || true
fi

# 9. Soporte Miracast / Roku TV (GNOME Network Displays parcheado + Avahi mDNS)
if [ -d "$REPO_DIR/packages/gnome-network-displays" ]; then
    echo -e "\e[1;36m[] Verificando soporte Miracast / Roku (Avahi + dnsmasq + GNOME Network Displays parcheado)...\e[0m"
    GND_DEPS=(avahi dnsmasq iw gst-plugin-pipewire gst-plugins-bad gst-plugins-good gst-plugins-ugly gst-rtsp-server gstreamer gtk4 json-glib libadwaita libnm libportal libportal-gtk4 libpulse libsoup3 networkmanager protobuf-c xdg-desktop-portal glib2-devel meson base-devel)
    MISSING_GND_DEPS=()
    for pkg in "${GND_DEPS[@]}"; do
        if ! pacman -Qi "$pkg" &>/dev/null; then
            MISSING_GND_DEPS+=("$pkg")
        fi
    done
    if [ "${#MISSING_GND_DEPS[@]}" -gt 0 ]; then
        sudo pacman -S --needed --noconfirm "${MISSING_GND_DEPS[@]}" || true
    fi

    # Evitar conflicto mDNS en puerto 5353 y asegurar Avahi activo para WFD MICE
    if [ ! -f /etc/systemd/resolved.conf.d/disable-mdns.conf ]; then
        sudo mkdir -p /etc/systemd/resolved.conf.d
        printf '[Resolve]\nMulticastDNS=no\n' | sudo tee /etc/systemd/resolved.conf.d/disable-mdns.conf >/dev/null
        sudo systemctl try-restart systemd-resolved.service 2>/dev/null || true
    fi
    sudo systemctl enable --now avahi-daemon.service 2>/dev/null || true

    # Compilar e instalar GNOME Network Displays parcheado si aún no está instalado
    if [ "$(id -u)" -ne 0 ] && ! pacman -Qi gnome-network-displays 2>/dev/null | grep -q "patched for Roku WFD"; then
        echo -e "\e[1;36m[󰯊] Compilando e instalando gnome-network-displays parcheado (1080p 12Mbps + audio TV)...\e[0m"
        GND_TMP="$(mktemp -d)"
        cp "$REPO_DIR/packages/gnome-network-displays/PKGBUILD" \
           "$REPO_DIR/packages/gnome-network-displays/roku-miracast-audio-quality.patch" \
           "$GND_TMP/"
        if (cd "$GND_TMP" && makepkg -sfi --noconfirm); then
            echo -e "\e[1;32m[] gnome-network-displays parcheado instalado correctamente.\e[0m"
        else
            echo -e "\e[1;33m[] No se pudo compilar/instalar gnome-network-displays parcheado (puedes compilarlo manual desde packages/gnome-network-displays).\e[0m"
        fi
        rm -rf "$GND_TMP"
    fi
fi

echo -e "\e[1;32m[] ¡Instalación Spider-Man 2099 // LYLA Cyber-HUD completada con éxito!\e[0m"
echo -e "\e[1;36m    Cierra sesión y vuelve a entrar para que GNOME Shell cargue la extensión de barra superior y calendario.\e[0m"
