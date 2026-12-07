# Operaciones iOS

## Cómo se prueba
- **Cada push** (`.github/workflows/ios.yml`): XcodeGen → compilar para simulador → pruebas unitarias. Unos 10 min. Sin capturas.
- **Capturas** (iPhone 16 Pro e iPad Pro 13", claro y noche + arranque): solo con *Run workflow* (`workflow_dispatch`, casilla "capturas") o con `[capturas]` en el mensaje del último commit. Se publican en la rama `ios-capturas` y se comentan en el PR.
- **Ver el resultado desde la sesión**: `gh api repos/ahermosilla-chl/lunacuento/actions/runs?branch=<rama>` y `.../jobs`; los registros están en el artefacto `registros-ios`.
- **Solo lo tocado** (solo en Mac; en la nube la verificación es el CI): `ios-nativo/scripts/gate.sh --only diseno,contenido`.

| Módulo | Comprobación (`gate.sh --only`) |
|---|---|
| contenido | `ContenidoTests`: JSON, 6 páginas ES/EN, ilustraciones, textos |
| diseno | `DisenoTests`: fuentes, paleta claro/noche, cielo |
| lector | `LectorTests` (F1): páginas, umbral del gesto, temporizador |
| dibujo | `DibujoTests` (F2): relleno por píxeles, herramientas |
| puzzle | `PuzzleTests` (F3): piezas, encaje, progreso |
| compras | `ComprasTests` (F4): StoreKit Testing, restaurar, bloqueo |
| app | compila la app para simulador |
| web | `npm run lint` + `npm run build` |

## Cierre de fase en la Mac (opcional)
Solo cuando el dueño esté en casa y quiera sentir el gesto. **No es requisito para fusionar**: el CI en la nube es la puerta.
```bash
brew install xcodegen   # una vez
cd ios-nativo && ./scripts/mac-gate.sh
```
Genera el proyecto, compila, corre las pruebas y abre el simulador en iPad Pro 13" con la app instalada para probar el gesto de pasar página.

## Instalar en tu iPad con Apple ID gratis (solo Mac)
Sin cuenta de pago ni TestFlight. Usa el **Personal Team** de tu Xcode y el identificador de pruebas `com.lunacuento.app.dev` (el `com.lunacuento.app` real no se toca).
```bash
brew install xcodegen   # una vez
cd ios-nativo && ./scripts/ipad.sh
```
- **Antes (una vez):** Xcode → Settings → Accounts → agrega tu Apple ID. Conecta el iPad con cable, desbloquéalo y toca *Confiar*.
- **Team ID:** el script lo lee de `DEVELOPMENT_TEAM` (`DEVELOPMENT_TEAM=ABCDE12345 ./scripts/ipad.sh`) o de `ios-nativo/Local.xcconfig` (línea `DEVELOPMENT_TEAM = ABCDE12345`; está en `.gitignore`). Si falta, intenta sugerir el de Xcode y pregunta si lo guarda ahí. **Nunca va al repo.**
- **Qué hace:** XcodeGen → detecta el iPad con `xcrun devicectl list devices` (si hay varios, pregunta cuál) → compila con firma automática → `devicectl device install app` → `devicectl device process launch`.
- **Si falla** imprime en español los pasos para: Modo de desarrollador (Ajustes → Privacidad y seguridad), confianza del certificado (Ajustes → General → VPN y gestión de dispositivos) y firma (cuenta, Team ID, límites del Apple ID gratis).
- **Límites del Apple ID gratis:** la app caduca a los 7 días (vuelve a correr el script), máximo 3 apps y 10 identificadores nuevos por semana. No hay compras dentro de la app reales; para probar StoreKit se usa el archivo StoreKit local (F4).
- Registros en `ios-nativo/build-dispositivo/` (ignorado por git).

## TestFlight
En pausa hasta que exista Apple Developer. Ver `docs/ios/DECISIONES.md`.

## Registro de builds
| Fecha | Fase / commit | Resultado | Notas |
|---|---|---|---|
| 2026-12-07 | F0 · `068f339` | verde (~13 min) | primera compilación en macOS |
| 2026-12-07 | F0 · `85f6320` | verde | texto de ayuda, calentamiento del simulador |
| 2026-12-07 | F0 · `1c60cde` | verde | ajustes de auditoría, cielo con la ilustración |
| 2026-12-07 | F0 · `2cb839c` | verde en el 3.er intento (~25 min con capturas) | encabezado legible, arranque real. Los 2 primeros intentos se cancelaron a los 15 min sin runner de macOS (cola de GitHub), sin ejecutar pasos: relanzar con `gh api -X POST repos/<repo>/actions/runs/<id>/rerun` |
| 2026-12-07 | F0 · PR #9 fusionado con rebase | — | main en `56e6b0d` |
