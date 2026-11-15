# Miracast: laptop Arch → Roku "TV Duke" (GNOME Network Displays) — [RESUELTO]

Fecha inicial de diagnóstico: sábado 14 de noviembre de 2026.  
Resuelto y verificado: domingo 15 de noviembre de 2026 (video 1080p@30 High Profile 12 Mbps + audio automático en TV + restauración de bocinas al desconectar).  
Parche e instalador guardados en: `spiderman-2099-dotfiles` (`packages/gnome-network-displays/`).

## 1. Resumen del problema (estado inicial antes del fix)

- Objetivo: duplicar/espejar la pantalla de la laptop en el Roku ("TV Duke") por Miracast.
- Síntoma: el Roku **sí aparece** en la lista de dispositivos, pero al hacer clic se queda en
  `Conectando — Estableciendo conexión al dispositivo` ~45 segundos y luego falla
  (`ND_SINK_STATE_ERROR`). Nunca muestra imagen en la tele.
- El celular (**moto g13**) **sí se conecta** al mismo Roku sin problema, con y sin el aviso
  de permiso. El lado Roku funciona.
- Dos intentos registrados con debug, ambos con el **mismo patrón de fallo exacto**.

## 2. Entorno

- Laptop: Lenovo ideapad 330S-15IKB.
- SO: Arch Linux (dual-boot con Ubuntu; esto pasa en Arch).
- App: **GNOME Network Displays v0.99.0**, instalada desde AUR con yay.
- Interfaz Wi-Fi: `wlp1s0`. Dispositivo P2P: `p2p-dev-wlp1s0`.
- GStreamer actualizado a 1.28.9 (se actualizó todo el sistema con `yay -Syu` antes de instalar).
- `dnsmasq 2.93-1` instalado (verificado con `pacman -Q dnsmasq`).
- `firewalld` **no** está instalado (el log lo confirma).
- Demonio Avahi **no** está corriendo (el log lo confirma; no debería afectar a Miracast P2P).
- Sesión: GNOME/Wayland. Al abrir la app aparece el diálogo del portal
  "Compartición de pantalla": se elige pestaña **Mostrar** + **Pantalla integrada**
  (no "Pantalla virtual").
- Contexto: en Windows el mismo Roku sí funcionaba con Win+K (Miracast). Por eso se asumió
  que en Linux también debería funcionar.

### Instalación (por si importa)

- `sudo pacman -S gnome-network-displays` → `error: no se ha encontrado el paquete`
  (no está en repos oficiales, solo AUR).
- `yay -S gnome-network-displays` → AUR Explicit (1): `gnome-network-displays-0.99.0-1`,
  dependencia `gst-rtsp-server-1.28.9-1`, make deps `meson-1.12.1-2`, `glib2-devel-2.90.1-1`.
- Primer intento falló: GStreamer instalado era 1.28.8 y la dependencia pedía 1.28.9,
  con varios paquetes amarrados a 1.28.8. Se resolvió con `yay -Syu` (actualizar todo
  el sistema) y luego `yay -S gnome-network-displays` instaló bien.
- `iw` no estaba instalado (`orden no encontrada`) → `sudo pacman -S iw`.

### Capacidad P2P de la tarjeta (`iw list | grep -i p2p`)

```
* P2P-client
* P2P-GO
* P2P-device
* start_p2p_device
* #{ managed } <= 2, #{ AP, mesh point, P2P-client, P2P-GO } <= 2, #{ P2P-device } <= 1
* #{ managed } <= 2, #{ P2P-client } <= 2, #{ AP, mesh point, P2P-GO } <= 1, #{ P2P-device } <= 1
P2P GO supports CT window setting
P2P GO supports opportunistic powersave setting
* P2P-client: 0x00 0x10 0x20 0x30 0x40 0x50 0x60 0x70 0x80 0x90 0xa0 0xb0 0xc0 0xd0 0xe0 0xf0
* P2P-GO: 0x00 0x10 0x20 0x30 0x40 0x50 0x60 0x70 0x80 0x90 0xa0 0xb0 0xc0 0xd0 0xe0 0xf0
```

La tarjeta **sí soporta** Wi-Fi Direct (P2P-client, P2P-GO, P2P-device).

## 3. Dispositivos detectados por P2P discovery

| Peer | MAC | Notas |
|---|---|---|
| TV Duke | D6:0A:DC:5A:74:94 | El Roku objetivo. Roku TV. |
| Roku cuarto mama-TYU | 36:5E:08:40:AC:40 | Otro Roku en la casa. |
| Streaming Stick -DR4 | 36:5E:08:40:AC:3D | Roku Streaming Stick. |
| KD-65X730F | E0:37:BF:8D:FC:F5 | TV Sony Bravia (apareció en el intento 2). |
| moto g13 5577 | FE:51:C7:3C:63:7F | El celular. Ignorado por la app: "has no WFDIEs set". |

## 4. Cronología de lo intentado

1. Se instaló `gnome-network-displays` (ver §2).
2. Al abrirlo detecta el Roku ("TV Duke"), pero al conectar se queda en "Conectando" y no conecta.
   El Roku estaba en modo screen mirroring **"Preguntar"**. El celular se conectó para confirmar
   y sí se conectó después de aceptar el aviso en la tele.
3. Se explicó la diferencia: **Pantalla integrada** (la física de la laptop, la correcta)
   vs **Pantalla virtual** (un monitor falso de GNOME). Se eligió la integrada.
4. **Intento 1 (15:58)**: modo "Preguntar". Log completo en §5.1. Falla tras ~45 s en `WAIT_SOCKET`.
5. Hipótesis del aviso vencido / sesión del celular activa → se quitó el permiso del Roku:
   modo **"Permitir siempre"** para que conecte directo. El celular se volvió a conectar
   y esta vez lo hizo **sin preguntar**. La laptop siguió fallando igual.
