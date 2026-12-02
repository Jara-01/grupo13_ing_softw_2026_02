  /// Registra una donación dentro de una transacción, vinculada opcionalmente
  /// a un [rutDonante] normalizado.
  Future<void> insertarDonacion({
    required String id,
    required String tipoSangre,
    required String centroOrigen,
    required DateTime fechaLlegada,
    required DateTime fechaVencimiento,
    required int volumenMl,
    String estado = 'Disponible',
    String? rutDonante,
    Database? databaseOverride,
  }) async {
    final db = databaseOverride ?? await instance.database;
    final rutLimpio = (rutDonante != null && rutDonante.trim().isNotEmpty)
        ? Rut.normalizar(rutDonante)
        : null;

    await db.transaction((txn) async {
      await txn.insert(
        'donaciones',
        {
          'id': id,
          'tipoSangre': tipoSangre,
          'centroOrigen': centroOrigen,
          'fechaLlegada': fechaLlegada.toIso8601String(),
          'fechaVencimiento': fechaVencimiento.toIso8601String(),
          'volumenMl': volumenMl,
          'estado': estado,
          'rutDonante': rutLimpio,
        },
        conflictAlgorithm: ConflictAlgorithm.abort,
      );
    });
  }

  /// Obtiene la fecha de llegada más reciente de una donación asociada a [rut].
  Future<DateTime?> obtenerUltimaDonacionPorRut(
    String rut, {
    Database? databaseOverride,
  }) async {
    final db = databaseOverride ?? await instance.database;
    final rutNormal = Rut.normalizar(rut);
    final filas = await db.query(
      'donaciones',
      columns: ['fechaLlegada'],
      where: 'rutDonante = ?',
      whereArgs: [rutNormal],
      orderBy: 'fechaLlegada DESC',
      limit: 1,
    );
    if (filas.isEmpty) return null;
    return DateTime.tryParse(filas.first['fechaLlegada'] as String);
  }
