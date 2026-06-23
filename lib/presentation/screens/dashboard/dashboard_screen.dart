import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:fl_chart/fl_chart.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/pda_styles.dart';
import '../../../core/enums/user_role.dart';
import '../../../core/enums/merma_tipo.dart';
import '../../providers/auth_provider.dart';
import '../../providers/inventario_provider.dart';
import '../../providers/theme_provider.dart';
import '../../../router/app_router.dart';
import '../../../data/models/merma_model.dart';
import '../../../data/models/producto_model.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  String _seccionActiva = 'Dashboard';

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final inv = context.watch<InventarioProvider>();
    final theme = context.watch<ThemeProvider>();
    final usuario = auth.usuario;

    // DATOS REALES DE FIREBASE
    final productos = inv.productos;
    final productosStockBajo = inv.productosStockBajo;
    final mermas = inv.mermas;

    final totalProductos = productos.length;
    final stockBajo = productosStockBajo.length;
    final conPromocion = inv.productosConPromocion.length;

    final totalMermasHoy = mermas
        .where((m) => _esHoy(m.fecha))
        .fold<int>(0, (sum, m) => sum + m.cantidad);

    final isDark = theme.isDarkMode;
    final bgMain = isDark ? const Color(0xFF0F0F12) : const Color(0xFFF4F5F8);
    final bgCard = isDark ? const Color(0xFF18181C) : Colors.white;
    final textPrimary = isDark ? Colors.white : const Color(0xFF1A1A2E);
    final textMuted = isDark ? Colors.white60 : Colors.grey.shade500;

    return Scaffold(
      backgroundColor: bgMain,
      body: Row(
        children: [
          // ================== SIDEBAR IZQUIERDO MINIMALISTA OPTIMIZADO ==================
          _buildSidebar(context, auth, textMuted),

          // ================== CONTENIDO PRINCIPAL DERECHO ==================
          Expanded(
            child: Column(
              children: [
                // TOP BAR: Buscador, Notificaciones y Perfil
                _buildTopBar(usuario, bgCard, textPrimary, theme),

                // PANEL DE CONTENIDO CON SCROLL
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // FILA SUPERIOR: Bienvenida + Módulos Rápidos
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 4,
                              child: _HeroHeaderCard(
                                saludo: _saludo(),
                                nombre: usuario?.nombre ?? 'Usuario',
                                rol: usuario?.rol.name ?? 'Invitado',
                                fecha: _fechaFormateada(),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(flex: 7, child: _buildAccessModules(bgCard, textPrimary, textMuted)),
                          ],
                        ),
                        const SizedBox(height: 20),

                        // FILA INTERMEDIA: Métricas con Mini-gráficos + Gráficos Grandes
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Columna Izquierda interna: Las 4 métricas apiladas
                            Expanded(
                              flex: 3,
                              child: Column(
                                children: [
                                  _buildMiniChartMetric('Productos', '$totalProductos', 'Total activos en base', Colors.red, bgCard, textPrimary, textMuted),
                                  const SizedBox(height: 12),
                                  _buildMiniChartMetric('Stock Crítico', '$stockBajo', stockBajo > 0 ? 'Requieren atención' : 'Todo en orden', Colors.green, bgCard, textPrimary, textMuted),
                                  const SizedBox(height: 12),
                                  _buildMiniChartMetric('Campañas Activas', '$conPromocion', 'Promociones en tienda', Colors.amber, bgCard, textPrimary, textMuted),
                                  const SizedBox(height: 12),
                                  _buildMiniChartMetric('Mermas Hoy', '$totalMermasHoy und', 'Unidades perdidas hoy', Colors.blue, bgCard, textPrimary, textMuted),
                                ],
                              ),
                            ),
                            const SizedBox(width: 16),

                            // Gráfico de Líneas Central (Movimientos de Inventario)
                            Expanded(
                              flex: 5,
                              child: _buildMainLineChart(bgCard, textPrimary, textMuted),
                            ),
                            const SizedBox(width: 16),

                            // Gráfico de Dona Derecho (Top 5 Productos)
                            Expanded(
                              flex: 3,
                              child: _buildPieChartCard(bgCard, textPrimary, textMuted),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),

                        // FILA INFERIOR: Alertas + Actividad Reciente
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: _buildAlertsPanel(bgCard, textPrimary, textMuted, stockBajo)),
                            const SizedBox(width: 16),
                            Expanded(child: _buildRecentActivityPanel(bgCard, textPrimary, textMuted, mermas, totalProductos)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- SECCIÓN: BARRA LATERAL (SIDEBAR FILTRADO Y REESTRUCTURADO) ---
  Widget _buildSidebar(BuildContext context, AuthProvider auth, Color textMuted) {
    return Container(
      width: 240,
      color: const Color(0xFF111115),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: const Color(0xFFC8102E), borderRadius: BorderRadius.circular(8)),
                child: const Icon(Icons.inventory_2_rounded, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 10),
              const Text('China Business Fast', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
            ],
          ),
          const SizedBox(height: 32),

          _buildSidebarItem(Icons.dashboard_rounded, 'Dashboard', active: _seccionActiva == 'Dashboard'),
          _buildSidebarItem(Icons.inventory_2_outlined, 'Inventario', onTap: () => context.push(AppRouter.productos)),
          _buildSidebarItem(Icons.delete_sweep_outlined, 'Mermas', onTap: () => context.push(AppRouter.mermas)),
          _buildSidebarItem(Icons.qr_code_scanner_rounded, 'Conteo PDA', onTap: () => context.push(AppRouter.inventarioConteo)),

          // BOTÓN MOVIMIENTOS AHORA ENLAZA DIRECTAMENTE AL KARDEX PREMIUM
          _buildSidebarItem(Icons.swap_horiz_rounded, 'Movimientos', onTap: () => context.push(AppRouter.kardex)),
          _buildSidebarItem(Icons.bar_chart_rounded, 'Reportes', onTap: () => context.push(AppRouter.reportes)),
          _buildSidebarItem(Icons.settings_outlined, 'Configuración', onTap: () => context.push('/configuracion')),

          const Spacer(),

          InkWell(
            onTap: () => _confirmarLogout(context, auth),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
              decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(10)),
              child: const Row(
                children: [
                  Icon(Icons.logout_rounded, color: Colors.white60, size: 18),
                  SizedBox(width: 10),
                  Text('Cerrar sesión', style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebarItem(IconData icon, String titulo, {bool active = false, VoidCallback? onTap}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: InkWell(
        onTap: onTap ?? () => setState(() => _seccionActiva = titulo),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            color: active ? const Color(0xFFC8102E) : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              Icon(icon, color: active ? Colors.white : Colors.white60, size: 20),
              const SizedBox(width: 12),
              Text(titulo, style: TextStyle(color: active ? Colors.white : Colors.white70, fontSize: 13, fontWeight: active ? FontWeight.bold : FontWeight.w500)),
            ],
          ),
        ),
      ),
    );
  }

  // --- SECCIÓN: BARRA SUPERIOR (TOP BAR) ---
  Widget _buildTopBar(usuario, Color bgCard, Color textPrimary, ThemeProvider theme) {
    return Container(
      height: 70,
      color: bgCard,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        children: [
          IconButton(icon: const Icon(Icons.menu), onPressed: () {}),
          const SizedBox(width: 12),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('¡Buenos días, ${usuario?.nombre ?? "Supervisor"}!', style: TextStyle(color: textPrimary, fontWeight: FontWeight.bold, fontSize: 14)),
              const Text('Sábado, 20 de junio de 2026', style: TextStyle(color: Colors.grey, fontSize: 11)),
            ],
          ),
          const Spacer(),
          Container(
            width: 300,
            height: 40,
            decoration: BoxDecoration(color: Colors.grey.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(20)),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: const Row(
              children: [
                Icon(Icons.search, color: Colors.grey, size: 18),
                SizedBox(width: 8),
                Expanded(child: TextField(decoration: InputDecoration(hintText: 'Buscar productos...', hintStyle: TextStyle(color: Colors.grey, fontSize: 12), border: InputBorder.none, isDense: true))),
              ],
            ),
          ),
          const SizedBox(width: 20),
          IconButton(
            icon: Icon(theme.isDarkMode ? Icons.wb_sunny_rounded : Icons.nightlight_round, size: 20),
            onPressed: () => theme.toggleTheme(),
          ),
          Stack(
            children: [
              IconButton(icon: const Icon(Icons.notifications_none_rounded, size: 22), onPressed: () {}),
              Positioned(right: 6, top: 6, child: Container(padding: const EdgeInsets.all(4), decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle), child: const Text('3', style: TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold)))),
            ],
          ),
          const SizedBox(width: 12),
          const CircleAvatar(
            radius: 18,
            backgroundColor: Colors.red,
            child: Icon(Icons.person, color: Colors.white, size: 18),
          ),
        ],
      ),
    );
  }

  String _saludo() {
    final hora = DateTime.now().hour;
    if (hora < 12) return 'Buenos días';
    if (hora < 18) return 'Buenas tardes';
    return 'Buenas noches';
  }

  String _fechaFormateada() {
    final now = DateTime.now();
    const dias = ['Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado', 'Domingo'];
    const meses = ['', 'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio', 'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre'];
    return '${dias[now.weekday - 1]}, ${now.day} de ${meses[now.month]}';
  }

  bool _esHoy(DateTime fecha) {
    final hoy = DateTime.now();
    return fecha.year == hoy.year && fecha.month == hoy.month && fecha.day == hoy.day;
  }

  Widget _buildAccessModules(Color bgCard, Color textPrimary, Color textMuted) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(width: 3, height: 14, color: Colors.red),
            const SizedBox(width: 6),
            Text('Módulos de Acceso Rápido', style: TextStyle(color: textPrimary, fontSize: 13, fontWeight: FontWeight.bold)),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _buildMiniModuleItem('Inventario', 'Catálogo de productos', Icons.inventory_2_outlined, Colors.red, bgCard, textPrimary, onTap: () => context.push(AppRouter.productos)),
            const SizedBox(width: 12),
            _buildMiniModuleItem('Mermas', 'Control de pérdidas', Icons.delete_sweep_outlined, Colors.purple, bgCard, textPrimary, onTap: () => context.push(AppRouter.mermas)),
            const SizedBox(width: 12),
            _buildMiniModuleItem('Conteo PDA', 'Escaneo por lote', Icons.qr_code_scanner_rounded, Colors.orange, bgCard, textPrimary, onTap: () => context.push(AppRouter.inventarioConteo)),
            const SizedBox(width: 12),
            _buildMiniModuleItem('Reportes', 'Panel analítico', Icons.bar_chart_rounded, Colors.blue, bgCard, textPrimary, onTap: () => context.push(AppRouter.reportes)),
          ],
        )
      ],
    );
  }

  Widget _buildMiniModuleItem(String title, String subtitle, IconData icon, Color color, Color bgCard, Color textPrimary, {VoidCallback? onTap}) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: bgCard, borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.grey.withValues(alpha: 0.1))),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)), child: Icon(icon, color: color, size: 20)),
              const SizedBox(height: 16),
              Text(title, style: TextStyle(color: textPrimary, fontWeight: FontWeight.bold, fontSize: 13)),
              Text(subtitle, style: const TextStyle(color: Colors.grey, fontSize: 10), overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMiniChartMetric(String title, String val, String rate, Color chartColor, Color bgCard, Color textPrimary, Color textMuted) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: bgCard, borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.grey.withValues(alpha: 0.1))),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: TextStyle(color: textMuted, fontSize: 11, fontWeight: FontWeight.w500)),
              const SizedBox(height: 4),
              Text(val, style: TextStyle(color: textPrimary, fontSize: 22, fontWeight: FontWeight.bold)),
              Text(rate, style: const TextStyle(color: Colors.green, fontSize: 10, fontWeight: FontWeight.w600)),
            ],
          ),
          SizedBox(
            width: 70, height: 40,
            child: LineChart(
                LineChartData(
                    gridData: const FlGridData(show: false),
                    titlesData: const FlTitlesData(show: false),
                    borderData: FlBorderData(show: false),
                    minX: 0, maxX: 4, minY: 0, maxY: 4,
                    lineBarsData: [
                      LineChartBarData(
                        spots: [const FlSpot(0, 1), const FlSpot(1, 2.5), const FlSpot(2, 1.8), const FlSpot(3, 3.5), const FlSpot(4, 3)],
                        isCurved: true, color: chartColor, barWidth: 2, dotData: const FlDotData(show: false),
                      )
                    ]
                )
            ),
          )
        ],
      ),
    );
  }

  Widget _buildMainLineChart(Color bgCard, Color textPrimary, Color textMuted) {
    return Container(
      height: 284,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: bgCard, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.withValues(alpha: 0.1))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Movimientos de Inventario (Últimos 7 días)', style: TextStyle(color: textPrimary, fontWeight: FontWeight.bold, fontSize: 13)),
          const SizedBox(height: 20),
          Expanded(
            child: LineChart(
                LineChartData(
                    gridData: const FlGridData(show: true, drawVerticalLine: false, horizontalInterval: 200),
                    borderData: FlBorderData(show: false),
                    titlesData: const FlTitlesData(
                      rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    ),
                    lineBarsData: [
                      LineChartBarData(
                        spots: [const FlSpot(0, 400), const FlSpot(1, 550), const FlSpot(2, 600), const FlSpot(3, 580), const FlSpot(4, 700)],
                        isCurved: true, color: Colors.green, barWidth: 3, dotData: const FlDotData(show: false),
                      ),
                      LineChartBarData(
                        spots: [const FlSpot(0, 300), const FlSpot(1, 350), const FlSpot(2, 480), const FlSpot(3, 410), const FlSpot(4, 520)],
                        isCurved: true, color: Colors.red, barWidth: 3, dotData: const FlDotData(show: false),
                      ),
                    ]
                )
            ),
          )
        ],
      ),
    );
  }

  Widget _buildPieChartCard(Color bgCard, Color textPrimary, Color textMuted) {
    return Container(
      height: 284,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: bgCard, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.withValues(alpha: 0.1))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Top 5 Productos (Stock)', style: TextStyle(color: textPrimary, fontWeight: FontWeight.bold, fontSize: 13)),
          const SizedBox(height: 20),
          Expanded(
            child: PieChart(
                PieChartData(
                    sectionsSpace: 4, centerSpaceRadius: 45,
                    sections: [
                      PieChartSectionData(color: Colors.red, value: 35, title: '', radius: 18),
                      PieChartSectionData(color: Colors.amber, value: 25, title: '', radius: 18),
                      PieChartSectionData(color: Colors.green, value: 20, title: '', radius: 18),
                      PieChartSectionData(color: Colors.blue, value: 15, title: '', radius: 18),
                    ]
                )
            ),
          )
        ],
      ),
    );
  }

  Widget _buildAlertsPanel(Color bgCard, Color textPrimary, Color textMuted, int stockBajo) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: bgCard, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Alertas y Notificaciones', style: TextStyle(color: textPrimary, fontWeight: FontWeight.bold, fontSize: 14)),
          const SizedBox(height: 12),

          _buildAlertTile(
              Icons.warning_amber_rounded,
              Colors.orange,
              'Stock crítico detectado',
              'Hay $stockBajo producto(s) por debajo del mínimo.'
          ),

          _buildAlertTile(
              Icons.qr_code_scanner,
              Colors.blue,
              'Conteo pendiente',
              'Hay 3 conteos PDA en cola.'
          ),
        ],
      ),
    );
  }

  Widget _buildAlertTile(IconData icon, Color color, String title, String subtitle) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: color.withValues(alpha: 0.1), shape: BoxShape.circle), child: Icon(icon, color: color, size: 18)),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 11, color: Colors.grey)),
      trailing: const Icon(Icons.chevron_right_rounded, color: Colors.grey),
    );
  }

  Widget _buildRecentActivityPanel(Color bgCard, Color textPrimary, Color textMuted, List<MermaModel> mermas, int totalProductos) {
    String ultimoProductoMerma = mermas.isNotEmpty ? mermas.first.nombreProducto : "Ninguno";
    int ultimaCantidadMerma = mermas.isNotEmpty ? mermas.first.cantidad : 0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: bgCard, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Actividad Recent', style: TextStyle(color: textPrimary, fontWeight: FontWeight.bold, fontSize: 14)),
          const SizedBox(height: 12),

          _buildActivityTile(
              Colors.green,
              'Entrada de mercancía',
              'Catálogo actualizado: $totalProductos productos activos.',
              '10:30 a.m.'
          ),

          _buildActivityTile(
              Colors.purple,
              'Merma registrada',
              mermas.isNotEmpty
                  ? 'Última: $ultimoProductoMerma (-$ultimaCantidadMerma und)'
                  : 'Sin mermas registradas el día de hoy.',
              mermas.isNotEmpty ? 'Hoy' : 'Ayer'
          ),
        ],
      ),
    );
  }

  Widget _buildActivityTile(Color dotColor, String action, String desc, String time) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Container(width: 8, height: 8, decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle)),
      title: Text(action, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
      subtitle: Text(desc, style: const TextStyle(fontSize: 11, color: Colors.grey), overflow: TextOverflow.ellipsis),
      trailing: Text(time, style: const TextStyle(fontSize: 11, color: Colors.grey)),
    );
  }

  void _confirmarLogout(BuildContext context, AuthProvider auth) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Cerrar sesión'),
        content: const Text('¿Deseas salir del sistema?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await auth.logout();
              if (!mounted) return;
              context.go(AppRouter.login);
            },
            child: const Text('Salir'),
          ),
        ],
      ),
    );
  }
}

class _HeroHeaderCard extends StatelessWidget {
  final String saludo; final String nombre; final String rol; final String fecha;
  const _HeroHeaderCard({required this.saludo, required this.nombre, required this.rol, required this.fecha});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 180,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(colors: [Color(0xFFE53935), Color(0xFFB71C1C)], begin: Alignment.topLeft, end: Alignment.bottomRight),
      ),
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(saludo.toUpperCase(), style: const TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
              const SizedBox(height: 4),
              Text(nombre, style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(color: Colors.amber, borderRadius: BorderRadius.circular(20)), child: Text(rol, style: const TextStyle(color: Colors.black87, fontSize: 11, fontWeight: FontWeight.bold))),
              const SizedBox(height: 8),
              Text(fecha, style: const TextStyle(color: Colors.white70, fontSize: 11)),
            ],
          ),
          Positioned(
            right: 0, bottom: 0, top: 0,
            child: Opacity(opacity: 0.15, child: const Icon(Icons.assignment_turned_in_rounded, size: 120, color: Colors.white)),
          ),
        ],
      ),
    );
  }
}