6. **Intento 2 (16:04)**: modo "Permitir siempre". Log completo en §5.2. **Idéntico** al intento 1.
7. Hipótesis dnsmasq (NetworkManager usa dnsmasq para la red compartida/DHCP del grupo P2P)
   → verificado: **`dnsmasq 2.93-1` sí está instalado**. Descartado.
8. Pendiente (no hecho aún): probar con la Sony KD-65X730F; revisar en qué banda está la
   laptop (`iw dev wlp1s0 link`, 5 GHz vs 2.4 GHz); correr `journalctl -u NetworkManager -f`
   y `sudo journalctl -u wpa_supplicant -f` durante un intento; ver la IP de la interfaz P2P
   mientras conecta (`ip addr show p2p-wlp1s0-0`).

## 5. Logs (filtrados: solo líneas `Gnd-*`; se quitó el ruido `Gdk-DEBUG` de portal settings)

Comando: `G_MESSAGES_DEBUG=all gnome-network-displays`

### 5.1 Intento 1 — 15:58, Roku en modo "Preguntar", PID 5349

```
(gnome-network-displays:5349): Gnd-DEBUG: 15:58:26.065: GNOME Network Displays v0.99.0 started
(gnome-network-displays:5349): Gnd-DEBUG: 15:58:26.069: NdWindow: Creating portal session!
(gnome-network-displays:5349): Gnd-WARNING **: 15:58:26.070: NdWindow: Failed to start Avahi Client
(gnome-network-displays:5349): Gnd-WARNING **: 15:58:26.070: NdWindow: Error: Failed to create avahi client: El demonio no se está ejecutando
(gnome-network-displays:5349): Gnd-DEBUG: 15:58:26.073: NdPulseaudio: Querying sink info by name
(gnome-network-displays:5349): Gnd-DEBUG: 15:58:26.074: NdPulseaudio: Creating sink for: GNOME Network Displays
(gnome-network-displays:5349): Gnd-DEBUG: 15:58:26.075: NdPulseaudio: Module loaded, we are ready to grab audio!
(gnome-network-displays:5349): Gnd-DEBUG: 15:58:26.145: NdNMDeviceRegistry: Found a new Wi-Fi P2P device: iface=p2p-dev-wlp1s0, driver=(null), udi=/virtual/device/placeholder/1, state=30
(gnome-network-displays:5349): Gnd-DEBUG: 15:58:26.145: NdNMDeviceRegistry: Creating Wi-Fi P2P provider: iface=p2p-dev-wlp1s0, driver=(null), udi=/virtual/device/placeholder/1
(gnome-network-displays:5349): Gnd-DEBUG: 15:58:26.145: WFDP2PProvider: Discover is now set to 1
(gnome-network-displays:5349): Gnd-DEBUG: 15:58:26.145: WFDP2PProvider: Starting P2P discovery.
(gnome-network-displays:5349): Gnd-DEBUG: 15:58:26.149: NdNMDeviceRegistry: Got NMClient
(gnome-network-displays:5349): Gnd-DEBUG: 15:58:26.317: WFDP2PProvider: Started P2P discovery
(gnome-network-displays:5349): Gnd-DEBUG: 15:58:33.326: WFDP2PProvider: Found a new sink with peer "TV Duke" (D6:0A:DC:5A:74:94) on device 0x5559e222c0e0
(gnome-network-displays:5349): Gnd-DEBUG: 15:58:33.326: NdMetaProvider: Provider sink added cb
(gnome-network-displays:5349): Gnd-DEBUG: 15:58:33.326: NdWFDP2PSink: Adding P2P MAC D6:0A:DC:5A:74:94 to match list
(gnome-network-displays:5349): Gnd-DEBUG: 15:58:33.326: NdMetaProvider: Creating meta sink with new sink
(gnome-network-displays:5349): Gnd-DEBUG: 15:58:33.326: MetaSink: Priority sink updated. Priority: 100
(gnome-network-displays:5349): Gnd-DEBUG: 15:58:33.326: NdSinkList: Adding a sink
(gnome-network-displays:5349): Gnd-DEBUG: 15:58:33.329: WFDP2PProvider: Ignoring peer "moto g13 5577" (FE:51:C7:3C:63:7F) for now as it has no WFDIEs set
(gnome-network-displays:5349): Gnd-DEBUG: 15:58:33.329: WFDP2PProvider: Found a new sink with peer "Roku cuarto mama-TYU" (36:5E:08:40:AC:40) on device 0x5559e222c0e0
(gnome-network-displays:5349): Gnd-DEBUG: 15:58:33.329: NdMetaProvider: Provider sink added cb
(gnome-network-displays:5349): Gnd-DEBUG: 15:58:33.329: NdWFDP2PSink: Adding P2P MAC 36:5E:08:40:AC:40 to match list
(gnome-network-displays:5349): Gnd-DEBUG: 15:58:33.329: NdWFDP2PSink: Adding P2P MAC 36:5E:08:40:AC:40 to match list
(gnome-network-displays:5349): Gnd-DEBUG: 15:58:33.329: NdWFDP2PSink: Adding P2P MAC D6:0A:DC:5A:74:94 to match list
(gnome-network-displays:5349): Gnd-DEBUG: 15:58:33.329: NdMetaProvider: Creating meta sink with new sink
(gnome-network-displays:5349): Gnd-DEBUG: 15:58:33.329: MetaSink: Priority sink updated. Priority: 100
(gnome-network-displays:5349): Gnd-DEBUG: 15:58:33.329: NdSinkList: Adding a sink
(gnome-network-displays:5349): Gnd-DEBUG: 15:58:33.331: WFDP2PProvider: Found a new sink with peer "Streaming Stick -DR4" (36:5E:08:40:AC:3D) on device 0x5559e222c0e0
(gnome-network-displays:5349): Gnd-DEBUG: 15:58:33.331: NdMetaProvider: Provider sink added cb
(gnome-network-displays:5349): Gnd-DEBUG: 15:58:33.331: NdWFDP2PSink: Adding P2P MAC 36:5E:08:40:AC:3D to match list
(gnome-network-displays:5349): Gnd-DEBUG: 15:58:33.331: NdWFDP2PSink: Adding P2P MAC 36:5E:08:40:AC:3D to match list
(gnome-network-displays:5349): Gnd-DEBUG: 15:58:33.331: NdWFDP2PSink: Adding P2P MAC D6:0A:DC:5A:74:94 to match list
(gnome-network-displays:5349): Gnd-DEBUG: 15:58:33.331: NdWFDP2PSink: Adding P2P MAC 36:5E:08:40:AC:3D to match list
(gnome-network-displays:5349): Gnd-DEBUG: 15:58:33.331: NdWFDP2PSink: Adding P2P MAC 36:5E:08:40:AC:40 to match list
(gnome-network-displays:5349): Gnd-DEBUG: 15:58:33.331: NdMetaProvider: Creating meta sink with new sink
(gnome-network-displays:5349): Gnd-DEBUG: 15:58:33.331: MetaSink: Priority sink updated. Priority: 100
(gnome-network-displays:5349): Gnd-DEBUG: 15:58:33.331: NdSinkList: Adding a sink
(gnome-network-displays:5349): Gnd-DEBUG: 15:58:42.282: Created screencast session
(gnome-network-displays:5349): Gnd-DEBUG: 15:58:44.539: Got state change notification from streaming sink to state ND_SINK_STATE_ENSURE_FIREWALL
(gnome-network-displays:5349): Gnd-WARNING **: 15:58:44.543: codec list not initialized
(gnome-network-displays:5349): Gnd-WARNING **: 15:58:44.543: codec list not initialized
(gnome-network-displays:5349): Gnd-DEBUG: 15:58:44.543: WFDP2PProvider: Discover is now set to 0
(gnome-network-displays:5349): Gnd-DEBUG: 15:58:44.543: WFDP2PProvider: Stopping P2P discovery.
(gnome-network-displays:5349): Gnd-DEBUG: 15:58:44.545: NdFirewalld: Firewalld does not seem to be installed. Code will assume that no firewall will be configured.
(gnome-network-displays:5349): Gnd-DEBUG: 15:58:44.545: NdWfdP2PSink: Got firewall information
(gnome-network-displays:5349): Gnd-DEBUG: 15:58:44.546: Got state change notification from streaming sink to state ND_SINK_STATE_WAIT_P2P
(gnome-network-displays:5349): Gnd-DEBUG: 15:58:44.603: NdNMDeviceRegistry: P2P device state changed: p2p-dev-wlp1s0 (30 -> 40, reason: 0)
(gnome-network-displays:5349): Gnd-DEBUG: 15:58:44.603: WFDP2PProvider: Device state changed. It is now 40. Reason: 0
(gnome-network-displays:5349): Gnd-DEBUG: 15:58:44.603: NdNMDeviceRegistry: P2P device state changed: p2p-dev-wlp1s0 (40 -> 50, reason: 0)
(gnome-network-displays:5349): Gnd-DEBUG: 15:58:44.603: WFDP2PProvider: Device state changed. It is now 50. Reason: 0
(gnome-network-displays:5349): Gnd-DEBUG: 15:58:44.604: NdWfdP2PSink: Got P2P connection
(gnome-network-displays:5349): Gnd-DEBUG: 15:58:44.605: WfdMediaFactory: Checking profile: 0
(gnome-network-displays:5349): Gnd-DEBUG: 15:58:44.605: WfdMediaFactory: Found x264enc gst element.
(gnome-network-displays:5349): Gnd-DEBUG: 15:58:44.605: WfdMediaFactory: Found fdkaacenc gst element.
(gnome-network-displays:5349): Gnd-DEBUG: 15:58:44.605: WfdMediaFactory: Found mpegtsmux gst element.
(gnome-network-displays:5349): Gnd-DEBUG: 15:58:44.605: WfdMediaFactory: Found elements for media profile: 0
(gnome-network-displays:5349): Gnd-DEBUG: 15:58:44.605: Got state change notification from streaming sink to state ND_SINK_STATE_WAIT_SOCKET
(gnome-network-displays:5349): Gnd-DEBUG: 15:59:29.655: NdNMDeviceRegistry: P2P device state changed: p2p-dev-wlp1s0 (50 -> 120, reason: 11)
(gnome-network-displays:5349): Gnd-DEBUG: 15:59:29.656: WFDP2PProvider: Device state changed. It is now 120. Reason: 11
(gnome-network-displays:5349): Gnd-DEBUG: 15:59:29.657: WfdServer: Finalize
(gnome-network-displays:5349): Gnd-DEBUG: 15:59:29.657: WfdMediaFactory: Finalize
(gnome-network-displays:5349): Gnd-DEBUG: 15:59:29.657: Got state change notification from streaming sink to state ND_SINK_STATE_ERROR
(gnome-network-displays:5349): Gnd-DEBUG: 15:59:29.662: NdNMDeviceRegistry: P2P device state changed: p2p-dev-wlp1s0 (120 -> 30, reason: 0)
(gnome-network-displays:5349): Gnd-DEBUG: 15:59:29.662: WFDP2PProvider: Device state changed. It is now 30. Reason: 0
(gnome-network-displays:5349): Gnd-DEBUG: 15:59:34.176: WFDP2PProvider: Peer removed "36:5E:08:40:AC:3D" (Streaming Stick -DR4)
(gnome-network-displays:5349): Gnd-DEBUG: 15:59:34.176: WFDP2PProvider: Removing sink "36:5E:08:40:AC:3D" (Streaming Stick -DR4)
(gnome-network-displays:5349): Gnd-DEBUG: 15:59:34.176: NdMetaProvider: provider sink removed cb
(gnome-network-displays:5349): Gnd-DEBUG: 15:59:34.176: NdWFDP2PSink: Adding P2P MAC 36:5E:08:40:AC:3D to match list
(gnome-network-displays:5349): Gnd-DEBUG: 15:59:34.176: MetaSink: No usable sink is left, object has become invalid.
(gnome-network-displays:5349): Gnd-DEBUG: 15:59:34.177: NdMetaProvider: Removing empty meta sink
(gnome-network-displays:5349): Gnd-DEBUG: 15:59:34.177: NdSinkList: Removing a sink
(gnome-network-displays:5349): Gnd-DEBUG: 15:59:34.178: WFDP2PProvider: Peer removed "FE:51:C7:3C:63:7F" (moto g13 5577)
(gnome-network-displays:5349): Gnd-DEBUG: 15:59:34.178: WFDP2PProvider: Peer removed "D6:0A:DC:5A:74:94" (TV Duke)
(gnome-network-displays:5349): Gnd-DEBUG: 15:59:34.178: WFDP2PProvider: Removing sink "D6:0A:DC:5A:74:94" (TV Duke)
(gnome-network-displays:5349): Gnd-DEBUG: 15:59:34.179: NdMetaProvider: provider sink removed cb
(gnome-network-displays:5349): Gnd-DEBUG: 15:59:34.179: NdWFDP2PSink: Adding P2P MAC D6:0A:DC:5A:74:94 to match list
(gnome-network-displays:5349): Gnd-DEBUG: 15:59:34.179: MetaSink: No usable sink is left, object has become invalid.
(gnome-network-displays:5349): Gnd-DEBUG: 15:59:34.179: NdMetaProvider: Removing empty meta sink
(gnome-network-displays:5349): Gnd-DEBUG: 15:59:34.179: NdSinkList: Removing a sink
(gnome-network-displays:5349): Gnd-DEBUG: 15:59:44.186: WFDP2PProvider: Peer removed "36:5E:08:40:AC:40" (Roku cuarto mama-TYU)
(gnome-network-displays:5349): Gnd-DEBUG: 15:59:44.186: WFDP2PProvider: Removing sink "36:5E:08:40:AC:40" (Roku cuarto mama-TYU)
(gnome-network-displays:5349): Gnd-DEBUG: 15:59:44.186: NdMetaProvider: provider sink removed cb
(gnome-network-displays:5349): Gnd-DEBUG: 15:59:44.186: NdWFDP2PSink: Adding P2P MAC 36:5E:08:40:AC:40 to match list
(gnome-network-displays:5349): Gnd-DEBUG: 15:59:44.186: MetaSink: No usable sink is left, object has become invalid.
(gnome-network-displays:5349): Gnd-DEBUG: 15:59:44.186: NdMetaProvider: Removing empty meta sink
(gnome-network-displays:5349): Gnd-DEBUG: 15:59:44.187: NdSinkList: Removing a sink
```

