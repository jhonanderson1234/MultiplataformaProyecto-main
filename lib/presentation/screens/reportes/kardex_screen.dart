import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/enums/tipo_movimiento.dart';
import '../../../core/utils/date_helper.dart';
import '../../providers/inventario_provider.dart';
import '../../providers/theme_provider.dart'; // IMPORTADO PARA EL MODO OSCURO
import '../../../router/app_router.dart';

class KardexScreen extends StatefulWidget {
  const KardexScreen({super.key});

  @override
  State<KardexScreen> createState() => _KardexScreenState();
}

class _KardexScreenState extends State<KardexScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<InventarioProvider>().escucharMovimientos();
    });
  }

  @override
  Widget build(BuildContext context) {
    final inventario = context.watch<InventarioProvider>();
    final theme = context.watch<ThemeProvider>();
    final movimientos = inventario.movimientos;

    // ADAPTACIÓN DE COLORES DINÁMICOS PREMIUM
    final isDark = theme.isDarkMode;
    final bgMain = isDark ? const Color(0xFF0F0F12) : const Color(0xFFF4F5F8);
    final bgCard = isDark ? const Color(0xFF18181C) : Colors.white;
    final textPrimary = isDark ? Colors.white : const Color(0xFF1A1A2E);
    final textMuted = isDark ? Colors.white60 : Colors.grey.shade600;

    return Scaffold(
      backgroundColor: bgMain,
      appBar: AppBar(
        title: const Text('HISTORIAL DE MOVIMIENTOS Y KARDEX', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, letterSpacing: 1.0)),
        backgroundColor: AppColors.rojo,
        foregroundColor: Colors.white,
        centerTitle: true,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          onPressed: () => context.go(AppRouter.dashboard),
        ),
      ),
      body: movimientos.isEmpty
          ? Center(
        child: Text(
          'No hay movimientos registrados en el almacén.',
          style: TextStyle(color: textMuted, fontSize: 13),
        ),
      )
          : ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        itemCount: movimientos.length,
        itemBuilder: (context, index) {
          final mov = movimientos[index];

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: bgCard,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.grey.withValues(alpha: isDark ? 0.05 : 0.1)),
            ),
            child: Row(
              children: [
                // ICONO CIRCULAR DE ESTADO
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _getColorForTipo(mov.tipo).withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: _getIconForTipo(mov.tipo),
                ),
                const SizedBox(width: 16),

                // DETALLES DEL MOVIMIENTO (LOGS EN TIEMPO REAL)
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        mov.productoNombre,
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: textPrimary),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.psychology_alt_outlined, size: 12, color: textMuted),
                          const SizedBox(width: 4),
                          Text('Motivo: ${mov.motivo}', style: TextStyle(color: textMuted, fontSize: 12)),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          const Icon(Icons.person_outline_rounded, size: 12, color: AppColors.rojo),
                          const SizedBox(width: 4),
                          // DESTACAMOS AL OPERADOR RESPONSABLE EN NEGRITA
                          Text(
                            'Realizado por: ',
                            style: TextStyle(color: textMuted, fontSize: 11),
                          ),
                          Text(
                            mov.usuarioNombre,
                            style: TextStyle(color: textPrimary, fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                          Text(
                            '  ·  ${DateHelper.formatearConHora(mov.fecha)}',
                            style: TextStyle(color: textMuted, fontSize: 11),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // CANTIDAD IMPACTADA (+ / -)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: _getColorForTipo(mov.tipo).withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${mov.cantidad > 0 ? "+" : ""}${mov.cantidad} und',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: _getColorForTipo(mov.tipo),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _getIconForTipo(TipoMovimiento tipo) {
    switch (tipo) {
      case TipoMovimiento.entrada:
        return const Icon(Icons.add_circle_outline_rounded, color: Color(0xFF4CAF50), size: 18);
      case TipoMovimiento.salida:
        return const Icon(Icons.remove_circle_outline_rounded, color: Colors.orange, size: 18);
      case TipoMovimiento.merma:
        return const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 18);
      case TipoMovimiento.ajuste:
        return const Icon(Icons.edit_note_rounded, color: Colors.blue, size: 20);
      case TipoMovimiento.inicial:
        return const Icon(Icons.inventory_2_outlined, color: Colors.teal, size: 18);
    }
  }

  Color _getColorForTipo(TipoMovimiento tipo) {
    switch (tipo) {
      case TipoMovimiento.entrada:
        return const Color(0xFF4CAF50);
      case TipoMovimiento.salida:
        return Colors.orange;
      case TipoMovimiento.merma:
        return Colors.redAccent;
      case TipoMovimiento.ajuste:
        return Colors.blue;
      case TipoMovimiento.inicial:
        return Colors.teal;
    }
  }
}