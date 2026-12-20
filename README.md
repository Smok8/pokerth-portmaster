# 🃏 PokerTH para PortMaster

📸 **Capturas del port (640×480):**

![Mesa](screenshots/mesa.png)
![Menú](screenshots/menu.png)
![Configuración](screenshots/configuracion.png)

![Mesa QML de PokerTH](https://raw.githubusercontent.com/pokerth/pokerth/0155543593f38ee9f9a1bf48cd28787f688219b0/data/gfx/qml/table/default/preview.png)

El clásico **Texas Hold'em libre** contra bots, en español, sin dinero
real ni anuncios, en tu consola PortMaster. Port de **Smok** del cliente
QML moderno de [PokerTH](https://www.pokerth.net) **2.1.12**
([código upstream](https://github.com/pokerth/pokerth), AGPL-3.0),
con Qt 6.8 empaquetado y la operación completa de teclado del cliente
traducida al mando con foco visible.

📸 Imagen de mesa del cliente QML enlazada del
[repo oficial de PokerTH](https://github.com/pokerth/pokerth)
(preview del tema de mesa por defecto, AGPL-3.0). Las capturas
reales del port a 640×480 van dentro del zip de la release
(`cover.png` y `screenshot.png` en la raíz del paquete).

## ✅ Estado

- **v1.8 confirmada en RG40XX H** (H700, Mali-G31, 1 GB RAM, 640×480,
  Knulli) el 2026-12-18: partida local contra bots perfecta.
- De serie: **español**, tema oscuro, efectos reducidos, partida local
  de **6 jugadores (tú + 5 bots)**, motor de IA 4. Todo cambiable en
  los ajustes del juego.
- Recorte de estilos incluido: 5 mesas, 4 mazos, 6 reversos.
- ⚠️ **LAN y online existen en el cliente pero no están probados en
  consola**: no se promete que funcionen. Lo probado es la partida
  local contra bots.
- Primer arranque: puede necesitar red para que PortMaster descargue
  el runtime WestonPack (`weston_pkg_0.2`).

## 📥 Instalación

1. Descarga `pokerth-portmaster-v1.8.zip` de la
   [release v1.8](../../releases) de este repo.
2. Copia el zip en `ports/autoinstall/` de tu tarjeta y abre
   PortMaster: lo instala solo. (O descomprime `PokerTH.sh` y la
   carpeta `pokerth/` en `ports/`.)
3. Ábrelo desde el menú de ports y elige **«Iniciar partida local»**.
   ¡A repartir!

MD5 del zip v1.8: `e14fefb19b474de5323bb50776ff54f5` ·
SHA-256: `58b53aef84a01b646f6ad91f9aa3a4facf2a8fec55dc1a354cdc3ec50bc4a841`
(135.477.704 bytes).

## 🎮 Controles (rótulos físicos de la consola)

El cliente QML no tiene mando nativo: se maneja con su operación de
teclado (foco visible) traducida por gptokeyb. En las H700 la **B está
al sur** y X/Y van intercambiados respecto a Xbox; la tabla refleja
los rótulos reales de la consola.

### 🧭 Menús
| Botón | Acción |
|---|---|
| Cruceta / stick izquierdo ↑↓ | Mover el foco (marco amarillo) |
| **A** | Confirmar |
| **B** / Start | Atrás / cerrar |
| R1 / L1 | Foco siguiente / anterior |
| Select | Ajustes |

### ⚙️ Configurar partida
| Botón | Acción |
|---|---|
| Cruceta ↑↓ | Mover el foco; el scroll sigue al foco |
| Cruceta ←→ | Cambiar el valor enfocado |
| **A** | Confirmar / empezar |

### 🃏 En la mesa
| Botón | Acción |
|---|---|
| Cruceta ←→ | Ajustar la cantidad de apuesta preparada |
| Cruceta ↑↓ | Ajustar la cantidad en pasos grandes |
| **X** | Pasar / igualar |
| **Y** | Retirarse |
| R2 | Apostar / subir la cantidad preparada |
| L2 | All-in |
| Stick derecho + R3 | Cursor de ratón + clic (respaldo) |
| Select + Start | Salir del port |

## 🔧 Ajustes editables

- **En el juego**: idioma, jugadores/bots (hasta 10), motor de IA
  (clásico o motor 4), ciegas, velocidad, tema de mesa/mazo/reverso,
  sonido. La configuración vive en `pokerth/home/.pokerth/config.xml`
  y sobrevive a reinstalar encima.
- **En `PokerTH.sh`**: `POKERTH_GL` (capa GL de WestonPack,
  `crusty_x11egl` de serie desde v1.7; si cae al arrancar reintenta
  solo `crusty_glx_gl4es` ocultando el plugin EGL de Qt),
  `POKERTH_XCB_GL` (`xcb_egl` de serie) y `POKERTH_RENDER`
  (`opengl` de serie; `software` solo diagnóstico: corre pero no
  presenta, pantalla negra).
- Log de arranque: `pokerth/log.txt`. Si algo falla, es lo primero
  que hay que mirar.

## 🛠️ Cómo se hizo

- [COMO-SE-HIZO.md](COMO-SE-HIZO.md) — historia completa por versión
  (v1→v1.8): decisiones, fallos de arranque en Knulli y cómo se
  cazaron, pruebas por capa y qué queda sin probar.
- [BUILD.md](BUILD.md) — reproducir la compilación aarch64 y el
  empaquetado.
- [patches/portmaster.patch](patches/portmaster.patch) — parches QML
  sobre upstream 2.1.12; [port/](port/) — lanzador, `port.json` y
  mapeo gptokeyb; [scripts/](scripts/) — build, bundle y tests.

## ⚖️ Licencia y créditos

- PokerTH: **AGPL-3.0** (ver [LICENSE](LICENSE)); código fuente
  completo en https://github.com/pokerth/pokerth (tag `v2.1.12`) más
  el parche de este repo. Permiso adicional OpenSSL §7 en cabeceras
  upstream.
- Arte, sonidos y fuentes: licencias propias auditadas en
  `pokerth/data/data-copyright.txt` dentro del zip (mazos
  default/default4c LGPL-3.0, DejaVu libre, sonidos/avatares donados,
  etc.). Los temas con IP de terceros más clara quedaron fuera del
  recorte.
- Qt 6.8 (Debian): LGPL-3.0/GPL, textos en `pokerth/licenses/` del zip.
- Port para PortMaster: **Smok**. Sin afiliación con el proyecto
  PokerTH. Sin dinero real: es póker libre contra bots.
