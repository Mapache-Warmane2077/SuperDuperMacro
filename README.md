# Super Duper Macro

**Español** · [English](README_EN.md)　|　[Descargar v2.0.0](https://github.com/Mapache-Warmane2077/SuperDuperMacro/releases/download/v2.0.0/SuperDuperMacro_2.0.0.zip) · [Notas de la versión](https://github.com/Mapache-Warmane2077/SuperDuperMacro/releases/tag/v2.0.0) · [Custom Lua](#custom-lua) · [Historial de cambios](CHANGELOG.md)

Si una macro ya no cabe en el editor de WoW, puedes seguir escribiéndola en Super Duper Macro. Abre `/sdm` para organizar tus macros en carpetas, compartirlas entre personajes o guardar scripts Lua.

Esta versión está pensada para **Wrath of the Lich King 3.3.5a** (compilación 12340, interfaz 30300). Funciona por sí sola.

## Instalación

1. Descarga [SuperDuperMacro_2.0.0.zip](https://github.com/Mapache-Warmane2077/SuperDuperMacro/releases/download/v2.0.0/SuperDuperMacro_2.0.0.zip) y extrae la carpeta `SuperDuperMacro` en `Interface/AddOns`. Si ya la tenías instalada, sustituye la carpeta anterior.
2. Comprueba que el archivo quede en `Interface/AddOns/SuperDuperMacro/SuperDuperMacro.toc`. El ZIP ya tiene el nombre de carpeta correcto.

## Tu primera macro

Pulsa **Nuevo** y elige **Macro de botón** si quieres colocarla en la barra de acción. Para llamar a una macro desde otra, elige **Macro flotante**. El botón **Uso** te muestra el comando exacto para la entrada seleccionada.

Elige **Global** para usarla con todos tus personajes o **Por personaje** para guardarla solo con el actual.

### ¿Por qué se desactiva Guardar?

En las macros, el límite es de **1023 bytes por línea**. Una macro de 4000 bytes puede guardarse si cada línea respeta ese límite. El contador te indica qué línea es la más larga y cuántos bytes le quedan. Las tildes y otros caracteres pueden ocupar más de un byte.

El ajuste de texto en pantalla no crea un salto de línea. Mantén cada `/castsequence` en una sola línea. Si te pasas del límite, el borrador se conserva para que puedas corregirlo.

## Custom Lua

Un script puede hacer algo una vez, como consultar tu objetivo, o quedarse atento a lo que ocurre en el juego. Vamos a crear una alerta que te avise en pantalla cuando tu vida baje del **30 %**. La activas una vez y el cliente se encarga de avisar al script cuando cambia tu salud.

### Crear la alerta de vida

1. Escribe `/sdm` y elige **Nuevo → Script Lua**.
2. Selecciona **Global** para tenerlo disponible con todos tus personajes o **Por personaje** para guardarlo solo con el actual.
3. Llámalo `AlertaVida` y pulsa **Crear**.
4. Pega este código en el editor, sin añadir `/run` al principio.

```lua
local umbral = 30
SDM_LowHealthAlert = SDM_LowHealthAlert or CreateFrame("Frame")
local f = SDM_LowHealthAlert

if f.sdmEnabled then
    f:UnregisterEvent("UNIT_HEALTH")
    f.sdmEnabled = false
    UIErrorsFrame:AddMessage("Alerta desactivada", 1, 0.8, 0.2, 1)
    return
end

local avisado = false
local function revisar()
    local vida = UnitHealth("player")
    local maxima = UnitHealthMax("player")
    local baja = vida > 0 and vida * 100 < maxima * umbral
    if baja and not avisado then
        UIErrorsFrame:AddMessage("¡Vida baja!", 1, 0.1, 0.1, 1)
    end
    avisado = baja
end

f:SetScript("OnEvent", function(self, evento, unidad)
    if unidad == "player" then revisar() end
end)
f:RegisterEvent("UNIT_HEALTH")
f.sdmEnabled = true
UIErrorsFrame:AddMessage("Alerta activada", 0.2, 1, 0.4, 1)
revisar()
```

### Probarla y ponerla en la barra

Usa `/sdm check` para revisar la sintaxis y `/sdm preview` para ver las líneas numeradas. Pulsa **Guardar**. Comprobar y guardar el código no lo ejecuta.

Escribe `/sdm run AlertaVida` en el chat. Verás **Alerta activada**. Si ya estás por debajo del umbral, el aviso aparecerá en ese momento. Repite el comando para apagarla. Tras un `/reload` o al volver a entrar al juego, el script sigue guardado y tendrás que activarlo de nuevo.

Si prefieres usar un botón, crea una **Macro de botón** llamada `Aviso`, guarda esta única línea y arrastra la macro a la barra de acción.

```text
/sdm run AlertaVida
```

El botón **Uso** te muestra cómo llamar al script seleccionado. Desde otro script Lua puedes usar `sdm_RunScript("AlertaVida")`.

### Cómo funciona

El script crea un objeto que recibe el evento `UNIT_HEALTH`. Solo comprueba tu propia vida. Si pasas del 35 % al 28 %, avisa una vez. Si sigues bajando al 20 %, guarda silencio. Al recuperar el 30 % o más, queda listo para avisarte de otra caída.

Para cambiar el límite al 40 %, apaga la alerta, cambia la primera línea a `local umbral = 40`, guarda y vuelve a activarla. Puedes probarla con un valor alto mientras estés fuera de peligro.

### Qué más puedes hacer

- **Preparar una banda.** Cuenta las pociones o los componentes que llevas en las bolsas y muestra lo que te falta al pulsar un botón.
- **Vigilar beneficios.** Avisa cuando pierdas un beneficio concreto o esté a punto de agotarse.
- **Personalizar la interfaz.** Dibuja una barra de recursos o cambia el color de un indicador al cruzar un umbral.
- **Consultar el objetivo.** Guarda este segundo ejemplo como `Objetivo` y ejecútalo con `/sdm run Objetivo`. El mensaje solo aparece en tu chat.

```lua
local nombre = UnitName("target")
print(nombre and ("Objetivo actual: " .. nombre) or "Sin objetivo")
```

Estos ejemplos son ideas para tus propios scripts. El addon no los activa por defecto. El límite de 1023 bytes por línea de las macros no se aplica a los scripts Lua. Las restricciones de WoW siguen vigentes. Una alerta puede avisarte de que necesitas curarte, pero no lanzar la cura por ti.

### Si algo falla

- **No encuentra el script.** Revisa las mayúsculas del nombre y comprueba que esté disponible para el personaje actual.
- **Guardar está desactivado.** Corrige el error de sintaxis indicado y vuelve a usar `/sdm check`.
- **El código pasa la comprobación, pero falla al ejecutarlo.** La comprobación revisa la sintaxis. Una función inexistente o un dato inesperado pueden provocar errores durante la ejecución.
- **No ves el aviso.** Comprueba que esté activado y que tu interfaz muestre los mensajes de `UIErrorsFrame`. Si acabas de editarlo, apágalo y vuelve a encenderlo para cargar los cambios.

Ejecuta solo código de confianza. La alerta se probó con eventos simulados en Lua 5.1 y 5.3, sin verificar su aspecto dentro del juego.

## Comandos

| Comando | Qué hace |
| --- | --- |
| `/sdm` | Abre o cierra el editor. |
| `/sdm tools` | Abre las herramientas. |
| `/sdm check` | Revisa el borrador sin guardarlo. |
| `/sdm preview` | Muestra el código con colores y números de línea. |
| `/sdm run Nombre` | Ejecuta un script guardado. |
| `/sdm test` | Ejecuta una comprobación básica del addon. |
| `/sdm report` | Abre el informe técnico local. |
| `/sdm errors` | Permite gestionar la captura de errores. |

## Idiomas y soporte

El addon detecta el idioma del cliente. Incluye español, inglés, alemán, francés, ruso, coreano, chino simplificado, chino tradicional y portugués de Brasil.

Si [informas de un problema](https://github.com/Mapache-Warmane2077/SuperDuperMacro/issues), indica los pasos para reproducirlo, el idioma del cliente y si usas ElvUI o AddOnSkins. Puedes copiar el informe de `/sdm report`. **No compartas el archivo de SavedVariables**. Contiene tus macros y scripts.

## Créditos

**hypehuman** creó Super Duper Macro. [El Mapache Warmane](https://github.com/Mapache-Warmane2077) mantiene esta versión para WotLK. **Astra 6.3** (alias de [Codex](https://github.com/codex)) colaboró en la documentación y las pruebas locales.
