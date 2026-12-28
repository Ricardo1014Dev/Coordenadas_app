import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:latlong2/latlong.dart';
import 'package:xml/xml.dart';

class ImportedKmlPolygon {
  const ImportedKmlPolygon({required this.name, required this.rings});

  final String name;
  final List<List<LatLng>> rings;

  int get vertexCount => rings.fold(0, (total, ring) => total + ring.length);
}

class KmlPolygonImport {
  static LatLng center(List<LatLng> ring) {
    if (ring.isEmpty) {
      throw const FormatException('El perímetro no tiene coordenadas.');
    }
    final latitude = ring.fold<double>(
      0,
      (total, point) => total + point.latitude,
    );
    final longitude = ring.fold<double>(
      0,
      (total, point) => total + point.longitude,
    );
    return LatLng(latitude / ring.length, longitude / ring.length);
  }

  static List<ImportedKmlPolygon> parse(
    Uint8List bytes, {
    required String extension,
  }) {
    final normalizedExtension = extension.toLowerCase();
    final kmlBytes = switch (normalizedExtension) {
      '.kml' => bytes,
      '.kmz' => _extractKml(bytes),
      _ => throw const FormatException('Selecciona un archivo KML o KMZ.'),
    };
    final document = XmlDocument.parse(utf8.decode(kmlBytes));
    final result = <ImportedKmlPolygon>[];

    for (final placemark in document.findAllElements(
      'Placemark',
      namespace: '*',
    )) {
      final polygons = placemark
          .findAllElements('Polygon', namespace: '*')
          .toList();
      final name = _placemarkName(placemark);
      for (var index = 0; index < polygons.length; index++) {
        result.add(
          ImportedKmlPolygon(
            name: name == null
                ? 'Polígono ${result.length + 1}'
                : polygons.length == 1
                ? name
                : '$name (${index + 1})',
            rings: _rings(polygons[index]),
          ),
        );
      }
    }

    if (result.isEmpty) {
      for (final polygon in document.findAllElements(
        'Polygon',
        namespace: '*',
      )) {
        result.add(
          ImportedKmlPolygon(
            name: 'Polígono ${result.length + 1}',
            rings: _rings(polygon),
          ),
        );
      }
    }
    if (result.isEmpty) {
      throw const FormatException(
        'El archivo no contiene polígonos KML compatibles.',
      );
    }
    return result;
  }

  static String? encodeRings(List<List<LatLng>>? rings) {
    if (rings == null) return null;
    return jsonEncode(
      rings
          .map(
            (ring) => ring
                .map((point) => [point.longitude, point.latitude])
                .toList(),
          )
          .toList(),
    );
  }

  static List<List<LatLng>>? decodeRings(String? value) {
    if (value == null) return null;
    final decoded = jsonDecode(value);
    if (decoded is! List || decoded.isEmpty) {
      throw const FormatException('El perímetro guardado no es válido.');
    }
    return decoded.map((ringValue) {
      if (ringValue is! List) {
        throw const FormatException('El anillo del perímetro no es válido.');
      }
      final points = ringValue.map((pointValue) {
        if (pointValue is! List || pointValue.length < 2) {
          throw const FormatException(
            'Una coordenada del perímetro no es válida.',
          );
        }
        final longitude = pointValue[0];
        final latitude = pointValue[1];
        if (longitude is! num || latitude is! num) {
          throw const FormatException(
            'Una coordenada del perímetro no es válida.',
          );
        }
        return _validatedPoint(longitude.toDouble(), latitude.toDouble());
      }).toList();
      if (points.length < 3) {
        throw const FormatException('Un anillo debe tener al menos 3 vértices.');
      }
      return points;
    }).toList();
  }

  static Uint8List _extractKml(Uint8List bytes) {
    final files = ZipDecoder()
        .decodeBytes(bytes)
        .files
        .where(
          (file) => file.isFile && file.name.toLowerCase().endsWith('.kml'),
        )
        .toList();
    if (files.isEmpty) {
      throw const FormatException('El archivo KMZ no contiene ningún KML.');
    }
    files.sort((a, b) {
      final aIsDoc = a.name.toLowerCase().split('/').last == 'doc.kml';
      final bIsDoc = b.name.toLowerCase().split('/').last == 'doc.kml';
      if (aIsDoc == bIsDoc) return a.name.compareTo(b.name);
      return aIsDoc ? -1 : 1;
    });
    return Uint8List.fromList(files.first.content as List<int>);
  }

  static String? _placemarkName(XmlElement placemark) {
    for (final element in placemark.findElements('name', namespace: '*')) {
      final value = element.innerText.trim();
      if (value.isNotEmpty) return value;
    }
    return null;
  }

  static List<List<LatLng>> _rings(XmlElement polygon) {
    final boundaries = <XmlElement>[
      ...polygon.findAllElements('outerBoundaryIs', namespace: '*'),
      ...polygon.findAllElements('innerBoundaryIs', namespace: '*'),
    ];
    if (boundaries.isEmpty) {
      throw const FormatException(
        'Un polígono no tiene anillos de coordenadas.',
      );
    }
    return boundaries.map(_ringFromBoundary).toList();
  }

  static List<LatLng> _ringFromBoundary(XmlElement boundary) {
    String? coordinates;
    for (final element in boundary.findAllElements(
      'coordinates',
      namespace: '*',
    )) {
      coordinates = element.innerText;
      break;
    }
    if (coordinates == null) {
      throw const FormatException('Un anillo no contiene coordenadas.');
    }
    final points = <LatLng>[];
    for (final tuple in coordinates.trim().split(RegExp(r'\s+'))) {
      if (tuple.isEmpty) continue;
      final values = tuple.split(',');
      if (values.length < 2) {
        throw const FormatException('Una coordenada KML no es válida.');
      }
      final longitude = double.tryParse(values[0]);
      final latitude = double.tryParse(values[1]);
      if (longitude == null || latitude == null) {
        throw const FormatException('Una coordenada KML no es válida.');
      }
      points.add(_validatedPoint(longitude, latitude));
    }
    if (points.length > 3 &&
        points.first.latitude == points.last.latitude &&
        points.first.longitude == points.last.longitude) {
      points.removeLast();
    }
    if (points.length < 3) {
      throw const FormatException('Un anillo debe tener al menos 3 vértices.');
    }
    return points;
  }

  static LatLng _validatedPoint(double longitude, double latitude) {
    if (!longitude.isFinite ||
        !latitude.isFinite ||
        longitude < -180 ||
        longitude > 180 ||
        latitude < -90 ||
        latitude > 90) {
      throw const FormatException(
        'El perímetro contiene coordenadas inválidas.',
      );
    }
    return LatLng(latitude, longitude);
  }
}
