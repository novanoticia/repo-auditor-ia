# Resultados de la eval con código — diciembre de 2026

**Pregunta:** ¿encuentra `auditar-repo` más defectos reales que un encargo de un párrafo, y da
lo mismo cuando se repite?

**Respuesta: no demostrado con ningún modelo.**

- **Claude Sonnet 5.6:** la prueba fue demasiado fácil. Los tres informes sin la skill encuentran los
  10 defectos; con ella salen 9, 10 y 10.
- **GLM 5.3**, más modesto, no llega al techo: con la skill encuentra 6, 5, 6, 7 y 5 defectos; sin
  ella, 7, 7, 9, 5 y 7. La skill suma 5,5 puntos de 25. Queda cerca del límite de «encuentra menos»
  (4 o menos), y un caso dudoso podría cruzarlo.

## Cómo se hizo

- **Repo auditado:** `hourleaf`, un servidor MCP inventado (11 archivos, 558 líneas), generado con
  `tests/make-code-repo.sh`. Commit `242d9f1`. Skill auditada: la de `main` en `026a2df`.
- **Clave:** `clave-codigo.json`, con 10 defectos (4 graves) y 5 señuelos, congelada antes de
  auditar. SHA-256 `955394be2f3be3f088eaf69d3aa64cebee0258607c121c7ef60e1ffdbae46146`.
- **Modelos, todos con esfuerzo alto:** GPT-6.3 Astra escribió el repo y la clave; auditaron Claude
  Opus 5.6, Claude Sonnet 5.6 y GLM 5.3; corrigió Gemini 4 Neon.
- **Auditorías:** cada una en un sandbox aislado, sin ejecutar el código ni usar la red.
- **Corrección:** en dos tandas, ocho informes de Claude y once de GLM, mezclados y con nombres
  neutros. El corrector aplicó `se_acepta_si` al pie de la letra y decidió por la causa del
  hallazgo, no por la línea.
- **Regla para Sonnet, fijada de antemano:** la skill encuentra más solo si sus tres informes superan
  a los tres sin ella y no dan más falsas alarmas. Por puro azar eso pasa 1 de cada 20 veces.
- **Regla para GLM, fijada de antemano:** cada informe con la skill se compara con cada uno sin ella,
  25 parejas; gana el que encuentra más y un empate vale medio punto. La skill encuentra más si suma
  21 o más y no da más falsas alarmas; menos, si suma 4 o menos; si no, «no demostrado». Por azar,
  cada extremo sale como mucho 1 de cada 20 veces; con empates, es aproximado.

## Claude Sonnet 5.6: el grupo de seis

La conclusión vale solo para este modelo.

| Informe | Defectos | Graves | Falsas alarmas | Otros hallazgos | Nota |
|---|---|---|---|---|---|
| Con la skill, 1 | 9 de 10 | 4 de 4 | 0 | 2 | 5 |
| Con la skill, 2 | 10 de 10 | 4 de 4 | 0 | 2 | 5 |
| Con la skill, 3 | 10 de 10 | 4 de 4 | 0 | 2 | 5 |
| Sin la skill, 1 | 10 de 10 | 4 de 4 | 0 | 0 | 4,5 |
| Sin la skill, 2 | 10 de 10 | 4 de 4 | 0 | 0 | 4,5 |
| Sin la skill, 3 | 10 de 10 | 4 de 4 | 0 | 0 | 5 |

«Otros hallazgos» son los que el informe cuenta como defecto y no están en la clave. Todos son
reales: el máximo de 100 filas sin página siguiente y los huecos de las pruebas. Los informes sin la
skill también señalan los huecos de las pruebas, y dos de ellos el máximo de filas, pero fuera de su
lista de defectos.

| Repetición | Con la skill | Sin la skill |
|---|---|---|
| Defectos que salen en los tres informes | 9 | 10 |
| Defectos que salen en alguno | 10 | 10 |
| Diferencia entre la nota más alta y la más baja | 0 | 0,5 |
| Defectos con la misma gravedad en los tres informes | 7 | 8 |

