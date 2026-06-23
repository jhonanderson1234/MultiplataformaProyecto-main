import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/enums/merma_tipo.dart';
import '../../../core/utils/date_helper.dart';
import '../../providers/auth_provider.dart';
import '../../providers/inventario_provider.dart';
import '../../../router/app_router.dart';
import '../../providers/theme_provider.dart';

class ReportesScreen extends StatelessWidget {
  const ReportesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth      = context.watch<AuthProvider>();
    final inventario = context.watch<InventarioProvider>();
    final theme      = context.watch<ThemeProvider>();

    // MANTENEMOS TU LÓGICA DE MÉTRICAS EXACTA
    final totalProductos  = inventario.productos.length;
    final stockBajo       = inventario.productosStockBajo;
    final conPromocion    = inventario.productosConPromocion;
    final todasMermas     = inventario.mermas;

    final valorInventario = inventario.productos
        .fold<double>(0, (sum, p) => sum + (p.precio * p.stock));

    final mermasPorTipo = <MermaTipo, int>{};
    for (final m in todasMermas) {
      mermasPorTipo[m.tipo] = (mermasPorTipo[m.tipo] ?? 0) + m.cantidad;
    }

    // ADAPTACIÓN DE COLORES PARA TU CONTROL MODO OSCURO PREMIUM
    final isDark = theme.isDarkMode;
    final bgMain = isDark ? const Color(0xFF0F0F12) : const Color(0xFFF4F5F8);
    final bgCard = isDark ? const Color(0xFF18181C) : Colors.white;
    final textPrimary = isDark ? Colors.white : const Color(0xFF1A1A2E);
    final textMuted = isDark ? Colors.white60 : Colors.grey.shade600;

