# ¡Capicú! PR — Dominó de Marquesina (Android & iPhone Local)

<p align="center">
  <img src="assets/images/logo_capicu_pr.png" width="140" alt="¡Capicú! PR Logo" />
</p>

Juego de dominó doble 6 (2 vs 2) con el sistema de reglas y puntuación auténtico de Puerto Rico, mesa en cruz con racks de madera en los 4 lados, efectos de sonido reales (golpe de ficha en madera, *fregar las fichas*, *toc-toc* al pasar, fanfarrias de Capicú/Chuchazo y Tranque), diseñado en **Flutter** para jugar:

1. **Solo Offline (vs Bots inteligentes)** — Sin internet.
2. **Multijugador Local (Android ↔ iPhone)** — Conecta hasta 4 teléfonos usando el mismo Wi-Fi o el Hotspot de un celular, **sin servidores externos ni internet**. Si son 2 o 3 personas, los bots llenan los asientos vacíos automáticamente.

## Descargar APK para Android

- **[Descargar ¡Capicú! PR v1.1.0 (Android arm64)](https://github.com/arnaldovallellanes-cyber/domino-boricua/raw/main/releases/capicu-pr-v1.1.0-arm64.apk)**
  > Abre el enlace desde tu teléfono Android, descarga el archivo `.apk` y permite instalar apps de orígenes desconocidos cuando Android lo solicite.

---

## Sistema de puntos estilo Puerto Rico

Incluye 3 estilos preconfigurados y todos los bonos personalizables desde la mesa:

- **Clásico PR (200 pts):** Doble 6 abre la primera mano, turno hacia la derecha (contra las manecillas del reloj), **Capicú (+25)**, **Chuchazo 0-0 (+25)**, **Pase Corrido (+25)**, conteo de todas las pintas sobrantes en mesa y **Tranque** a la pareja con menos puntos.
- **Ponceño / Capicú (500 pts):** Meta a 500, **Capicú (+100)**, **Chuchazo (+100)**, **Pase Corrido (+25)**, **Primer Pase (+25)** y **Premios progresivos** por las primeras 4 manos (`+25`, `+50`, `+75`, `+100`).
- **Rápido (100 pts):** Partidas cortas con bonos clásicos de +25.
- **La Libreta Boricua:** Historial mano por mano, marcador en vivo y celebración de **¡Chiva / Zapatero!** cuando una pareja gana dejando a la otra en 0.

---

## Cómo conectar Android e iPhone localmente (sin internet)

1. Conecta todos los teléfonos (Android y/o iPhone) al **mismo Wi-Fi** o activa el **Hotspot móvil** en uno de los celulares y conecta los demás.
2. En el teléfono anfitrión, toca **Crear Mesa**. El app levanta un servidor WebSocket local (`puerto 45454`) y anuncia la mesa por UDP (`puerto 45455`), mostrando también su **IP local** y código de sala.
3. En los demás teléfonos (Android o iPhone), toca **Unirse a Mesa**:
   - La mesa aparece automáticamente en **Mesas detectadas cerca**, o
   - Si el Hotspot bloquea broadcast UDP, escribe la **IP local** del anfitrión y toca **Conectar**.
4. Cada jugador puede tocar cualquier asiento libre para elegir pareja (**Nosotros** vs **Ellos**). Al iniciar, cada teléfono solo recibe sus propias fichas (las de los demás quedan ocultas).

---

## Comandos de compilación y pruebas

```bash
# Ejecutar análisis estático y pruebas (motor de reglas + multijugador local WebSocket)
flutter analyze
flutter test

# Compilar APK para Android
flutter build apk --release
# Salida: build/app/outputs/flutter-apk/app-release.apk

# Compilar para iPhone (en macOS con Xcode)
flutter build ios --release
```

Los permisos de red local ya están preconfigurados tanto en Android (`android/app/src/main/AndroidManifest.xml`) como en iOS (`ios/Runner/Info.plist`: `NSLocalNetworkUsageDescription`, `NSBonjourServices` y `NSAllowsLocalNetworking`).
