import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:coordenadas_app/kml_polygon_import.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const kml = '''
<kml xmlns="http://www.opengis.net/kml/2.2">
  <Document>
    <Placemark>
      <name>Lote norte</name>
      <Polygon>
        <outerBoundaryIs><LinearRing><coordinates>
          -74.0,4.0,0 -73.9,4.0,0 -73.9,4.1,0 -74.0,4.0,0
        </coordinates></LinearRing></outerBoundaryIs>
      </Polygon>
    </Placemark>
    <Placemark>
      <name>Lote sur</name>
      <Polygon>
        <outerBoundaryIs><LinearRing><coordinates>
          -74.2,3.8,0 -74.1,3.8,0 -74.1,3.9,0 -74.2,3.8,0
        </coordinates></LinearRing></outerBoundaryIs>
      </Polygon>
    </Placemark>
  </Document>
</kml>
''';

  test('lee polígonos KML con nombres y coordenadas geográficas', () {
    final polygons = KmlPolygonImport.parse(
      Uint8List.fromList(utf8.encode(kml)),
      extension: '.kml',
    );

    expect(polygons.map((polygon) => polygon.name), [
      'Lote norte',
      'Lote sur',
    ]);
    expect(polygons.first.rings.single, hasLength(3));
    expect(polygons.first.rings.single.first.latitude, 4);
    expect(polygons.first.rings.single.first.longitude, -74);
    final restored = KmlPolygonImport.decodeRings(
      KmlPolygonImport.encodeRings(polygons.first.rings),
    )!;
    expect(restored.single.first.latitude, 4);
    expect(restored.single.first.longitude, -74);
  });

  test('lee el KML dentro de un archivo KMZ', () {
    final kmlBytes = Uint8List.fromList(utf8.encode(kml));
    final archive = Archive()
      ..addFile(ArchiveFile('doc.kml', kmlBytes.length, kmlBytes));
    final kmzBytes = ZipEncoder().encode(archive)!;

    final polygons = KmlPolygonImport.parse(
      Uint8List.fromList(kmzBytes),
      extension: '.kmz',
    );

    expect(polygons, hasLength(2));
    expect(polygons.first.name, 'Lote norte');
  });
}
