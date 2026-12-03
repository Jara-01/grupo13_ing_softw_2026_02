import 'package:flutter/material.dart';
import 'package:ing_software/models/donante.dart';
import 'package:ing_software/services/database_helper.dart';
import 'package:ing_software/services/elegibilidad.dart';
import 'package:ing_software/utils/rut.dart';
import 'package:ing_software/widgets/popup_agregar_donante.dart';
import 'package:ing_software/widgets/popup_evaluar_donante.dart';

class _DonanteConEstado {
  final Donante donante;
  final ResultadoElegibilidad resultado;

  const _DonanteConEstado({
    required this.donante,
    required this.resultado,
  });
}

class DonantesScreen extends StatefulWidget {
  /// Solo el personal del centro de donaciones puede registrar y evaluar
  /// donantes.
  final bool puedeAgregar;

  const DonantesScreen({required this.puedeAgregar, super.key});

  @override
  State<DonantesScreen> createState() => _DonantesScreenState();
}

class _DonantesScreenState extends State<DonantesScreen> {
  final TextEditingController _busquedaCtrl = TextEditingController();
  String _filtroRut = '';
  late Future<List<_DonanteConEstado>> _futureDonantes;

  @override
  void initState() {
    super.initState();
    _futureDonantes = _cargarDonantes();
  }

  @override
  void dispose() {
    _busquedaCtrl.dispose();
    super.dispose();
  }

  Future<List<_DonanteConEstado>> _cargarDonantes() async {
    final dbHelper = DatabaseHelper.instance;
    final servicio = await dbHelper.obtenerDonantesService();
    final donantes = await servicio.listarDonantes();
    final hoy = DateTime.now();

    final listaEvaluada = <_DonanteConEstado>[];
    for (final donante in donantes) {
      final ultimaDonacion = await dbHelper.obtenerUltimaDonacionPorRut(donante.rut);
      final resultado = evaluarElegibilidad(
        donante: donante,
        hoy: hoy,
        ultimaDonacion: ultimaDonacion,
      );
      listaEvaluada.add(
        _DonanteConEstado(donante: donante, resultado: resultado),
      );
    }

    return listaEvaluada;
  }

  void _refrescar() {
    setState(() {
      _futureDonantes = _cargarDonantes();
    });
  }

  Future<void> _agregarDonante() async {
    final registrado = await mostrarPopupAgregarDonante(context);
    if (registrado != true || !mounted) return;

    _refrescar();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Donante registrado correctamente.')),
    );
  }

  Future<void> _evaluarDonante(Donante donante) async {
    final guardado = await mostrarPopupEvaluarDonante(context, donante);
    if (guardado != true || !mounted) return;

    _refrescar();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Evaluación guardada correctamente.')),
    );
  }

  List<_DonanteConEstado> _filtrarPorRut(List<_DonanteConEstado> items) {
    final consultaLimpia = Rut.limpiar(_filtroRut);
    if (consultaLimpia.isEmpty) return items;

    return items.where((item) {
      final rutLimpio = Rut.limpiar(item.donante.rut);
      return rutLimpio.contains(consultaLimpia);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Donantes'),
        actions: [
          IconButton(
            tooltip: 'Actualizar listado',
            icon: const Icon(Icons.refresh),
            onPressed: _refrescar,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _busquedaCtrl,
              decoration: InputDecoration(
                labelText: 'Buscar donante por RUT',
                hintText: 'Ej: 12345678-5 o 12.345.678-5',
                prefixIcon: const Icon(Icons.search),
                border: const OutlineInputBorder(),
                suffixIcon: _filtroRut.isEmpty
                    ? null
                    : IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _busquedaCtrl.clear();
                    setState(() => _filtroRut = '');
                  },
                ),
              ),
              onChanged: (valor) {
                setState(() => _filtroRut = valor);
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton.icon(
                onPressed: widget.puedeAgregar ? _agregarDonante : null,
                icon: const Icon(Icons.person_add),
                label: const Text('Agregar donante'),
              ),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<_DonanteConEstado>>(
              future: _futureDonantes,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Text('Error al cargar donantes: ${snapshot.error}'),
                  );
                }

                final filtrados = _filtrarPorRut(snapshot.data ?? []);

                if (filtrados.isEmpty) {
                  return Center(
                    child: Text(
                      _filtroRut.isEmpty
                          ? 'No hay donantes registrados.'
                          : 'No se encontraron donantes para ese RUT.',
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  itemCount: filtrados.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final item = filtrados[index];
                    final donante = item.donante;
                    final esApto = item.resultado.apto;
                    final colorEstado = esApto
                        ? Colors.green.shade700
                        : Colors.red.shade700;
                    final fondoChip = esApto
                        ? Colors.green.shade100
                        : Colors.red.shade100;

                    return Card(
                      child: ListTile(
                        leading: const Icon(Icons.person, size: 32),
                        title: Text(
                          'RUT: ${donante.rut}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Tipo de sangre: ${donante.tipoSangre.etiqueta}'),
                            Text(
                              item.resultado.motivo,
                              style: TextStyle(color: colorEstado),
                            ),
                          ],
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Chip(
                              label: Text(
                                esApto ? 'Apto' : 'No apto',
                                style: TextStyle(
                                  color: colorEstado,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              backgroundColor: fondoChip,
                            ),
                            if (widget.puedeAgregar)
                              IconButton(
                                tooltip: 'Evaluar donante',
                                icon: const Icon(Icons.edit),
                                onPressed: () => _evaluarDonante(donante),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}