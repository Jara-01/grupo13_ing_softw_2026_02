enum TipoUsuario {
  personalSalud(0, "Personal de la salud"),
  centroDonacion(1, "Personal del centro de donaciones"),
  gestorInventario(2, "Gestor de inventario");

  const TipoUsuario(this.tipoNum, this.nombre);

  final int tipoNum;
  final String nombre;

  String get getNombre => nombre;

  static TipoUsuario desdeId(int tipoNum) {
    return TipoUsuario.values.firstWhere(
      (t) => t.tipoNum == tipoNum,
      orElse: () => throw ArgumentError('No existe tipo de usuario $tipoNum'),
    );
  }
}