### 5.2 Intento 2 — 16:04, Roku en modo "Permitir siempre", PID 5717

Mismo patrón que el intento 1. Diferencias: aparece el peer nuevo `KD-65X730F`
(Sony Bravia, E0:37:BF:8D:FC:F5) y la screencast session se crea antes del discovery
(16:04:33.487, el diálogo del portal se abrió primero).

```
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:28.374: GNOME Network Displays v0.99.0 started
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:28.378: NdWindow: Creating portal session!
(gnome-network-displays:5717): Gnd-WARNING **: 16:04:28.379: NdWindow: Failed to start Avahi Client
(gnome-network-displays:5717): Gnd-WARNING **: 16:04:28.379: NdWindow: Error: Failed to create avahi client: El demonio no se está ejecutando
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:28.382: NdPulseaudio: Querying sink info by name
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:28.382: NdPulseaudio: Creating sink for: GNOME Network Displays
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:28.383: NdPulseaudio: Module loaded, we are ready to grab audio!
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:28.454: NdNMDeviceRegistry: Found a new Wi-Fi P2P device: iface=p2p-dev-wlp1s0, driver=(null), udi=/virtual/device/placeholder/1, state=30
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:28.454: NdNMDeviceRegistry: Creating Wi-Fi P2P provider: iface=p2p-dev-wlp1s0, driver=(null), udi=/virtual/device/placeholder/1
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:28.454: WFDP2PProvider: Discover is now set to 1
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:28.454: WFDP2PProvider: Starting P2P discovery.
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:28.458: NdNMDeviceRegistry: Got NMClient
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:28.616: WFDP2PProvider: Started P2P discovery
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:33.487: Created screencast session
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:35.665: WFDP2PProvider: Found a new sink with peer "TV Duke" (D6:0A:DC:5A:74:94) on device 0x55ba8e3a3660
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:35.665: NdMetaProvider: Provider sink added cb
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:35.665: NdWFDP2PSink: Adding P2P MAC D6:0A:DC:5A:74:94 to match list
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:35.665: NdMetaProvider: Creating meta sink with new sink
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:35.666: MetaSink: Priority sink updated. Priority: 100
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:35.666: NdSinkList: Adding a sink
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:35.670: WFDP2PProvider: Found a new sink with peer "KD-65X730F" (E0:37:BF:8D:FC:F5) on device 0x55ba8e3a3660
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:35.670: NdMetaProvider: Provider sink added cb
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:35.670: NdWFDP2PSink: Adding P2P MAC E0:37:BF:8D:FC:F5 to match list
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:35.670: NdWFDP2PSink: Adding P2P MAC E0:37:BF:8D:FC:F5 to match list
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:35.670: NdWFDP2PSink: Adding P2P MAC D6:0A:DC:5A:74:94 to match list
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:35.670: NdMetaProvider: Creating meta sink with new sink
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:35.670: MetaSink: Priority sink updated. Priority: 100
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:35.670: NdSinkList: Adding a sink
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:35.672: WFDP2PProvider: Found a new sink with peer "Roku cuarto mama-TYU" (36:5E:08:40:AC:40) on device 0x55ba8e3a3660
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:35.672: NdMetaProvider: Provider sink added cb
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:35.672: NdWFDP2PSink: Adding P2P MAC 36:5E:08:40:AC:40 to match list
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:35.672: NdWFDP2PSink: Adding P2P MAC 36:5E:08:40:AC:40 to match list
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:35.673: NdWFDP2PSink: Adding P2P MAC D6:0A:DC:5A:74:94 to match list
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:35.673: NdWFDP2PSink: Adding P2P MAC 36:5E:08:40:AC:40 to match list
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:35.673: NdWFDP2PSink: Adding P2P MAC E0:37:BF:8D:FC:F5 to match list
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:35.673: NdMetaProvider: Creating meta sink with new sink
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:35.673: MetaSink: Priority sink updated. Priority: 100
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:35.673: NdSinkList: Adding a sink
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:35.675: WFDP2PProvider: Found a new sink with peer "Streaming Stick -DR4" (36:5E:08:40:AC:3D) on device 0x55ba8e3a3660
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:35.675: NdMetaProvider: Provider sink added cb
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:35.675: NdWFDP2PSink: Adding P2P MAC 36:5E:08:40:AC:3D to match list
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:35.675: NdWFDP2PSink: Adding P2P MAC 36:5E:08:40:AC:3D to match list
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:35.675: NdWFDP2PSink: Adding P2P MAC D6:0A:DC:5A:74:94 to match list
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:35.675: NdWFDP2PSink: Adding P2P MAC 36:5E:08:40:AC:3D to match list
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:35.675: NdWFDP2PSink: Adding P2P MAC E0:37:BF:8D:FC:F5 to match list
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:35.675: NdWFDP2PSink: Adding P2P MAC 36:5E:08:40:AC:3D to match list
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:35.675: NdWFDP2PSink: Adding P2P MAC 36:5E:08:40:AC:40 to match list
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:35.676: NdMetaProvider: Creating meta sink with new sink
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:35.676: MetaSink: Priority sink updated. Priority: 100
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:35.676: NdSinkList: Adding a sink
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:37.018: Got state change notification from streaming sink to state ND_SINK_STATE_ENSURE_FIREWALL
(gnome-network-displays:5717): Gnd-WARNING **: 16:04:37.021: codec list not initialized
(gnome-network-displays:5717): Gnd-WARNING **: 16:04:37.021: codec list not initialized
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:37.021: WFDP2PProvider: Discover is now set to 0
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:37.021: WFDP2PProvider: Stopping P2P discovery.
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:37.023: NdFirewalld: Firewalld does not seem to be installed. Code will assume that no firewall will be configured.
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:37.023: NdWfdP2PSink: Got firewall information
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:37.023: Got state change notification from streaming sink to state ND_SINK_STATE_WAIT_P2P
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:37.059: NdNMDeviceRegistry: P2P device state changed: p2p-dev-wlp1s0 (30 -> 40, reason: 0)
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:37.059: WFDP2PProvider: Device state changed. It is now 40. Reason: 0
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:37.059: NdNMDeviceRegistry: P2P device state changed: p2p-dev-wlp1s0 (40 -> 50, reason: 0)
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:37.059: WFDP2PProvider: Device state changed. It is now 50. Reason: 0
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:37.117: NdWfdP2PSink: Got P2P connection
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:37.117: WfdMediaFactory: Checking profile: 0
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:37.117: WfdMediaFactory: Found x264enc gst element.
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:37.117: WfdMediaFactory: Found fdkaacenc gst element.
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:37.117: WfdMediaFactory: Found mpegtsmux gst element.
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:37.117: WfdMediaFactory: Found elements for media profile: 0
(gnome-network-displays:5717): Gnd-DEBUG: 16:04:37.118: Got state change notification from streaming sink to state ND_SINK_STATE_WAIT_SOCKET
(gnome-network-displays:5717): Gnd-DEBUG: 16:05:22.656: NdNMDeviceRegistry: P2P device state changed: p2p-dev-wlp1s0 (50 -> 120, reason: 11)
(gnome-network-displays:5717): Gnd-DEBUG: 16:05:22.656: WFDP2PProvider: Device state changed. It is now 120. Reason: 11
(gnome-network-displays:5717): Gnd-DEBUG: 16:05:22.658: WfdServer: Finalize
(gnome-network-displays:5717): Gnd-DEBUG: 16:05:22.658: WfdMediaFactory: Finalize
(gnome-network-displays:5717): Gnd-DEBUG: 16:05:22.659: Got state change notification from streaming sink to state ND_SINK_STATE_ERROR
(gnome-network-displays:5717): Gnd-DEBUG: 16:05:22.662: NdNMDeviceRegistry: P2P device state changed: p2p-dev-wlp1s0 (120 -> 30, reason: 0)
(gnome-network-displays:5717): Gnd-DEBUG: 16:05:22.662: WFDP2PProvider: Device state changed. It is now 30. Reason: 0
(gnome-network-displays:5717): Gnd-DEBUG: 16:05:34.418: WFDP2PProvider: Peer removed "36:5E:08:40:AC:3D" (Streaming Stick -DR4)
(gnome-network-displays:5717): Gnd-DEBUG: 16:05:34.418: WFDP2PProvider: Removing sink "36:5E:08:40:AC:3D" (Streaming Stick -DR4)
(gnome-network-displays:5717): Gnd-DEBUG: 16:05:34.418: NdMetaProvider: provider sink removed cb
(gnome-network-displays:5717): Gnd-DEBUG: 16:05:34.418: NdWFDP2PSink: Adding P2P MAC 36:5E:08:40:AC:3D to match list
(gnome-network-displays:5717): Gnd-DEBUG: 16:05:34.418: MetaSink: No usable sink is left, object has become invalid.
(gnome-network-displays:5717): Gnd-DEBUG: 16:05:34.419: NdMetaProvider: Removing empty meta sink
(gnome-network-displays:5717): Gnd-DEBUG: 16:05:34.419: NdSinkList: Removing a sink
(gnome-network-displays:5717): Gnd-DEBUG: 16:05:44.429: WFDP2PProvider: Peer removed "36:5E:08:40:AC:40" (Roku cuarto mama-TYU)
(gnome-network-displays:5717): Gnd-DEBUG: 16:05:44.429: WFDP2PProvider: Removing sink "36:5E:08:40:AC:40" (Roku cuarto mama-TYU)
(gnome-network-displays:5717): Gnd-DEBUG: 16:05:44.429: NdMetaProvider: provider sink removed cb
(gnome-network-displays:5717): Gnd-DEBUG: 16:05:44.429: NdWFDP2PSink: Adding P2P MAC 36:5E:08:40:AC:40 to match list
(gnome-network-displays:5717): Gnd-DEBUG: 16:05:44.429: MetaSink: No usable sink is left, object has become invalid.
(gnome-network-displays:5717): Gnd-DEBUG: 16:05:44.430: NdMetaProvider: Removing empty meta sink
(gnome-network-displays:5717): Gnd-DEBUG: 16:05:44.430: NdSinkList: Removing a sink
(gnome-network-displays:5717): Gnd-DEBUG: 16:05:44.431: WFDP2PProvider: Peer removed "E0:37:BF:8D:FC:F5" (KD-65X730F)
(gnome-network-displays:5717): Gnd-DEBUG: 16:05:44.431: WFDP2PProvider: Removing sink "E0:37:BF:8D:FC:F5" (KD-65X730F)
(gnome-network-displays:5717): Gnd-DEBUG: 16:05:44.432: NdMetaProvider: provider sink removed cb
(gnome-network-displays:5717): Gnd-DEBUG: 16:05:44.432: NdWFDP2PSink: Adding P2P MAC E0:37:BF:8D:FC:F5 to match list
(gnome-network-displays:5717): Gnd-DEBUG: 16:05:44.432: MetaSink: No usable sink is left, object has become invalid.
(gnome-network-displays:5717): Gnd-DEBUG: 16:05:44.432: NdMetaProvider: Removing empty meta sink
(gnome-network-displays:5717): Gnd-DEBUG: 16:05:44.432: NdSinkList: Removing a sink
(gnome-network-displays:5717): Gnd-DEBUG: 16:05:44.433: WFDP2PProvider: Peer removed "D6:0A:DC:5A:74:94" (TV Duke)
(gnome-network-displays:5717): Gnd-DEBUG: 16:05:44.433: WFDP2PProvider: Removing sink "D6:0A:DC:5A:74:94" (TV Duke)
(gnome-network-displays:5717): Gnd-DEBUG: 16:05:44.433: NdMetaProvider: provider sink removed cb
(gnome-network-displays:5717): Gnd-DEBUG: 16:05:44.433: NdWFDP2PSink: Adding P2P MAC D6:0A:DC:5A:74:94 to match list
(gnome-network-displays:5717): Gnd-DEBUG: 16:05:44.433: MetaSink: No usable sink is left, object has become invalid.
(gnome-network-displays:5717): Gnd-DEBUG: 16:05:44.433: NdMetaProvider: Removing empty meta sink
(gnome-network-displays:5717): Gnd-DEBUG: 16:05:44.433: NdSinkList: Removing a sink
```

