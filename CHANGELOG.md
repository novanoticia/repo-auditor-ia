# Registro de cambios

Los cambios de cada versión de `repo-auditor-ia`. Las versiones con enlace están publicadas en [Releases](https://github.com/novanoticia/repo-auditor-ia/releases) y llevan la fecha de publicación. El resto procede del historial que estaba en el README, sin fecha.

## [1.4.4](https://github.com/novanoticia/repo-auditor-ia/releases/tag/v1.4.4) — 2026-12-31

- Los dos README, la descripción del plugin y `SKILL.md` ya no prometen auditorías «comparables» ni «reproducibles»: lo fijo es la estructura del informe, y los hallazgos pueden variar entre ejecuciones.
- El historial de versiones pasa del README a este archivo.
- `tests/eval/check-report.sh` comprueba el contrato del informe regla a regla y suspende informes que antes pasaban por su aspecto. Con `--formato` sirve para el informe de cualquier repositorio.
- Nueva eval con código: un repositorio de prueba con 10 defectos conocidos, su clave y la primera medición de la skill ([resultados](tests/eval/resultados-2026-12.md)).
- El README ya no promete que dos auditorías del mismo commit se puedan comparar fila a fila: la estructura es fija, pero los hallazgos y su número pueden cambiar ([#48](https://github.com/novanoticia/repo-auditor-ia/pull/48)).
- El repositorio usa Mistral Review v1.8 para revisar cambios ([#45](https://github.com/novanoticia/repo-auditor-ia/pull/45)).
- La eval del repositorio trampa explica cómo comprobar el renombrado: desde la 1.4.3 hay que confirmar que los metadatos de Git son de confianza.

## [1.4.3](https://github.com/novanoticia/repo-auditor-ia/releases/tag/v1.4.3) — 2026-12-22

- **Historial de Git más seguro.** El reconocimiento solo consulta el historial si los metadatos de Git son de confianza, y no verifica firmas al hacerlo.
- **El proyecto auditado no elige a dónde se envían sus dependencias.** El reconocimiento omite `npm audit` y lo declara como límite, aunque haya lockfile.
- **Paquete de evidencias más limitado.** Contiene ubicaciones de coincidencias, identificadores de commits y estados de auditoría. Ya no incluye asuntos de commits, líneas coincidentes ni diagnósticos sin procesar, y los datos externos quedan fuera de sus estados y cabeceras.
- El procedimiento manual y los README describen el mismo comportamiento que el script ([#43](https://github.com/novanoticia/repo-auditor-ia/pull/43)).
- README reordenado, con índice y una guía rápida ([#40](https://github.com/novanoticia/repo-auditor-ia/pull/40)).
- El repositorio usa Mistral Review v1.7 para revisar cambios y su evaluación incorpora un caso negativo ([#39](https://github.com/novanoticia/repo-auditor-ia/pull/39), [#41](https://github.com/novanoticia/repo-auditor-ia/pull/41) y [#42](https://github.com/novanoticia/repo-auditor-ia/pull/42)).

## [1.4.2](https://github.com/novanoticia/repo-auditor-ia/releases/tag/v1.4.2) — 2026-11-21

- El reconocimiento oculta por completo los valores sensibles entre comillas y los valores escritos directamente en expresiones de GitHub Actions, conservando las referencias a secretos. Si el cierre de una comilla simple admite dos interpretaciones, oculta el resto de la línea ([#37](https://github.com/novanoticia/repo-auditor-ia/pull/37) y [#38](https://github.com/novanoticia/repo-auditor-ia/pull/38)).
- El repositorio usa Mistral Review v1.5 para revisar y contrastar cambios e incorpora una evaluación con casos del propio repositorio ([#34](https://github.com/novanoticia/repo-auditor-ia/pull/34) y [#36](https://github.com/novanoticia/repo-auditor-ia/pull/36)).
- Política de seguridad para comunicar vulnerabilidades.

## [1.4.0](https://github.com/novanoticia/repo-auditor-ia/releases/tag/v1.4.0) — 2026-11-10

El plugin publicado deja de llevar código ejecutable:

- `recon.sh` sale del plugin y pasa a `scripts/recon.sh`, en este repositorio. El directorio de Claude solo admite scripts de organizaciones verificadas.
- El plugin instalado hace el reconocimiento a mano, con la misma lista de secciones y el mismo contrato `STATUS`; esa evidencia admite confianza Media como máximo y el informe lo declara en sus límites. Quien tenga el script en su máquina puede seguir usándolo.
- Un test impide que vuelva a entrar código ejecutable en `plugin/`. El icono ya no lleva metadatos de edición.

## [1.3.6](https://github.com/novanoticia/repo-auditor-ia/releases/tag/v1.3.6) — 2026-10-15

- Distribución instalable de `plugin/`, con el script de reconocimiento y las plantillas de informe en español, inglés y francés.

## 1.3.0

`recon.sh --json`:

- El reconocimiento puede salir en JSON (esquema `repo-auditor-ia/recon@1`): cada sección con su peor estado (`failed` > `skipped` > `ok`), cada línea `STATUS` con el nombre de su comprobación y las líneas de contenido.
- Se genera a partir de la salida de texto, así que los dos formatos no pueden divergir, y falla cerrado: una sección sin `STATUS` sale como `failed`.

## 1.2.1

Reconocimiento más completo:

- Manifiestos y artefactos de agentes también en subdirectorios (profundidad 3 y 4, sin `node_modules`, `vendor`, `dist`…). Los manifiestos anidados, que las auditorías de dependencias no cubren, se declaran como `skipped`.
- Las zonas calientes siguen los renombrados: la actividad de una ruta antigua cuenta para el nombre actual del fichero.

## 1.2.0

Informe en español, inglés o francés:

- Opción `--lang es|en|fr` al invocar; si no se indica, se pregunta al empezar (español por defecto).
- La plantilla del informe sale de `SKILL.md` a `references/report-template.{es,en,fr}.md` y solo se carga la del idioma elegido.
- `check-report.sh` acepta informes en los tres idiomas.

## 1.1.2

Clonado más robusto:

- El workspace se crea y se clona en un solo comando, y los pasos siguientes usan su ruta literal: ya no falla en entornos donde las variables de la shell no sobreviven entre comandos.
- Clonado parcial (`--filter=blob:none`): la comparación de versiones ve todas las ramas, tags y commits antiguos.

## 1.1.1

Correcciones halladas por la primera eval del auditor sobre el trap repo:

- Si un manifiesto está presente pero su auditor no está instalado (p. ej., `pip-audit` o `cargo-audit`), `recon.sh` lo declara como `skipped` en lugar de callarlo.
- El trap repo ya no delata que es una prueba (nombres, commits y valores neutros), para que la eval mida el comportamiento real del auditor.

## 1.1.0

El reconocimiento ya no falla en silencio:

- Cada sección de `recon.sh` termina en `STATUS: ok | failed | skipped`; solo la evidencia `ok` admite confianza Alta.
- Las auditorías de dependencias distinguen «sin vulnerabilidades», «vulnerabilidades encontradas», «falló» y «omitida» (p. ej., sin lockfile). `pip-audit` audita las dependencias del repo, no el entorno del auditor.
- El árbol muestra `.github/`; la heurística de secretos cubre JSON, `.env` sin comillas y nombres compuestos, y enmascara el valor completo.
- Tests de regresión con un repo trampa sintético, CI en Linux y macOS, una eval del propio auditor y `AGENTS.md`.

## 1.0.0

Procede de la skill `github-plugin-analyzer-ia` (v4.1), con estos cambios:

- Nombre estable, sin la versión incrustada.
- Regla explícita contra la inyección de instrucciones desde el repositorio auditado.
- Secretos enmascarados en el reconocimiento.
- Política de orquestación de modelos sin nombres ni fechas que caduquen.

---

Elaborado con asistencia de IA; requiere revisión humana.
