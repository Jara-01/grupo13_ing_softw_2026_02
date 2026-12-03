import 'package:flutter/material.dart';
import 'package:ing_software/screens/donantes_screen.dart';
import 'package:ing_software/models/lista_usuarios.dart';
import 'package:ing_software/screens/gestion_peticiones_screen.dart';
import 'package:ing_software/screens/inventario_screen.dart';
import 'package:ing_software/widgets/botton_add_donacion.dart';
import 'package:ing_software/models/tipos_usuarios.dart';

void main() {
  runApp(const MyApp());
}

TipoUsuario? sesionUsuario;
String? sesionContrasena;
String? sesionNombre;
final ListaUsuarios _listaUsuarios = ListaUsuarios();

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: PopupInicial(),
    );
  }
}

class PopupInicial extends StatelessWidget {
  const PopupInicial({super.key});

  @override
  Widget build(BuildContext context) {
    final controladorNombre = TextEditingController();
    final controladorContrasena = TextEditingController();
    return Scaffold (
      body: StatefulBuilder(builder: (context, setStateDialog) {
          return AlertDialog(
            constraints: const BoxConstraints(maxHeight: 300,minWidth: 350),
            title: const Text("Ingrese sesión"),
            content: SizedBox(
              child: Column(
                mainAxisAlignment: .center,
                crossAxisAlignment: .center,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(4.0),
                    child: TextField(
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        hintText: 'Id',
                      ),
                      onChanged: (nombreUsuario) {
                        setStateDialog(() {
                          sesionNombre = nombreUsuario;
                        });
                      },
                      controller: controladorNombre,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(4.0),
                    child: TextField(
                      obscureText: true,
                      decoration: InputDecoration(
                        border: const OutlineInputBorder(),
                        hintText: 'Contraseña'
                      ),
                      onChanged: (contrasenaUsuario) {
                        setStateDialog(() {
                          sesionContrasena = contrasenaUsuario;   // TODO : Implementar contraseñas y nombres comprobables
                        });
                      },
                      controller: controladorContrasena,
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  if(!_listaUsuarios.usuarioExiste(sesionNombre??"")) {
                    controladorNombre.clear();
                    controladorContrasena.clear();
                    return;
                  }
                  if(!_listaUsuarios.contrasenaCorrecta(sesionNombre??"", sesionContrasena??"")) {
                    controladorContrasena.clear();
                    return;
                  }
                  int tipoIngresado = _listaUsuarios.getTipoUsuario(sesionNombre??"", sesionContrasena??"");
                  if(tipoIngresado == -1) return;
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => MainMenuScreen(
                      tipoUsuario: TipoUsuario.desdeId(tipoIngresado),
                    )),
                  );
                },
                child: const Text("Aceptar")
              )
            ],
          );
        }
      )
    );
  }
}

class MainMenuScreen extends StatelessWidget {
  final TipoUsuario tipoUsuario;
  const MainMenuScreen({
    required this.tipoUsuario,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Color.fromARGB(255, 221, 216, 222),
        automaticallyImplyLeading: false,
        title: Text("$sesionNombre - ${tipoUsuario.getNombre}"),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 20.0),
            child: TextButton(
              onPressed: () {
                sesionContrasena = null;
                sesionNombre = null;
                sesionUsuario = null;
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => PopupInicial()),
                );
              },
              child: const Text(
                "Cerrar sesión",
                style: TextStyle(
                  color: Colors.black87,
                ),
              )
            ),
          )
        ],
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          spacing: 10.0,
          children: [
            // El apartado de inventario y compatibilidad es visible y accesible para todo tipo de usuario
            ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => InventarioScreen()),
                );
              },
              child: const Text('Inventario y compatibilidad'),
            ),
            // La gestión de peticiones es una propiedad única de los usuarios que sean gestores de inventario
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: tipoUsuario == TipoUsuario.gestorInventario
                  ? null
                  : Color.fromARGB(255, 227, 220, 228),
                textStyle: TextStyle(
                  color: tipoUsuario == TipoUsuario.gestorInventario
                    ? null
                    : Color.fromARGB(255, 152, 146, 153),
                  fontWeight: tipoUsuario == TipoUsuario.gestorInventario
                    ? .w500
                    : .normal,
                )
              ),
              onPressed: () {
                tipoUsuario == TipoUsuario.gestorInventario
                ? Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const GestionPeticionesScreen()),
                )
                : null;
              },
              child: const Text('Gestión de peticiones'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => DonantesScreen(
                    puedeAgregar: tipoUsuario == TipoUsuario.centroDonacion,
                  )),
                );
              },
              child: const Text('Donantes'),
            ),
          ButtonAddDonacion(disponible: (tipoUsuario == TipoUsuario.centroDonacion) ? true : false),
          ],
        ),
      ),
    );
  }
}