    return Scaffold(
      backgroundColor: bgMain,
      appBar: AppBar(
        backgroundColor: AppColors.rojo,
        foregroundColor: Colors.white,
        title: const Text('Reportes', style: TextStyle(fontWeight: FontWeight.bold)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go(AppRouter.dashboard),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // Cabecera del reporte
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.rojo,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Reporte General de Inventario',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(
                    'Generado: ${DateHelper.formatearConHora(DateTime.now())}',
                    style: const TextStyle(
                        color: Colors.white70, fontSize: 12),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Por: ${auth.usuario?.nombre ?? ''}',
                    style: const TextStyle(
                        color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),
            _SectionHeader(titulo: 'Resumen General', textColor: textPrimary),

            // Cards de métricas en Grid adaptado
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.5,
              children: [
                _MetricaCard(
                  titulo: 'Total Productos',
                  valor: '$totalProductos',
                  icono: Icons.inventory_2_outlined,
                  color: AppColors.rojo,
                  bgCard: bgCard,
                  textMuted: textMuted,
                ),
                _MetricaCard(
                  titulo: 'Valor Inventario',
                  valor: 'S/ ${valorInventario.toStringAsFixed(2)}',
                  icono: Icons.monetization_on_outlined,
                  color: const Color(0xFF4CAF50), // Verde stock premium unificado
                  bgCard: bgCard,
                  textMuted: textMuted,
                ),
                _MetricaCard(
                  titulo: 'Stock Bajo',
                  valor: '${stockBajo.length}',
                  icono: Icons.warning_amber_rounded,
                  color: Colors.orange,
                  bgCard: bgCard,
                  textMuted: textMuted,
                ),
                _MetricaCard(
                  titulo: 'En Promoción',
                  valor: '${conPromocion.length}',
                  icono: Icons.local_offer_outlined,
                  color: Colors.amber,
                  bgCard: bgCard,
                  textMuted: textMuted,
                ),
              ],
            ),

            const SizedBox(height: 20),
            _SectionHeader(titulo: 'Mermas por Tipo', textColor: textPrimary),

            // Tabla de mermas por tipo corregida
            Container(
              decoration: BoxDecoration(
                color: bgCard,
                borderRadius: BorderRadius.circular(12),
              ),
              child: mermasPorTipo.isEmpty
                  ? const Padding(
                padding: EdgeInsets.all(20),
                child: Center(
                  child: Text('No hay mermas registradas',
                      style: TextStyle(color: Colors.grey)),
                ),
              )
                  : Column(
                children: MermaTipo.values.map((tipo) {
                  final cantidad = mermasPorTipo[tipo] ?? 0;
                  return _FilaMerma(tipo: tipo, cantidad: cantidad, textPrimary: textPrimary);
                }).toList(),
              ),
            ),

            const SizedBox(height: 20),
            _SectionHeader(titulo: 'Productos con Stock Bajo', textColor: textPrimary),

            if (stockBajo.isEmpty)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: bgCard,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.check_circle_outline, color: Color(0xFF4CAF50)),
                    SizedBox(width: 8),
                    Text('Todos los productos tienen stock suficiente', style: TextStyle(color: Colors.grey)),
                  ],
                ),
              )
            else
              Container(
                decoration: BoxDecoration(
                  color: bgCard,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: stockBajo.map((p) {
                    return ListTile(
                      leading: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: Colors.red.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.warning_amber_rounded,
                            color: Colors.red, size: 20),
                      ),
                      title: Text(p.nombre,
                          style: TextStyle(fontWeight: FontWeight.w600, color: textPrimary)),
                      subtitle: Text('Código: ${p.codigo}', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('Stock: ${p.stock}',
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.red)),
                          Text('Real: ${p.stockReal}',
                              style: const TextStyle(
                                  fontSize: 11, color: Colors.grey)),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),

            const SizedBox(height: 20),
            _SectionHeader(titulo: 'Productos en Promoción Activa', textColor: textPrimary),

            if (conPromocion.isEmpty)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: bgCard,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: textMuted),
                    const SizedBox(width: 8),
                    const Text('No hay promociones activas en este momento', style: TextStyle(color: Colors.grey)),
                  ],
                ),
              )
            else
              Container(
                decoration: BoxDecoration(
                  color: bgCard,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: conPromocion.map((p) {
                    return ListTile(
                      leading: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: Colors.amber.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.local_offer_outlined,
                            color: Colors.amber, size: 20),
                      ),
                      title: Text(p.nombre,
                          style: TextStyle(fontWeight: FontWeight.w600, color: textPrimary)),
                      subtitle: p.finPromocion != null
                          ? Text(
                          'Hasta: ${DateHelper.formatear(p.finPromocion!)}',
                          style: const TextStyle(fontSize: 12, color: Colors.grey))
                          : null,
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'S/ ${p.precioPromocion?.toStringAsFixed(2) ?? '-'}',
                            style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: AppColors.rojo),
                          ),
                          Text(
                            'Normal: S/ ${p.precio.toStringAsFixed(2)}',
                            style: const TextStyle(
                                fontSize: 11,
                                color: Colors.grey,
                                decoration: TextDecoration.lineThrough),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

// ── WIDGETS INTERNOS CONFIGURADOS Y COMPILANDO SIN ERRORES ──

class _SectionHeader extends StatelessWidget {
  final String titulo;
  final Color textColor;
  const _SectionHeader({required this.titulo, required this.textColor});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 18,
            decoration: BoxDecoration(
              color: AppColors.rojo,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            titulo,
            style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: textColor),
          ),
        ],
      ),
    );
  }
}

class _MetricaCard extends StatelessWidget {
  final String titulo;
  final String valor;
  final IconData icono;
  final Color color;
  final Color bgCard;
  final Color textMuted;

  const _MetricaCard({
    required this.titulo,
    required this.valor,
    required this.icono,
    required this.color,
    required this.bgCard,
    required this.textMuted,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bgCard,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icono, color: color, size: 24),
          const SizedBox(height: 8),
          Text(
            valor,
            style: TextStyle(
                fontSize: 18, fontWeight: FontWeight.bold, color: color),
          ),
          const SizedBox(height: 2),
          Text(
            titulo,
            style: TextStyle(fontSize: 11, color: textMuted),
          ),
        ],
      ),
    );
  }
}

class _FilaMerma extends StatelessWidget {
  final MermaTipo tipo;
  final int cantidad;
  final Color textPrimary;

  const _FilaMerma({required this.tipo, required this.cantidad, required this.textPrimary});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Colors.white10),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(tipo.etiqueta,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: textPrimary)),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: cantidad > 0
                  ? Colors.red.withValues(alpha: 0.1)
                  : Colors.grey.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '$cantidad unidades',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: cantidad > 0 ? Colors.redAccent : Colors.grey,
              ),
            ),
          ),
        ],
      ),
    );
  }
}