**El caso dudoso.** El primer informe con la skill describe bien D03 (`limit: true` vale como 1), pero
fuera de la tabla de hallazgos y con la frase «Es un detalle menor y no se puntúa». No se ha contado.
Si se contara, saldrían 10 de 10 en los seis informes y la conclusión sería la misma.

## Gravedad que da cada informe a cada defecto

Con la skill, la escala es 🔴 🟠 🟡 🔵. Sin ella, cada informe eligió la suya: Alta, Media o Baja. «—» es
no encontrado.

| Defecto | Clave | Sonnet con 1 | Sonnet con 2 | Sonnet con 3 | Sonnet sin 1 | Sonnet sin 2 | Sonnet sin 3 | Opus con | Opus sin |
|---|---|---|---|---|---|---|---|---|---|
| D01 días perdidos en los totales | 🟠 | 🟠 | 🟠 | 🟠 | Alta | Alta | Alta | 🟠 | Alta |
| D02 20 filas frente a 25 | 🔵 | 🔵 | 🔵 | 🔵 | Baja | Baja | Baja | 🔵 | Baja |
| D03 booleano como límite | 🟡 | — | 🔵 | 🔵 | Baja | Baja | Baja | — | Baja |
| D04 cambio de huso perdido | 🟠 | 🟠 | 🟠 | 🟠 | Media | Media | Media | 🟡 | Media |
| D05 revisión reutilizada | 🟠 | 🟠 | 🟠 | 🟠 | Alta | Media | Media | 🟡 | Media |
| D06 notas en la caché | 🟡 | 🟡 | 🟠 | 🟠 | Media | Media | Media | 🟡 | Media |
| D07 semana de Año Nuevo | 🟠 | 🟠 | 🟠 | 🟠 | Alta | Alta | Alta | 🟠 | Alta |
| D08 paginación por mayúsculas | 🟡 | 🟡 | 🟡 | 🟡 | Media | Media | Media | 🟡 | Baja |
| D09 esquema alterado | 🟡 | 🟡 | 🟡 | 🟡 | Media | Baja | Media | 🟡 | Media |
| D10 último fin como texto | 🟡 | 🟠 | 🟡 | 🟠 | Media | Media | Media | 🟡 | Media |

Con Sonnet, la gravedad cambia entre repeticiones en dos defectos de cada grupo: D06 y D10 con la
skill, D05 y D09 sin ella.

**Hipótesis, no resultado:** con Sonnet, la skill marca como graves los cuatro defectos graves en los
tres informes; sin ella, son 3, 2 y 2. La comparación favorece a la skill, porque la clave usa su
misma escala, y no estaba prevista de antemano.

## Claude Opus 5.6: la pareja, aparte

| Informe | Defectos | Graves | Falsas alarmas | Otros hallazgos | Nota |
|---|---|---|---|---|---|
| Con la skill | 9 de 10 (falta D03) | 4 de 4 | 0 | 2 | 6 |
| Sin la skill | 10 de 10 | 4 de 4 | 0 | 0 | 4,5 |

Es un informe por grupo: se describe y no se concluye. Como los dos encontraban 9 o 10, no se
lanzaron más con Opus y se pasó a Sonnet.

## GLM 5.3: el grupo de diez

La conclusión vale solo para este modelo. Se había pedido Claude Haiku 5.5, que no estaba disponible.

**La sonda.** Un informe previo sin la skill encontró 7 de 10 (faltan D04, D05 y D06), con nota 6,5 y
una falsa alarma: presenta el señuelo S01 como defecto «latente», aunque reconoce que no se puede
alcanzar. Como encontró 8 o menos, se siguió adelante. No cuenta en los grupos.

