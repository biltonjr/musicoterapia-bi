# Generación del DOCX de la hoja maestra

**Fecha:** 26/11/2026
**Qué se hizo:** se convirtió la hoja maestra (`BASE_Informe_Inteligencia_de_Negocios_Alzheimer/BASE_Informe_Inteligencia_de_Negocios_Alzheimer.md`) a un DOCX formateado que reemplaza a `BASE_Informe_Inteligencia_de_Negocios_Alzheimer.docx` (raíz del repositorio). La versión anterior del DOCX queda en el historial de git (commit `b7bec70`).

## Formato aplicado

| Aspecto | Valor |
|---|---|
| Fuente | Times New Roman 12 pt (cuerpo, tablas, títulos); encabezado y pie a 10 pt |
| Interlineado | 1,5 en todo el documento (también dentro de las tablas) |
| Colores | Ninguno: texto, títulos, hipervínculos, bordes, encabezado y pie en negro. Los estilos de Word se fuerzan a color automático |
| Página | A4, márgenes de 2,54 cm, numeración desde el índice (la carátula no lleva número) |
| Carátula | Conservada: mismo texto, escudo y alumnos; una sola página |
| Índice | Campo de Word (títulos de nivel 1 y 2, con vínculos); se actualiza con clic derecho → *Actualizar campo* |
| Títulos | I a IX en mayúsculas, centrados; cada sección principal y cada anexo empiezan en página nueva |
| Tablas | Bordes negros, encabezado en negrita que se repite al cortarse la tabla, filas que no se parten entre páginas |
| Texto | Justificado con sangría de primera línea; notas como citas con barra vertical negra |
| Referencias | Numeradas con sangría francesa; los DOI van subrayados en negro |

## Decisiones y salvedades

- **Carátula:** el texto dice «UNA RED DE CENTROS GERIÁTRICOS» (como la hoja maestra); el DOCX anterior decía «UN CENTRO GERIÁTRICO».
- **Matriz de 3.6 (medidas vs. dimensiones):** tiene 8 columnas y no cabe en vertical; va en una página apaisada (con su encabezado y pie).
- **Figuras y escudo:** son imágenes a color (`images/`); no se pueden volver incoloras sin alterarlas. Es lo único con color en el documento.
- **Semáforos de 3.3:** los círculos de color (🟢🟠🔴) se reemplazaron por el texto «Verde», «Ámbar» y «Rojo».
- **Casilla ☐:** se escribe con la fuente Segoe UI Symbol porque Times New Roman no la incluye.
- **Imágenes en línea:** llevan interlineado sencillo para no inflar el espacio alrededor.
- **Pendientes de redacción:** I (Resumen), IV (ETL y datamart) y VI (Resultados y discusión) salen como «Pendiente de redacción».
- **Longitud:** 69 páginas por el interlineado 1,5 y el tamaño 12 también en tablas.

## Cómo regenerarlo

El `.md` es la fuente; el DOCX se regenera cada vez que cambie. Requiere Node.js y Word instalados (Word solo actualiza el índice y los números de página).

```bash
cd scripts/generar_docx
npm install
node build.js "../../BASE_Informe_Inteligencia_de_Negocios_Alzheimer/BASE_Informe_Inteligencia_de_Negocios_Alzheimer.md" salida.docx
```

```bash
powershell -NoProfile -ExecutionPolicy Bypass -File actualizar_docx.ps1 -In "<ruta completa>\salida.docx" -Out "<ruta completa>\final.docx" -Pdf "<ruta completa>\final.pdf"
```

El primer comando produce el DOCX sin índice actualizado; el segundo lo abre en una instancia propia de Word, actualiza el índice y los campos, fuerza color automático en los estilos, guarda `final.docx` y exporta el PDF (opcional). Si el DOCX de destino está abierto en Word, hay que cerrarlo antes de copiarlo encima.

Subconjunto de Markdown que entiende `build.js`: títulos `#` a `####`, tablas con barras (la alineación sale de `:---:`), citas `>`, viñetas `- `, listas numeradas, imágenes, `**negrita**`, `*cursiva*`, `` `código` ``, enlaces y `<br>`. Si la hoja maestra incorpora otro elemento, hay que ampliar el script.
