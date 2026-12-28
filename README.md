# Coordenadas

Aplicación Flutter para registrar plantaciones, ubicaciones y recorridos.

## Mapa satelital

Los mapas principal y de recorridos usan **Esri World Imagery**, sin requerir
clave de API. La descarga de zonas guarda los mosaicos para uso sin conexión y
conserva las descargas anteriores en el mismo directorio de caché. Se puede
centrar cada descarga en un punto marcado en el mapa, la ubicación actual o
coordenadas ingresadas en una sola línea (`latitud, longitud`, por ejemplo
`7.89, -72.50`), y elegir el tamaño del área. Se descargan las teselas de zoom
17; al acercar sin conexión,
la app prioriza el mosaico guardado y amplía su imagen hasta el zoom disponible
en el mapa; esto no agrega detalle que no estuviera en la descarga. Una capa de
datos separada muestra únicamente nombres de ciudades; no superpone carreteras
ni nombres de vías. Esos nombres se solicitan al servicio Esri World Cities al
mover o acercar el mapa, y no están disponibles sin conexión.

La capa satelital prueba la tesela nativa para cada área hasta zoom 23. Si Esri
responde que no hay imagen disponible, la app baja nivel por nivel hasta hallar
la tesela más cercana con imagen y recorta su sección correspondiente. Así usa
el último nivel que sí tiene datos para esa ubicación, en lugar de mostrar
"Data not available". Se puede acercar hasta zoom 24; después del último nivel
disponible para el área la imagen se amplía, lo que no crea detalle nuevo y
puede pixelarse. La capa de nombres se carga separadamente para que las
etiquetas permanezcan legibles.

La atribución se muestra en el mapa: **Source: Esri, Vantor, Earthstar
Geographics, and the GIS User Community**; los nombres de ciudades provienen
del servicio **Esri World Cities**.
Consulta los términos de Esri para los usos y la redistribución de la
cartografía.

## Visitas técnicas

Al iniciar un recorrido dentro de una plantación se puede elegir entre el
recorrido estimativo existente y una visita técnica. En cada registro técnico
se alterna entre enfermedades (selección múltiple de MS, AR y PE para indicar
presencia, sin cantidades) y plagas (presencia y cantidad de Lepthopharsa,
Demotispa, Cephaloleia y Opsiphanes).
Los registros guardan la ubicación GPS y pueden incluir una foto. Al finalizar
la visita se solicita una recomendación final.

Los registros se exportan a Excel o a un informe RTF compatible con Word que
incluye las fotos. El KML conserva la estructura de ruta y puntos de los
recorridos estimativos; agrega los datos de visita técnica como atributos
`ExtendedData` de cada punto, para poder consultarlos como campos en QGIS.

## Exportación de predios, visitas y registros

Desde una plantación se pueden compartir tres archivos JSON separados. Cada
archivo incluye `schema_version` y `exported_at`, junto con una colección raíz:
`predios`, `visitas` o `registros`. Los predios incluyen el perímetro como
geometría GeoJSON `Polygon`; las visitas referencian el predio mediante
`predio_id` e incluyen la ruta GPS; los registros contienen los puntos de
muestreo y referencian tanto el predio como la visita mediante `predio_id` y
`visita_id`. Cada entidad usa un UUID persistente en `id`, independiente de los
IDs locales de SQLite. Las fotos asociadas se incluyen como nombre de archivo y
contenido Base64. Cada archivo incluye el título correspondiente y se nombra
con el prefijo `1_PREDIOS_Y_UBICACIONES`, `2_JSON_DE_VISITAS` o
`3_JSON_DE_REGISTROS`. Esta exportación prepara archivos para cargue externo,
pero no invoca una API.

## Ejecutar

```sh
flutter pub get
flutter run
```
