import 'package:flutter/material.dart';
import 'package:ing_software/models/donante.dart';
import 'package:ing_software/services/database_helper.dart';
import 'package:ing_software/services/donantes_service.dart';
import 'package:ing_software/services/elegibilidad.dart';
import 'package:ing_software/utils/rut.dart';

class ButtonAddDonacion extends StatefulWidget {
  final bool disponible;
  const ButtonAddDonacion({required this.disponible, super.key});

  @override
  State<ButtonAddDonacion> createState() => _ButtonAddDonacionState();
}

class _ButtonAddDonacionState extends State<ButtonAddDonacion> {
  final TextEditingController _rutCtrl = TextEditingController();
  late bool disponible;
  String donacionTipo = "O+";
  int? donacionVolumen;
  String? donacionCentro;
  DateTime? donacionFecha;

  @override
  void dispose() {
    _rutCtrl.dispose();
    super.dispose();
  }
  @override
  void initState(){
    super.initState();
    disponible = widget.disponible;
  }

  Future<void> _inputFecha() async {
    final DateTime? fechaUsuario = await showDatePicker(
      context: context,
      initialDate: donacionFecha ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2050),
    );

    if (fechaUsuario != null) {
      setState(() {
        donacionFecha = fechaUsuario;
      });
    }
  }

  Future<void> _inputDonacion() async {
    _rutCtrl.clear();
    setState(() {
      donacionTipo = "O+";
      donacionVolumen = null;
      donacionCentro = null;
      donacionFecha = DateTime.now();
    });

    final BuildContext pantallaContext = context;
    if (!mounted) return;

    String? mensajeError;
    Donante? donanteVerificado;
    bool validando = false;

    Future<void> verificarDonante(
        String rutIngresado,
        void Function(void Function()) setStateDialog,
        ) async {
      final limpio = rutIngresado.trim();
      if (limpio.isEmpty) {
        setStateDialog(() {
          donanteVerificado = null;
          mensajeError = 'Ingresa el RUT del donante para validar su elegibilidad.';
        });
        return;
      }

      if (!Rut.esValido(limpio)) {
        setStateDialog(() {
          donanteVerificado = null;
          mensajeError = 'El RUT ingresado no es válido.';
        });
        return;
      }

      setStateDialog(() {
        validando = true;
        mensajeError = null;
      });

      try {
        final dbHelper = DatabaseHelper.instance;
        final servicio = await dbHelper.obtenerDonantesService();
        final donante = await servicio.obtenerPorRut(limpio);

        if (donante == null) {
          setStateDialog(() {
            validando = false;
            donanteVerificado = null;
            mensajeError =
            'No existe un donante registrado con RUT ${Rut.normalizar(limpio)}.';
          });
          return;
        }

        final fechaExtraccion = donacionFecha ?? DateTime.now();
        final ultimaDonacion =
        await dbHelper.obtenerUltimaDonacionPorRut(donante.rut);
        final evaluacion = evaluarElegibilidad(
          donante: donante,
          hoy: fechaExtraccion,
          ultimaDonacion: ultimaDonacion,
        );

        setStateDialog(() {
          validando = false;
          if (!evaluacion.apto) {
            donanteVerificado = null;
            mensajeError = 'Donante no apto: ${evaluacion.motivo}';
          } else {
            donanteVerificado = donante;
            donacionTipo = donante.tipoSangre.etiqueta;
            mensajeError = null;
          }
        });
      } catch (e) {
        setStateDialog(() {
          validando = false;
          donanteVerificado = null;
          mensajeError = 'Error al validar donante: $e';
        });
      }
    }

    showDialog(
      barrierDismissible: false,
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              constraints: const BoxConstraints(minWidth: 420),
              contentPadding: const EdgeInsets.all(16.0),
              title: const Text("Agregar donación"),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _rutCtrl,
                            enabled: !validando,
                            decoration: const InputDecoration(
                              border: OutlineInputBorder(),
                              labelText: 'RUT del donante',
                              hintText: 'Ej: 12345678-5',
                            ),
                            onChanged: (_) {
                              if (donanteVerificado != null || mensajeError != null) {
                                setStateDialog(() {
                                  donanteVerificado = null;
                                  mensajeError = null;
                                });
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton(
                          onPressed: validando
                              ? null
                              : () => verificarDonante(_rutCtrl.text, setStateDialog),
                          child: const Text('Validar'),
                        ),
                      ],
                    ),
                    if (donanteVerificado != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.green.shade50,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: Colors.green.shade300),
                        ),
                        child: Text(
                          'Apto: ${donanteVerificado!.nombre} (${donanteVerificado!.rut}) · Tipo ${donanteVerificado!.tipoSangre.etiqueta}',
                          style: TextStyle(
                            color: Colors.green.shade800,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                    if (mensajeError != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: Colors.red.shade300),
                        ),
                        child: Text(
                          mensajeError!,
                          style: TextStyle(color: Colors.red.shade800),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            "Tipo de Sangre",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          DropdownButton<String>(
                            value: donacionTipo,
                            items: ['O-', 'O+', 'A-', 'A+', 'B-', 'B+', 'AB-', 'AB+']
                                .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                                .toList(),
                            onChanged: (nuevoValor) {
                              if (nuevoValor != null) {
                                setStateDialog(() {
                                  donacionTipo = nuevoValor;
                                });
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            "Volumen:",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          SizedBox(
                            width: 100,
                            child: TextField(
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                border: OutlineInputBorder(),
                                labelText: 'ml',
                              ),
                              onChanged: (volUsuario) {
                                if (int.tryParse(volUsuario) != null) {
                                  setStateDialog(() {
                                    donacionVolumen = int.parse(volUsuario);
                                  });
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            "Centro de Origen:",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          SizedBox(
                            width: 240,
                            child: TextField(
                              decoration: const InputDecoration(
                                border: OutlineInputBorder(),
                                labelText: 'Centro',
                              ),
                              onChanged: (centroUsuario) {
                                setStateDialog(() {
                                  donacionCentro = centroUsuario;
                                });
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            "Fecha de Extracción:",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          TextButton(
                            onPressed: () async {
                              await _inputFecha();
                              setStateDialog(() {});
                            },
                            child: Text(
                              donacionFecha == null
                                  ? "Cambiar fecha"
                                  : "${donacionFecha!.toLocal()}".split(' ')[0],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: validando
                      ? null
                      : () {
                    Navigator.of(dialogContext).pop();
                  },
                  child: const Text("Cancelar"),
                ),
                TextButton(
                  onPressed: validando
                      ? null
                      : () async {
                    await verificarDonante(_rutCtrl.text, setStateDialog);
                    if (donanteVerificado == null) return;

                    try {
                      final fechaLlegadaObj = donacionFecha ?? DateTime.now();
                      final fechaVencimientoObj =
                      fechaLlegadaObj.add(const Duration(days: 42));

                      await DatabaseHelper.instance.insertarDonacion(
                        id: 'B-${DateTime.now().millisecondsSinceEpoch}',
                        tipoSangre: donacionTipo,
                        centroOrigen:
                        (donacionCentro == null || donacionCentro!.trim().isEmpty)
                            ? 'Hospital Regional'
                            : donacionCentro!.trim(),
                        fechaLlegada: fechaLlegadaObj,
                        fechaVencimiento: fechaVencimientoObj,
                        volumenMl: donacionVolumen ?? 450,
                        estado: 'Disponible',
                        rutDonante: donanteVerificado!.rut,
                      );

                      if (dialogContext.mounted) {
                        Navigator.of(dialogContext).pop();
                      }

                      if (pantallaContext.mounted) {
                        ScaffoldMessenger.of(pantallaContext)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(
                            SnackBar(
                              content: Text(
                                'Donación registrada para RUT ${donanteVerificado!.rut}.',
                              ),
                            ),
                          );
                        (pantallaContext as Element).markNeedsBuild();
                      }
                    } catch (e) {
                      setStateDialog(() {
                        mensajeError = 'Error al registrar donación: $e';
                      });
                    }
                  },
                  child: const Text("Aceptar"),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: disponible
          ? null
          : Color.fromARGB(255, 227, 220, 228),
        textStyle: TextStyle(
          color: disponible
            ? null
            : Color.fromARGB(255, 152, 146, 153),
          fontWeight: disponible
            ? .w500
            : .normal,
        )
      ),
      onPressed: () {
        disponible
          ? _inputDonacion()
          : null;
      },
      child: const Text('Agregar donación'),
    );
  }
}