### 5.3 Lectura del log (lo que se ve)

Secuencia en ambos intentos, idéntica:

1. Discovery OK → encuentra "TV Duke".
2. `Created screencast session`.
3. `ND_SINK_STATE_ENSURE_FIREWALL` → firewalld no instalado (asume que no hay firewall).
   Dos warnings `codec list not initialized` (probablemente benignos: los codecs sí se
   encuentran después).
4. `ND_SINK_STATE_WAIT_P2P` → P2P device `30 -> 40 -> 50` → `Got P2P connection`.
5. Media profile 0 OK: `x264enc`, `fdkaacenc`, `mpegtsmux` encontrados.
6. `ND_SINK_STATE_WAIT_SOCKET` → aquí se queda **~45 segundos sin que pase nada**.
7. P2P device `50 -> 120, reason: 11` → `WfdServer: Finalize` →
   `ND_SINK_STATE_ERROR` → device `120 -> 30`.

Interpretación: el grupo P2P se forma (o al menos NM lo reporta como conectado),
pero el Roku **nunca establece la conexión RTSP** de vuelta al servidor WFD de la
laptop (puerto 7236). Tras ~45 s de espera, NetworkManager aborta la activación
(`config -> failed`, timeout) y la app marca ERROR.

## 6. Hipótesis descartadas

