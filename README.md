# Tema CarPlay

App de iPhone para elegir colores, mensaje y foto, más tres widgets (Reloj, Mensaje, Foto) que usan ese tema
y se muestran en la pantalla de CarPlay (iOS 26 o posterior).

> Apple no deja que una app cambie el fondo de pantalla de CarPlay. Eso se elige en
> **Ajustes › General › CarPlay › (tu auto) › Fondo de pantalla**. Esta app personaliza los widgets.

## Estructura

```
app/
  project.yml          proyecto Xcode (XcodeGen), con la app y la extensión de widgets
  Comun/               código compartido: Tema, Ajustes, almacenamiento (App Group) y vistas de los widgets
  App/                 pantalla de configuración con vista previa en vivo + ícono
  Widgets/             extensión WidgetKit (Reloj, Mensaje, Foto)
.github/workflows/
  compilar.yml         compila en cada push (sin firmar)
  appstore.yml         archiva, firma con la clave de API y sube a TestFlight
firma/cargar_secretos.ps1
```

Identificadores: `mx.vazma.temacarplay`, `mx.vazma.temacarplay.widgets`, App Group `group.mx.vazma.temacarplay`.

## Publicar (igual que Maqueta Obra, desde Windows)

1. Sube este repositorio a GitHub y espera a que **Compilar** salga en verde.
2. Carga los secretos (la misma clave de API de App Store Connect que usas en Maqueta Obra):
   `powershell -ExecutionPolicy Bypass -File firma\cargar_secretos.ps1 -TeamId ... -KeyId ... -IssuerId ... -P8 ...\AuthKey_XXXX.p8`
3. Ejecuta **Actions › Subir a App Store › Run workflow**. La primera vez registra solos los identificadores y el App Group.
   Si la subida falla porque la app no existe, crea la app en App Store Connect (Apps › + › Nueva app) con el
   bundle ID `mx.vazma.temacarplay` y vuelve a lanzar el workflow.
4. Instala desde **TestFlight** en tu iPhone.
5. En el iPhone: **Ajustes › General › CarPlay › tu auto › Widgets** y agrega los de *Tema CarPlay*.
