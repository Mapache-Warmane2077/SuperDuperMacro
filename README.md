# Super Duper Macro

**Español** · [English](README_EN.md)　|　[Descargar v2.0.0](https://github.com/Mapache-Warmane2077/SuperDuperMacro/releases/download/v2.0.0/SuperDuperMacro_2.0.0.zip) · [Notas de la versión](https://github.com/Mapache-Warmane2077/SuperDuperMacro/releases/tag/v2.0.0)

Si una macro ya no cabe en el editor de WoW, puedes seguir escribiéndola en Super Duper Macro. Abre `/sdm` para organizar tus macros en carpetas, compartirlas entre personajes o guardar scripts Lua.

Esta versión está pensada para **Wrath of the Lich King 3.3.5a** (compilación 12340, interfaz 30300). Funciona por sí sola.

## Instalación

1. Cierra WoW. Si vas a actualizar, haz una copia de `WTF` y de la carpeta anterior de `SuperDuperMacro`. Conserva tus variables guardadas.
2. Descarga [SuperDuperMacro_2.0.0.zip](https://github.com/Mapache-Warmane2077/SuperDuperMacro/releases/download/v2.0.0/SuperDuperMacro_2.0.0.zip) y extrae la carpeta `SuperDuperMacro` en `Interface/AddOns`. Si ya la tenías instalada, sustituye la carpeta anterior.
3. Comprueba que el archivo quede en `Interface/AddOns/SuperDuperMacro/SuperDuperMacro.toc`. El ZIP ya tiene el nombre de carpeta correcto.
4. Habilita el addon en la selección de personaje. Si participaste en las pruebas, desactiva `SuperDuperMacro_DevTools`. Entra al juego y escribe `/sdm`.

## Tu primera macro

Pulsa **Nuevo** y elige **Macro de botón** si quieres colocarla en la barra de acción. Para llamar a una macro desde otra, elige **Macro flotante**. El botón **Uso** te muestra el comando exacto para la entrada seleccionada.

Elige **Global** para usarla con todos tus personajes o **Por personaje** para guardarla solo con el actual.

### ¿Por qué se desactiva Guardar?

En las macros, el límite es de **1023 bytes por línea**. Una macro de 4000 bytes puede guardarse si cada línea respeta ese límite. El contador te indica qué línea es la más larga y cuántos bytes le quedan. Las tildes y otros caracteres pueden ocupar más de un byte.

El ajuste de texto en pantalla no crea un salto de línea. Mantén cada `/castsequence` en una sola línea. Si te pasas del límite, el borrador se conserva para que puedas corregirlo.

### Probar un script Lua

En **Nuevo → Script Lua**, crea una entrada llamada `Saludo` y escribe lo siguiente.

```lua
print("Hola desde SDM")
```

Comprueba la sintaxis con `/sdm check`, guarda y escribe `/sdm run Saludo`. El nombre distingue mayúsculas y minúsculas. Comprobar o guardar un script no lo ejecuta. Ejecuta solo código de confianza.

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
