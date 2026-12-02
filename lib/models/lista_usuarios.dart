class ListaUsuarios {
  Map<String, Map<String, int>> usuarioContrasena = {
    "Personal": {"contraseña_test#0": 0},
    "Donaciones": {"contraseña_test#1": 1},
    "Gestor": {"contraseña_test#2": 2},
  };

  bool usuarioExiste(String nombre) {
    return usuarioContrasena[nombre] != null;
  }
  bool contrasenaCorrecta(String nombre, String contrasena) {
    return usuarioContrasena[nombre]?[contrasena] != null;
  }

  int getTipoUsuario(String nombre, String contrasena) {
    if(!usuarioExiste(nombre)) return -1;
    if(!contrasenaCorrecta(nombre, contrasena)) return -1;
    return usuarioContrasena[nombre]?[contrasena]??-1;
  }
}