| Hipótesis | Por qué queda descartada |
|---|---|
| La tarjeta no soporta P2P | `iw list` muestra P2P-client / P2P-GO / P2P-device. |
| El Roku no se detecta | Aparece en discovery en ambos intentos. |
| El aviso "Preguntar" se vence sin aceptar | Se cambió a "Permitir siempre" y falló **idéntico**. |
| El celular seguía espejando y bloquea la sesión | El celular se conecta y desconecta bien; la laptop falla incluso con el Roku en "Permitir siempre" y sin el celular conectado. |
| Falta dnsmasq (NM lo usa para el DHCP del grupo P2P) | `pacman -Q dnsmasq` → `dnsmasq 2.93-1` instalado. |
| Faltan codecs | `x264enc`, `fdkaacenc`, `mpegtsmux` encontrados en el log. |
| El Roku está roto / su Miracast no sirve | El moto g13 se conecta al mismo Roku sin problema. |

## 7. Hipótesis pendientes (lo que falta revisar)

1. **Banda/canal del grupo P2P (5 GHz vs 2.4 GHz).** Varios Roku solo hacen Miracast
   en 2.4 GHz. Si la laptop está conectada a la red de 5 GHz, wpa_supplicant intenta
   formar el grupo P2P en ese canal y el Roku no lo usa. Revisar con:
   `iw dev wlp1s0 link` y, si es 5 GHz, conectarse a la red de 2.4 GHz y reintentar.
