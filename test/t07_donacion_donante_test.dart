import 'package:flutter_test/flutter_test.dart';
import 'package:ing_software/models/donante.dart';
import 'package:ing_software/services/database_helper.dart';
import 'package:ing_software/services/donantes_service.dart';
import 'package:ing_software/services/elegibilidad.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'helpers/datos_prueba.dart';

void main() {
  late Database db;
  late DatabaseHelper databaseHelper;
  late DonantesService donantes;

  const hoy = DateTime(2026, 8, 30);
  final llegada = DateTime(2026, 6, 1);

  setUp(() async {
    db = await DatabaseHelper.abrirParaPruebas();
    databaseHelper = DatabaseHelper.instance;
    donantes = DonantesService(db);
    await donantes.registrarDonante(donanteDePrueba(), hoy: hoy);
    await donantes.registrarElegibilidad(
      '12345678-5',
      EstadoElegibilidad.apto,
      hoy: hoy,
    );
  });

  tearDown(() async => db.close());

  Future<void> insertarDonacion({
    required String id,
    required DateTime fecha,
    String? rut = '12345678-5',
  }) {
    return databaseHelper.insertarDonacion(
      databaseOverride: db,
      id: id,
      tipoSangre: 'O-',
      centroOrigen: 'Hospital Regional',
      fechaLlegada: fecha,
      fechaVencimiento: fecha.add(const Duration(days: 42)),
      volumenMl: 450,
      rutDonante: rut,
    );
  }

  group('US07 · persistencia de donaciones vinculadas a donante', () {
    test('guarda el RUT normalizado y recupera la fecha de la donación', () async {
      await insertarDonacion(
        id: 'B-001',
        fecha: llegada,
        rut: '12.345.678-5',
      );

      final filas = await db.query(
        'donaciones',
        where: 'id = ?',
        whereArgs: ['B-001'],
      );
      expect(filas, hasLength(1));
      expect(filas.single['rutDonante'], '12345678-5');
      expect(filas.single['tipoSangre'], 'O-');
      expect(filas.single['estado'], 'Disponible');

      expect(
        await databaseHelper.obtenerUltimaDonacionPorRut(
          '12.345.678-5',
          databaseOverride: db,
        ),
        llegada,
      );
    });

    test('la última donación es la fecha más reciente, no la última insertada', () async {
      await insertarDonacion(id: 'B-OLDER', fecha: DateTime(2026, 4, 1));
      await insertarDonacion(id: 'B-NEWER', fecha: DateTime(2026, 6, 1));
      await insertarDonacion(id: 'B-MIDDLE', fecha: DateTime(2026, 5, 1));

      expect(
        await databaseHelper.obtenerUltimaDonacionPorRut(
          '12345678-5',
          databaseOverride: db,
        ),
        DateTime(2026, 6, 1),
      );
    });

    test('permite una donación sin RUT opcional y no la asocia a un donante', () async {
      await insertarDonacion(id: 'B-UNLINKED', fecha: llegada, rut: '  ');

      final filas = await db.query(
        'donaciones',
        where: 'id = ?',
        whereArgs: ['B-UNLINKED'],
      );
      expect(filas.single['rutDonante'], isNull);
      expect(
        await databaseHelper.obtenerUltimaDonacionPorRut(
          '12345678-5',
          databaseOverride: db,
        ),
        isNull,
      );
    });
  });

  test('la elegibilidad usa la fecha persistida para bloquear antes de 90 días', () async {
    await insertarDonacion(id: 'B-RECENT', fecha: llegada);
    final ultimaDonacion = await databaseHelper.obtenerUltimaDonacionPorRut(
      '12345678-5',
      databaseOverride: db,
    );
    final donante = (await donantes.obtenerPorRut('12345678-5'))!;

    final diaAnterior = evaluarElegibilidad(
      donante: donante,
      hoy: hoy.subtract(const Duration(days: 1)),
      ultimaDonacion: ultimaDonacion,
    );
    expect(diaAnterior.apto, isFalse);
    expect(diaAnterior.habilitadoDesde, DateTime.utc(2026, 8, 30));

    final diaHabilitado = evaluarElegibilidad(
      donante: donante,
      hoy: hoy,
      ultimaDonacion: ultimaDonacion,
    );
    expect(diaHabilitado.apto, isTrue);
  });
}
