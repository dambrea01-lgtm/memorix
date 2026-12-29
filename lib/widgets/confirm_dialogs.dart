/// Diálogos reutilizables de doble confirmación para borrados destructivos.
library;

import 'package:flutter/material.dart';

/// Ejecuta una **doble confirmación** secuencial antes de borrar un elemento.
///
/// Paso 1: pregunta inicial identificando [itemLabel].
/// Paso 2: confirmación definitiva Sí/No explicando [warningDetail].
/// Devuelve `true` únicamente si el usuario confirma ambos pasos.
Future<bool> showDoubleConfirmDeleteDialog(
  BuildContext context, {
  required String itemLabel,
  required String warningDetail,
}) async {
  // Paso 1: primera confirmación informativa.
  final firstConfirm = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text('Eliminar "$itemLabel"'),
      content: Text(
        '¿Seguro que deseas eliminar "$itemLabel"?\n\n$warningDetail',
        style: const TextStyle(height: 1.4),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Continuar'),
        ),
      ],
    ),
  );

  if (firstConfirm != true || !context.mounted) return false;

  // Paso 2: confirmación definitiva Sí / No.
  final secondConfirm = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      icon: const Icon(
        Icons.warning_amber_rounded,
        color: Colors.redAccent,
        size: 38,
      ),
      title: const Text('Segunda confirmación requerida'),
      content: Text(
        'Esta acción es irreversible. ¿Confirmas definitivamente que quieres eliminar "$itemLabel"?',
        style: const TextStyle(height: 1.4),
      ),
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('No, conservar'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Sí, eliminar'),
        ),
      ],
    ),
  );

  return secondConfirm == true;
}
