import 'package:flutter/material.dart';
import 'package:ing_software/models/donante.dart';
import 'package:ing_software/services/database_helper.dart';
import 'package:ing_software/services/donantes_service.dart';
import 'package:ing_software/utils/rut.dart';

/// Abre el popup para registrar un nuevo donante.
/// Devuelve "true" si se registró correctamente, "false" o "null" en caso contrario.
Future<bool?> mostrarPopupAgregarDonante(BuildContext context) {
  return showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => const _PopupAgregarDonanteDialog(),
  );
}

class _PopupAgregarDonanteDialog extends StatefulWidget {
  const _PopupAgregarDonanteDialog();

  @override
  State<_PopupAgregarDonanteDialog> createState() =>
      _PopupAgregarDonanteDialogState();
}

class _PopupAgregarDonanteDialogState
    extends State<_PopupAgregarDonanteDialog> {
  final _formKey = GlobalKey<FormState>();
  final _rutCtrl = TextEditingController();
  final _nombreCtrl = TextEditingController();
  final _pesoCtrl = TextEditingController();
  final _telefonoCtrl = TextEditingController();

  TipoSangre _tipoSangre = TipoSangre.oPos;
  DateTime _fechaNacimiento = DateTime(2000, 1, 1);
  String? _errorGeneral;
  bool _guardando = false;

  @override
  void dispose() {
    _rutCtrl.dispose();
    _nombreCtrl.dispose();
    _pesoCtrl.dispose();
    _telefonoCtrl.dispose();
    super.dispose();
  }

  Future<void> _seleccionarFechaNacimiento() async {
    final hoy = DateTime.now();
    final seleccion = await showDatePicker(
      context: context,
      initialDate: _fechaNacimiento.isAfter(hoy) ? hoy : _fechaNacimiento,
      firstDate: DateTime(1920),
      lastDate: hoy,
    );
    if (seleccion != null) {
      setState(() {
        _fechaNacimiento = seleccion;
      });
    }
  }

  Future<void> _guardar() async {
    setState(() => _errorGeneral = null);
    if (!_formKey.currentState!.validate()) return;

    final peso = double.tryParse(_pesoCtrl.text.trim().replaceAll(',', '.'));
    if (peso == null || peso <= 0) {
      setState(() => _errorGeneral = 'Ingresa un peso válido mayor a 0.');
      return;
    }

    setState(() => _guardando = true);

    try {
      final servicio = await DatabaseHelper.instance.obtenerDonantesService();
      final candidato = Donante(
        rut: _rutCtrl.text.trim(),
        nombre: _nombreCtrl.text.trim(),
        fechaNacimiento: _fechaNacimiento,
        pesoKg: peso,
        tipoSangre: _tipoSangre,
        telefono: _telefonoCtrl.text.trim(),
      );

      await servicio.registrarDonante(candidato, hoy: DateTime.now());

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on RutInvalidoException catch (e) {
      setState(() {
        _guardando = false;
        _errorGeneral = e.toString();
      });
    } on DonanteDuplicadoException catch (e) {
      setState(() {
        _guardando = false;
        _errorGeneral = e.toString();
      });
    } on DatosDonanteInvalidosException catch (e) {
      setState(() {
        _guardando = false;
        _errorGeneral = e.errores.values.join('\n');
      });
    } catch (e) {
      setState(() {
        _guardando = false;
        _errorGeneral = 'No se pudo registrar el donante: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Registrar nuevo donante'),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _rutCtrl,
                  enabled: !_guardando,
                  decoration: const InputDecoration(
                    labelText: 'RUT del donante',
                    hintText: 'Ej: 12345678-5 o 12.345.678-5',
                    border: OutlineInputBorder(),
                  ),
                  validator: (valor) {
                    if (valor == null || valor.trim().isEmpty) {
                      return 'El RUT es obligatorio.';
                    }
                    if (!Rut.esValido(valor)) {
                      return 'RUT inválido o dígito verificador incorrecto.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _nombreCtrl,
                  enabled: !_guardando,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Nombre completo',
                    border: OutlineInputBorder(),
                  ),
                  validator: (valor) => (valor == null || valor.trim().isEmpty)
                      ? 'El nombre es obligatorio.'
                      : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<TipoSangre>(
                  value: _tipoSangre,
                  decoration: const InputDecoration(
                    labelText: 'Tipo de sangre',
                    border: OutlineInputBorder(),
                  ),
                  items: TipoSangre.values
                      .map(
                        (t) => DropdownMenuItem(
                      value: t,
                      child: Text(t.etiqueta),
                    ),
                  )
                      .toList(),
                  onChanged: _guardando
                      ? null
                      : (valor) {
                    if (valor != null) {
                      setState(() => _tipoSangre = valor);
                    }
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _pesoCtrl,
                        enabled: !_guardando,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Peso (kg)',
                          border: OutlineInputBorder(),
                        ),
                        validator: (valor) {
                          final n = double.tryParse(
                            (valor ?? '').trim().replaceAll(',', '.'),
                          );
                          if (n == null || n <= 0) {
                            return 'Peso > 0';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _telefonoCtrl,
                        enabled: !_guardando,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Teléfono',
                          border: OutlineInputBorder(),
                        ),
                        validator: (valor) =>
                        (valor == null || valor.trim().isEmpty)
                            ? 'Teléfono requerido'
                            : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Fecha de nacimiento:',
                      style: TextStyle(fontWeight: FontWeight.w500),
                    ),
                    TextButton.icon(
                      onPressed: _guardando ? null : _seleccionarFechaNacimiento,
                      icon: const Icon(Icons.calendar_today, size: 16),
                      label: Text(Donante.fechaComoTexto(_fechaNacimiento)),
                    ),
                  ],
                ),
                if (_errorGeneral != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _errorGeneral!,
                    style: TextStyle(color: Colors.red.shade700, fontSize: 13),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _guardando ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _guardando ? null : _guardar,
          child: _guardando
              ? const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
              : const Text('Guardar donante'),
        ),
      ],
    );
  }
}