2. **La red compartida/DHCP del grupo P2P nunca levanta.** Aunque dnsmasq está instalado,
   no hay evidencia en el log de GND de que el handshake DHCP ocurra. Revisar durante un
   intento: `ip addr show p2p-wlp1s0-0` (¿la interfaz P2P tiene IP?) y el journal de NM.
3. **La negociación de Group Owner (GO) falla en silencio.** En un issue viejo de Roku
   (ver §8) aparecía `P2P-GO-NEG-FAILURE`. Revisar con:
   `journalctl -u NetworkManager -f` y `sudo journalctl -u wpa_supplicant -f`
   mientras se intenta conectar, buscando `P2P`, `GO`, `WPS`, `DHCP`.
4. **Bug de interoperabilidad Roku ↔ GNOME Network Displays 0.99.** Hay casos reportados
   con el log idéntico y sin resolución (ver §8).
5. **Firewall nftables/iptables bloqueando DHCP o el puerto RTSP 7236.**
   firewalld no está instalado, pero revisar reglas con `nft list ruleset` o `iptables -L`.
6. **Probar con la Sony KD-65X730F** (Bravia, Android TV) que apareció en el discovery.
   Si esa sí conecta, el problema es específico del Roku; si falla igual, es de la laptop.

## 8. Casos conocidos similares

