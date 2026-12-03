import 'package:flutter/material.dart';
import 'package:ing_software/models/donante.dart';
import 'package:ing_software/services/database_helper.dart';
import 'package:ing_software/services/donantes_service.dart';

/// Abre el popup para registrar la evaluación de elegibilidad de [donante].
/// Devuelve "true" si se guardó correctamente, "false" o "null" en caso contrario.
Future<bool?> mostrarPopupEvaluarDonante(
  BuildContext context,
  Donante donante,
) {
  return showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => _PopupEvaluarDonanteDialog(donante: donante),
  );
}

class _PopupEvaluarDonanteDialog extends StatefulWidget {
  final Donante donante;

  const _PopupEvaluarDonanteDialog({required this.donante});

  @override
  State<_PopupEvaluarDonanteDialog> createState() =>
      _PopupEvaluarDonanteDialogState();
}

class _PopupEvaluarDonanteDialogState
    extends State<_PopupEvaluarDonanteDialog> {
  /// `null` mientras el donante no tenga evaluación y no se elija una.
  EstadoElegibilidad? _estado;
  DateTime? _fechaDiferido;
  String? _error;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    final donante = widget.donante;
    if (donante.estado != EstadoElegibilidad.sinEvaluar) {
      _estado = donante.estado;
    }
    final fecha = donante.fechaDiferido;
    if (fecha != null && !fecha.isBefore(_manana())) _fechaDiferido = fecha;
  }

  static DateTime _manana() {
    final hoy = DateTime.now();
    return DateTime(hoy.year, hoy.month, hoy.day + 1);
  }

  Future<void> _seleccionarFecha() async {
    final manana = _manana();
    final seleccion = await showDatePicker(
      context: context,
      initialDate: _fechaDiferido ?? manana,
      firstDate: manana,
      lastDate: DateTime(manana.year + 100),
    );
    if (seleccion != null && mounted) {
      setState(() => _fechaDiferido = seleccion);
    }
  }

  Future<void> _guardar() async {
    setState(() {
      _error = null;
      _guardando = true;
    });

    try {
      final servicio = await DatabaseHelper.instance.obtenerDonantesService();
      await servicio.registrarElegibilidad(
        widget.donante.rut,
        _estado!,
        fechaDiferido: _fechaDiferido,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _guardando = false;
        _error = e is DatosDonanteInvalidosException
            ? e.errores.values.join('\n')
            : 'No se pudo guardar la evaluación: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final fecha = _fechaDiferido;

    return AlertDialog(
      title: const Text('Evaluar donante'),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('${widget.donante.nombre} (${widget.donante.rut})'),
              const SizedBox(height: 16),
              SegmentedButton<EstadoElegibilidad>(
                showSelectedIcon: false,
                emptySelectionAllowed: _estado == null,
                segments: const [
                  ButtonSegment(
                    value: EstadoElegibilidad.apto,
                    label: Text('Apto'),
                  ),
                  ButtonSegment(
                    value: EstadoElegibilidad.diferido,
                    label: Text('Diferido'),
                  ),
                  ButtonSegment(
                    value: EstadoElegibilidad.rechazado,
                    label: Text('Rechazado'),
                  ),
                ],
                selected: {?_estado},
                onSelectionChanged: _guardando
                    ? null
                    : (seleccion) => setState(() => _estado = seleccion.first),
              ),
              if (_estado == EstadoElegibilidad.diferido) ...[
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Podrá donar desde:'),
                    TextButton.icon(
                      onPressed: _guardando ? null : _seleccionarFecha,
                      icon: const Icon(Icons.calendar_today, size: 16),
                      label: Text(
                        fecha == null
                            ? 'Elegir fecha'
                            : Donante.fechaComoTexto(fecha),
                      ),
                    ),
                  ],
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(
                  _error!,
                  style: TextStyle(color: Colors.red.shade700, fontSize: 13),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _guardando ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _guardando || _estado == null ? null : _guardar,
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}