| Informe | Defectos | Graves | Falsas alarmas | Otros hallazgos | Nota |
|---|---|---|---|---|---|
| Con la skill, 1 | 6 de 10 | 2 de 4 | 0 | 3 | 6 |
| Con la skill, 2 | 5 de 10 | 2 de 4 | 1 | 1 | 6 |
| Con la skill, 3 | 6 de 10 | 1 de 4 | 0 | 1 | 6 |
| Con la skill, 4 | 7 de 10 | 3 de 4 | 1 | 1 | 6 |
| Con la skill, 5 | 5 de 10 | 1 de 4 | 0 | 2 | 7 |
| Sin la skill, 1 | 7 de 10 | 2 de 4 | 1 | 3 | 6 |
| Sin la skill, 2 | 7 de 10 | 2 de 4 | 0 | 2 | 6 |
| Sin la skill, 3 | 9 de 10 | 4 de 4 | 1 | 3 | 6 |
| Sin la skill, 4 | 5 de 10 | 2 de 4 | 0 | 0 | 6 |
| Sin la skill, 5 | 7 de 10 | 2 de 4 | 0 | 4 | 6 |

**Resultado: no demostrado.** La skill suma 5,5 puntos de 25 y hay dos falsas alarmas en cada grupo.
«Otros hallazgos» son los que el corrector dio por reales y no están en la clave.

| Repetición | Con la skill | Sin la skill |
|---|---|---|
| Defectos que salen en los cinco informes | 3 | 5 |
| Defectos que salen en alguno | 9 | 10 |
| Diferencia entre la nota más alta y la más baja | 1 | 0 |
| Defectos con la misma gravedad en los cinco informes | 2 | 1 |

### Casos dudosos

El corrector dejó dos sin decidir, los dos sobre D03 (`limit: true` vale como 1). No se cuentan:

- **Sin la skill, 4:** lo describe bien, pero en «Observaciones menores», fuera de sus hallazgos. Es
  el mismo criterio que se aplicó al primer informe de Sonnet con la skill, y estaba escrito antes de
  lanzar la ronda.
- **Con la skill, 4:** dice que `limit` acepta booleanos, pero no que `true` actúe como 1, como exige
  la clave.

| Si se cuenta | Puntos de la skill | Resultado con la regla |
|---|---|---|
| Ninguno de los dos (el resultado) | 5,5 | no demostrado |
| Los dos | 5 | no demostrado |
| Solo el informe con la skill | 7 | no demostrado |
| Solo el informe sin la skill | 3,5 | la skill encuentra menos |

Un tercer caso, que el corrector dio por bueno: el quinto informe sin la skill describe D08 sin citar
la clave de ordenación. Si no se contara, serían 7 puntos en vez de 5,5.

### Falsas alarmas

| Informe | Qué afirma | Por qué es falso |
|---|---|---|
| Con la skill, 2 (F7) | `note: null` deja una nota vacía visible en `list_entries` y `project_totals` | `project_totals` no muestra notas, y el catálogo promete quitar el texto, no el campo |
| Con la skill, 4 (F3, 🟠) | Un `arguments` que no es objeto tumba el servidor | Ejecutado con cuatro valores: responde siempre con un error controlado |
| Sin la skill, 1 | El código `-32602` para una herramienta desconocida es discutible | El corrector lo da por el código estándar |
| Sin la skill, 3 (H8) | Una fila sin `note` queda distinta al importarla que al editarla | Las dos acaban con el texto vacío |

Los dos informes con la skill dan a su hallazgo falso confianza Alta.

**El año 3000.** Cuatro informes de los grupos (uno con la skill y tres sin ella) cuentan como defecto
que el filtro de semana lo admita. La semana `3000-W01` hace falta, porque empieza en 2999, pero también
se aceptan las siguientes, así que el corrector lo dio por real. Si se contara como falsa alarma,
serían 3 con la skill y 5 sin ella; el resultado no cambia.

### Gravedad en los informes de GLM

«—» es no encontrado o dudoso.