- Arch Linux Forums, "Can't mirror screen to Roku TV using gnome-network-managers":
  https://bbs.archlinux.org/viewtopic.php?id=273901
  Mismo log (WAIT_SOCKET → ERROR tras ~45 s), mismo Roku, mismo Arch. Sin resolución
  en el hilo. El usuario concluye: "an IP link is being established but then timing out".
- GitHub benzea/gnome-network-displays, issue #44, "trying to connect to Roku 4":
  https://github.com/benzea/gnome-network-displays/issues/44
  Roku detectado, sin prompt en la TV, `P2P-GO-NEG-FAILURE status=2` en wpa_supplicant.
- Launchpad bug #1991029: "gnome-network-displays can't connect to Roku 3".
- Doc oficial de troubleshooting de GNOME Network Displays (sección "Network configuration
  and socket connection"): tras crear el grupo P2P, "both sides will configure their
  network. Then the TV will establish a connection to gnome-network-displays... Usually,
  NetworkManager will set up the network to be shared using dnsmasq. A local firewall
  might block DHCP requests/responses or prevent the later connection."

## 9. Datos que faltan (para completar el reporte)

- Modelo de la tarjeta Wi-Fi y driver: `lspci -k | grep -A3 -i network`.
- Banda actual: `iw dev wlp1s0 link`.
- Backend de Wi-Fi de NetworkManager: `wpa_supplicant` o `iwd`
  (iwd no soporta la API P2P de NM; si fuera iwd, el P2P ni arrancaría — pero aquí sí
  arranca, así que probablemente es wpa_supplicant; confirmarlo con
  `systemctl status wpa_supplicant` / `ps aux | grep -E "wpa_supplicant|iwd"`).
- Journal de NetworkManager y wpa_supplicant durante un intento (ver §7.3).
- Resultado de probar con la Sony KD-65X730F.

---

## 10. Causa raíz y solución definitiva (14–15 nov 2026)

El problema no tenía una única causa sino **cuatro fallos encadenados** entre servicios del sistema y código de `gnome-network-displays 0.99.0`:

### 10.1 Descubrimiento por mDNS / WFD MICE (`avahi-daemon`)
- Sobre Wi-Fi P2P puro, la negociación con TV Duke se atascaba en `ND_SINK_STATE_WAIT_SOCKET` hasta agotar el timeout de NetworkManager (~45 s, `reason: 11`).
- Sin embargo, TV Duke anuncia soporte de **WFD MICE (`_display._tcp`)** por mDNS en la red local (`X02900TP3L7E.local:7250`, IP `192.168.0.42`).
- En Arch Linux `avahi-daemon.service` estaba deshabilitado (`Failed to create avahi client: El demonio no se está ejecutando`). Al habilitar e iniciar `avahi-daemon`, GNOME Network Displays detectó TV Duke por WFD MICE (prioridad `200`) y pudo iniciar el diálogo de permiso y la sesión RTSP.
- Adicionalmente, en `src/nd-meta-sink.c` se añadió la fusión de sinks con `display-name` coincidente para evitar duplicados entre descubrimiento MICE y P2P, y en `src/nd-wfd-mice-provider.c` se inicializó `GError *error = NULL` y la terminación nula del buffer al leer mensajes de señalización.
- Para instalaciones limpias futuras en Arch Linux conviene asegurar `avahi-daemon.service` activo y opcionalmente desactivar mDNS en `systemd-resolved` (`/etc/systemd/resolved.conf.d/disable-mdns.conf` con `MulticastDNS=no`) para evitar competencia por el puerto UDP `5353`.

### 10.2 Desconexión a los ~0.5–1.5 s después de `PLAY` (Roku enviaba `TEARDOWN`)
Tras conectar y recibir el permiso en la tele, GNOME Network Displays entraba brevemente en streaming y el Roku regresaba al menú principal tras `RTSP TEARDOWN`. Al depurar el pipeline GStreamer con trazas reales y un harness local RTSP/MPEG-TS se detectó:

1. **Bloqueo post-`PLAY` de ~478 ms por `gst_pipeline_set_latency(..., 500 * GST_MSECOND)`** (`src/wfd/wfd-media-factory.c`): ese ajuste se aplicaba de forma global pensando en `openh264enc`, pero con `x264enc zerolatency` obligaba a `multiudpsink` a retener el envío UDP ~`478–518 ms` después de `PLAY`. El Roku agotaba su ventana de recepción inicial y cerraba la sesión. Restringir `gst_pipeline_set_latency(..., 500ms)` solo a `openh264enc` redujo el primer paquete UDP post-`PLAY` a `<120 ms` (`69–115 ms` en pruebas locales).
2. **Preroll lento y buffers desalineados**: `x264enc` se configuraba completamente hasta después del preroll de `SETUP` (causando buffering lookahead inicial); faltaba `pixel-aspect-ratio=1/1` en `wfd-sinkfilter` (produciendo SAR anamórfico `2049/2048` al escalar `1366x768 → 1920x1080`); `mpegtsmux` no tenía `latency` explícita (`25 ms`) ni `audio_pipeline` hacía `gst_element_sync_state_with_parent()`.
3. **Underflow sin signo en QoS** (`encoding_perf_handoff_cb`): `GstClockTime` sin signo generaba falsos eventos `GST_QOS_TYPE_UNDERFLOW` en el arranque (`qos` desactivado en escala/conversor/encoder y diferencia con signo `GST_CLOCK_DIFF`).
4. **Negociación y bitmask WFD**: en `src/wfd/wfd-client.c` estaba desactivada por `#if 0` la selección de resolución desde capacidades del sink (y faltaba `GST_RTSP_TEARDOWN` en `path_from_uri`), y en `src/wfd/wfd-video-codec.c` `cae_sup`, `vesa_sup` y `hh_sup` eran `guint16` en lugar de `guint32`, truncando resoluciones de bits altos al construir el descriptor M4.

### 10.3 Mejora de calidad de video (1080p@30 High Profile a 12 Mbps + Lanczos)
Con la conexión estable, la imagen se veía borrosa/comprimida por el límite original de `512 * 8 = 4096 kbps`, `speed-preset=1` (`ultrafast`), `vbv-buf-capacity=50`, escalado bilineal por defecto (`1366x768 → 1920x1080`) y `dct8x8=FALSE`/`cabac=FALSE` fijos incluso cuando el Roku acepta H.264 High Profile Level 4.0:

- En `src/wfd/wfd-media-factory.c`:
  - Límite de bitrate elevado de `4096 kbps` a **`12000 kbps`** (`12 Mbps`, verificado en vivo a ~12–12.97 Mbps con 0 paquetes perdidos).
  - `videoscale` con **`method=3` (Lanczos)** y `n-threads=2`; `videoconvert` con `n-threads=2`.
  - `x264enc` con `pass=0` (CBR), **`speed-preset=2` (`superfast`)**, `threads=2`, `vbv-buf-capacity=250`, y **`dct8x8=TRUE` / `cabac=TRUE`** cuando el codec negociado es `WFD_H264_PROFILE_HIGH` (respetando `sliced-threads=FALSE` por compatibilidad con `max_slice_num=0` del Roku).
- **Nota de uso sobre resolución**:
  - Al elegir **Monitor** en el portal de GNOME, se captura el panel de la laptop (`1366x768`) y se escala con Lanczos + `PAR 1:1` a `1920x1080`.
  - Al elegir **Pantalla virtual (Virtual Display)** en el portal de GNOME, GNOME renderiza directamente a **`1920x1080` nativo**.

### 10.4 Enrutamiento automático de audio a la TV y fix de crash al cerrar
`NdPulseaudio` (`src/nd-pulseaudio.c`) creaba el `module-null-sink` (`gnome_network_displays_gnome-ne`) como fuente para GStreamer, pero dejaba la salida predeterminada en las bocinas de la laptop (`alsa_output.pci-0000_00_1f.3.analog-stereo`).

- Se implementó `nd_pulseaudio_set_active(self, active)` conectado a los cambios de estado en `src/app/nd-window.c` y `src/stream/nd-stream.c`:
  - Al pasar a `ND_SINK_STATE_STREAMING`: guarda `prev_default_sink`, establece el null-sink como default en PipeWire/PulseAudio y mueve los `sink-input` activos (excepto `media.role == "event"`).
  - Al pasar a `ND_SINK_STATE_ERROR`, `ND_SINK_STATE_DISCONNECTED` o llamar a `nd_pulseaudio_unload`: restaura el `prev_default_sink` y devuelve los `sink-input` activos a las bocinas.
- Correcciones de concurrencia/memoria en `src/nd-pulseaudio.c`:
  - Señalización faltante (`pa_threaded_mainloop_signal`) en `nd_pulseaudio_unload_module_cb` y en `PA_CONTEXT_FAILED`/`PA_CONTEXT_TERMINATED`, y bloqueo correcto en `nd_pulseaudio_unload`.
  - Se corrigió un crash `SIGABRT` (`free(): invalid pointer`) al cerrar la ventana: `g_autofree gchar *sink_name` dentro de `case PA_CONTEXT_READY:` en `nd_pulseaudio_state_cb` carecía de llaves `{ }`, quedando en alcance durante `PA_CONTEXT_TERMINATED` (disparado al desconectar el contexto en `nd_pulseaudio_finalize`) sin haberse inicializado. Además se limpia `pa_context_set_state_callback` antes de `pa_context_disconnect`.

---

## 11. Archivos y empaquetado reproducible (`spiderman-2099-dotfiles`)

Todo queda guardado de forma reproducible dentro de `/home/spider-man/Proyectos/spiderman-2099-dotfiles`:

- **`packages/gnome-network-displays/PKGBUILD`**: PKGBUILD para Arch Linux basado en `0.99.0` que aplica el parche antes de compilar e instalar con `pacman`/`makepkg`.
- **`packages/gnome-network-displays/roku-miracast-audio-quality.patch`**: Parche unificado sobre los 10 archivos modificados (`src/app/nd-window.c`, `src/nd-meta-sink.c`, `src/nd-pulseaudio.c`, `src/nd-pulseaudio.h`, `src/nd-wfd-mice-provider.c`, `src/nd-wfd-mice-sink.c`, `src/stream/nd-stream.c`, `src/wfd/wfd-client.c`, `src/wfd/wfd-media-factory.c`, `src/wfd/wfd-video-codec.c`).
- **`install.sh`**: Instala las dependencias (`avahi`, `dnsmasq`, `iw`, `gst-plugin-pipewire`, `gst-rtsp-server`, plugins GStreamer, etc.), habilita `avahi-daemon`, configura `/etc/systemd/resolved.conf.d/disable-mdns.conf` para evitar conflictos mDNS y compila/instala el paquete `gnome-network-displays` parcheado en cualquier equipo nuevo.
- **`roku-miracast-debug.md`**: Copia actualizada de esta documentación técnica dentro del repositorio.

