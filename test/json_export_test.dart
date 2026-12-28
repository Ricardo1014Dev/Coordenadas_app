import 'dart:convert';

import 'package:coordenadas_app/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('serializa predios, visitas y registros sin duplicar sus datos', () {
    final archivos = ExportacionTresJson.serializar(
      predios: [
        {'id': 'predio-uuid', 'nombre': 'Finca Norte'},
      ],
      visitas: [
        {
          'id': 'visita-uuid',
          'predio_id': 'predio-uuid',
          'nombre': 'Visita 1',
          'ruta': <Map<String, Object?>>[],
        },
      ],
      registros: [
        {
          'id': 'registro-uuid',
          'predio_id': 'predio-uuid',
          'visita_id': 'visita-uuid',
          'latitud': 4.5,
          'longitud': -74.1,
        },
      ],
      exportedAt: '2026-12-17T10:00:00.000',
    );
    final predios = jsonDecode(utf8.decode(archivos.predios)) as Map;
    final visitas = jsonDecode(utf8.decode(archivos.visitas)) as Map;
    final registros = jsonDecode(utf8.decode(archivos.registros)) as Map;
    final predio = (predios['predios'] as List).single as Map;
    final visita = (visitas['visitas'] as List).single as Map;
    final registro = (registros['registros'] as List).single as Map;

    expect(predios['titulo'], 'PREDIOS Y UBICACIONES');
    expect(visitas['titulo'], 'JSON DE VISITAS');
    expect(registros['titulo'], 'JSON DE REGISTROS');
    expect(predio['id'], 'predio-uuid');
    expect(visita['predio_id'], predio['id']);
    expect(registro['predio_id'], predio['id']);
    expect(registro['visita_id'], visita['id']);
    expect(registro.containsKey('nombre'), isFalse);
    expect(registros['schema_version'], 1);
  });
}
