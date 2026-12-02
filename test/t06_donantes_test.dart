// test/t05_donantes_validos_db_test.dart
//
// Pruebas de donantes y su validez en la base de datos.

import 'package:flutter_test/flutter_test.dart';
import 'package:ing_software/models/donante.dart';
import 'package:ing_software/services/database_helper.dart';
import 'package:ing_software/services/donantes_service.dart';
import 'package:ing_software/services/elegibilidad.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Database db;
  late DonantesService servicio;

  final hoy = DateTime(2026, 12, 2);

  Donante crearDonante({
    String rut = '12345678-5',
    String nombre = 'Ana Rojas',
  }) {
    return Donante(
      rut: rut,
      nombre: nombre,
      fechaNacimiento: DateTime(1995, 4, 20),
      pesoKg: 62.5,
      tipoSangre: TipoSangre.oNeg,
      telefono: '+56911112222',
    );
  }

  setUp(() async {
    db = await DatabaseHelper.abrirParaPruebas();
    servicio = DonantesService(db);
  });

  tearDown(() async {
    await db.close();
  });

  group('Validez de donantes registrada en la DB', () {
    test('un donante nuevo queda sin evaluar', () async {
      await servicio.registrarDonante(crearDonante(), hoy: hoy);

      final donante = await servicio.obtenerPorRut('12.345.678-5');

      expect(donante, isNotNull);
      expect(donante!.estado, EstadoElegibilidad.sinEvaluar);
      expect(donante.fechaDiferido, isNull);
    });

    test('un donante apto persiste su estado en la DB', () async {
      await servicio.registrarDonante(crearDonante(), hoy: hoy);

      final evaluado = await servicio.registrarElegibilidad(
        '12345678-5',
        EstadoElegibilidad.apto,
        hoy: hoy,
      );

      expect(evaluado.estado, EstadoElegibilidad.apto);
      expect(evaluado.fechaDiferido, isNull);

      final guardado = await servicio.obtenerPorRut('12345678-5');
      expect(guardado!.estado, EstadoElegibilidad.apto);
      expect(guardado.fechaDiferido, isNull);
    });

    test('un donante diferido requiere una fecha futura', () async {
      await servicio.registrarDonante(crearDonante(), hoy: hoy);

      await expectLater(
        servicio.registrarElegibilidad(
          '12345678-5',
          EstadoElegibilidad.diferido,
          fechaDiferido: hoy,
          hoy: hoy,
        ),
        throwsA(isA<DatosDonanteInvalidosException>()),
      );
    });

    test('un donante diferido persiste su fecha de habilitación', () async {
      await servicio.registrarDonante(crearDonante(), hoy: hoy);
      final habilitadoDesde = DateTime(2026, 12, 20);

      await servicio.registrarElegibilidad(
        '12345678-5',
        EstadoElegibilidad.diferido,
        fechaDiferido: habilitadoDesde,
        hoy: hoy,
      );

      final guardado = await servicio.obtenerPorRut('12345678-5');

      expect(guardado, isNotNull);
      expect(guardado!.estado, EstadoElegibilidad.diferido);
      expect(guardado.fechaDiferido, habilitadoDesde);
    });

    test('un donante rechazado se guarda como no apto', () async {
      await servicio.registrarDonante(crearDonante(), hoy: hoy);

      await servicio.registrarElegibilidad(
        '12345678-5',
        EstadoElegibilidad.rechazado,
        hoy: hoy,
      );

      final resultado = await servicio.consultarElegibilidad(
        '12345678-5',
        hoy: hoy,
      );

      expect(resultado.apto, isFalse);
      expect(resultado.motivo, 'Rechazado permanentemente para donar.');
      expect(resultado.habilitadoDesde, isNull);
    });

    test('no permite registrar elegibilidad como sin evaluar', () async {
      await servicio.registrarDonante(crearDonante(), hoy: hoy);

      await expectLater(
        servicio.registrarElegibilidad(
          '12345678-5',
          EstadoElegibilidad.sinEvaluar,
          hoy: hoy,
        ),
        throwsA(isA<DatosDonanteInvalidosException>()),
      );
    });

    test('la base rechaza un estado de elegibilidad inválido', () async {
      final fila = crearDonante().toMap()
        ..['estado_elegibilidad'] = 'indefinido';

      await expectLater(
        db.insert('donante', fila),
        throwsA(isA<DatabaseException>()),
      );
    });

    test('la base rechaza una fecha de diferido en estado apto', () async {
      final fila = crearDonante().toMap()
        ..['estado_elegibilidad'] = 'apto'
        ..['fecha_diferido'] = '2026-12-20';

      await expectLater(
        db.insert('donante', fila),
        throwsA(isA<DatabaseException>()),
      );
    });

    test('la base rechaza diferido sin fecha de habilitación', () async {
      final fila = crearDonante().toMap()
        ..['estado_elegibilidad'] = 'diferido'
        ..['fecha_diferido'] = null;

      await expectLater(
        db.insert('donante', fila),
        throwsA(isA<DatabaseException>()),
      );
    });

    test('incrementa la versión al cambiar la validez', () async {
      await servicio.registrarDonante(crearDonante(), hoy: hoy);

      final apto = await servicio.registrarElegibilidad(
        '12345678-5',
        EstadoElegibilidad.apto,
        hoy: hoy,
      );

      expect(apto.version, 2);

      final guardado = await servicio.obtenerPorRut('12345678-5');
      expect(guardado!.version, 2);
    });
  });
}