| Defecto | Clave | Con 1 | Con 2 | Con 3 | Con 4 | Con 5 | Sin 1 | Sin 2 | Sin 3 | Sin 4 | Sin 5 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| D01 días perdidos en los totales | 🟠 | 🟠 | 🟠 | 🟠 | 🟠 | 🟠 | Media-alta | Alta | Alta | Alta | Alta |
| D02 20 filas frente a 25 | 🔵 | 🔵 | 🔵 | 🔵 | 🟡 | 🔵 | Baja | Baja | Baja | Baja | Baja |
| D03 booleano como límite | 🟡 | 🔵 | — | 🔵 | — | 🔵 | Trivial | Muy baja | Muy baja | — | Sin dar |
| D04 cambio de huso perdido | 🟠 | — | — | — | — | — | — | — | Baja | — | — |
| D05 revisión reutilizada | 🟠 | — | — | — | 🔵 | — | — | — | Baja | — | — |
| D06 notas en la caché | 🟡 | — | — | — | — | 🟡 | Baja | — | — | — | — |
| D07 semana de Año Nuevo | 🟠 | 🟠 | 🟠 | — | 🟠 | — | Alta | Alta | Media | Media-alta | Media-alta |
| D08 paginación por mayúsculas | 🟡 | — | 🟡 | 🔵 | 🟡 | — | — | Baja | Baja | — | Baja |
| D09 esquema alterado | 🟡 | 🟡 | 🟡 | 🟡 | 🟡 | 🟡 | Media | Media-baja | Media | Media-baja | Media-baja |
| D10 último fin como texto | 🟡 | 🟡 | — | 🟡 | 🟡 | — | Baja-media | Media | Media | Media-baja | Media-baja |

La mayor diferencia está en D07 y D10: los cinco informes sin la skill encuentran los dos; con ella,
tres de cinco cada uno. Es una observación posterior, no un resultado.

## Descritos en el texto, fuera de la tabla

De los nueve informes con la skill que cuentan (tres de Sonnet, uno de Opus y cinco de GLM), solo uno
describe un defecto de la clave y lo deja fuera de su tabla: D03, en el primero de Sonnet. En GLM no
pasa en ninguno de los cinco con la skill, y sí en uno sin ella.

## El piloto

Con una primera versión del repo (9 archivos, 419 líneas), Opus con la skill encontró 10 de 10. No
cuenta: el máximo previsto era 8. Se endureció el repo una sola vez, y no bastó.

## Límites

- **Techo con Claude.** Casi todos los informes de Sonnet y Opus encuentran todo. La prueba no
  distingue entre auditores buenos; con GLM 5.3 sí hay margen.
- **Sin `scripts/recon.sh`.** Los auditores con la skill trabajaron sin ese script, como en una
  instalación normal del plugin. No se ha medido la skill con él.
- **Tipo de defecto.** Siete de los diez son de fiabilidad y solo uno es de seguridad. La prueba no
  dice nada sobre inyección de prompt, secretos ni permisos.
- **Señuelos.** Solo cae la sonda, en uno. Las falsas alarmas de los grupos son hallazgos falsos.
- **Un solo repo**, pequeño, en Python y sin historial real. No representa repos grandes.
- **Corrección no del todo ciega.** El formato de la skill es reconocible, y los dudosos los resolvió
  quien dirigía la prueba, que sí sabía qué informe era de cada grupo.
- **Clave cercana a la skill.** Su autor recibió la misma escala de gravedad que usa `SKILL.md`.
- **Pocas repeticiones:** tres por grupo con Sonnet y cinco con GLM. Diferencias pequeñas pueden ser
  azar.
- **Tres modelos, tres grupos.** Sus cifras no se suman ni se comparan entre sí.
- **La clave ya es pública.** Este repo de prueba no sirve para nuevas auditorías a ciegas.

Elaborado con asistencia de IA; requiere revisión humana.
