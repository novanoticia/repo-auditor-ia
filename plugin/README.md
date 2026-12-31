# Repo Auditor IA

Plugin para Claude que audita repositorios de GitHub (plugins, servidores MCP y extensiones de LLM, aunque sirve para código en cualquier lenguaje) y entrega un **informe en español, inglés o francés**, con evidencia trazable y la misma estructura en cada ejecución; los hallazgos pueden variar de una a otra.

[Privacy / Privacidad](#datos-y-red): el plugin no tiene servidor propio ni recoge datos; qué lee, escribe y envía está detallado en «Datos y red».

## Uso

Invoca la skill con una URL de GitHub o una ruta local, por ejemplo `/repo-auditor-ia:auditar-repo https://github.com/usuario/proyecto --lang es` (también `--lang en` y `--lang fr`). El auditor te pregunta el nivel de profundidad y te pide confirmación antes de clonar nada.

El informe es una ayuda a la revisión, no una certificación de seguridad. **Requiere revisión humana** antes de actuar sobre él.

## Datos y red

Qué lee, qué escribe y qué sale de tu máquina:

- **Sin servidor propio.** El plugin no tiene servidor, servicio de terceros ni servidores MCP: el autor no recibe ni retiene ningún dato.
- **Sin código ejecutable.** El plugin publicado solo contiene texto (el protocolo y sus plantillas) y el icono. El reconocimiento lo hace tu asistente con sus propias herramientas de lectura y búsqueda, en modo de solo lectura y sin ejecutar el código del repositorio auditado.
- **Lee** el repositorio que le pidas auditar (código, manifiestos e historial de Git cuando sus metadatos son de confianza). Puede contener datos personales incidentales, como nombres en comentarios o autores de commits. Los trata durante la sesión. El reconocimiento guarda ubicaciones de coincidencias, identificadores de commit y estados de auditoría, omitiendo los asuntos, las líneas coincidentes y los diagnósticos crudos.
- **Escribe** únicamente en un directorio temporal del sistema (el clon de trabajo y la salida del reconocimiento), que borra al terminar. No modifica el repositorio auditado salvo que actives el modo de implementación y lo confirmes.
- **Red.** Para una URL remota, el auditor clona el repositorio (descarga, no envía) tras pedirte confirmación. El reconocimiento omite `npm audit` porque la configuración del registro puede depender del proyecto. Si están instalados y el repo tiene lockfile o manifiesto compatible, puede ejecutar `pip-audit` y `cargo audit`. Esas herramientas consultan sus propias bases de vulnerabilidades y pueden enviar a su registro los nombres y versiones de las dependencias del repo. Si no están instaladas, el reconocimiento lo declara como omitido y no consulta nada.
- **Tu asistente.** El contenido analizado pasa por el asistente de IA con el que uses el plugin y se rige por las condiciones de ese servicio.

## Más información

Documentación completa, historial de versiones y código fuente: <https://github.com/novanoticia/repo-auditor-ia>. Licencia MIT.

---

*Nota ética: este texto se ha elaborado con asistencia de IA y requiere revisión humana.*
