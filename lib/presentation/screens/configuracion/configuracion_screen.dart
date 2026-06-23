import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../../../core/constants/app_colors.dart';

class ConfiguracionScreen extends StatelessWidget {
  const ConfiguracionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final theme = context.watch<ThemeProvider>();
    final usuario = auth.usuario;

    final isDark = theme.isDarkMode;
    final bgCard = isDark ? const Color(0xFF18181C) : Colors.white;
    final textPrimary = isDark ? Colors.white : const Color(0xFF1A1A2E);

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F0F12) : const Color(0xFFF4F5F8),
      appBar: AppBar(
        title: const Text('CONFIGURACIÓN DEL SISTEMA', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, letterSpacing: 1.1)),
        backgroundColor: AppColors.rojo,
        foregroundColor: Colors.white,
        centerTitle: true,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 800),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ================= PANALES DE INFORMACIÓN DEL PERFIL =================
                Text('MI PERFIL DE SESIÓN', style: TextStyle(color: textPrimary, fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(color: bgCard, borderRadius: BorderRadius.circular(16)),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 30,
                        backgroundColor: AppColors.rojo.withValues(alpha: 0.1),
                        child: const Icon(Icons.person_rounded, color: AppColors.rojo, size: 32),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(usuario?.nombre ?? 'Cargando...', style: TextStyle(color: textPrimary, fontSize: 18, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 4),
                            Text(usuario?.email ?? 'Sin correo', style: const TextStyle(color: Colors.grey, fontSize: 13)),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                        decoration: BoxDecoration(color: Colors.amber, borderRadius: BorderRadius.circular(20)),
                        // CORREGIDO: .name en lugar de .nombre
                        child: Text(usuario?.rol.name.toUpperCase() ?? 'INVITADO', style: const TextStyle(color: Colors.black87, fontSize: 11, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),

                // ================= PREFERENCIAS DE LA INTERFAZ =================
                Text('PREFERENCIAS DE LA APLICACIÓN', style: TextStyle(color: textPrimary, fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
                const SizedBox(height: 12),
                Container(
                  decoration: BoxDecoration(color: bgCard, borderRadius: BorderRadius.circular(16)),
                  child: Column(
                    children: [
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                        leading: Icon(isDark ? Icons.nightlight_round : Icons.wb_sunny_rounded, color: AppColors.rojo),
                        title: Text('Modo Oscuro Premium', style: TextStyle(color: textPrimary, fontWeight: FontWeight.bold, fontSize: 14)),
                        subtitle: const Text('Cambia el aspecto visual de toda la plataforma de escritorio.', style: TextStyle(color: Colors.grey, fontSize: 12)),
                        trailing: Switch(
                          value: isDark,
                          activeColor: AppColors.rojo,
                          // CORREGIDO: onChanged en lugar de onPressed
                          onChanged: (val) {
                            theme.toggleTheme();
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),

                // ================= GESTIÓN DE OPERADORES (SOLO VISIBLE PARA EL SUPERVISOR) =================
                if (auth.esSupervisor) ...[
                  Text('CONTROL DE PERSONAL EN LÍNEA', style: TextStyle(color: textPrimary, fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
                  const SizedBox(height: 12),
                  Container(
                    decoration: BoxDecoration(color: bgCard, borderRadius: BorderRadius.circular(16)),
                    child: Column(
                      children: [
                        _buildOperadorRow('Operador 1', 'operador1@pda.com', 'Activo en Almacén', textPrimary),
                        const Divider(height: 1, indent: 20, endIndent: 20, color: Colors.white10),
                        _buildOperadorRow('Operador 2', 'operador2@pda.com', 'Activo en Almacén', textPrimary),
                        const Divider(height: 1, indent: 20, endIndent: 20, color: Colors.white10),
                        _buildOperadorRow('Operador 3', 'operador3@pda.com', 'Fuera de Turno', textPrimary, activo: false),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOperadorRow(String nombre, String email, String estado, Color textPrimary, {bool activo = true}) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      leading: Container(
        width: 8, height: 8,
        decoration: BoxDecoration(color: activo ? Colors.green : Colors.grey, shape: BoxShape.circle),
      ),
      title: Text(nombre, style: TextStyle(color: textPrimary, fontWeight: FontWeight.bold, fontSize: 14)),
      subtitle: Text(email, style: const TextStyle(color: Colors.grey, fontSize: 12)),
      trailing: Text(estado, style: TextStyle(color: activo ? Colors.green : Colors.grey, fontSize: 12, fontWeight: FontWeight.w500)),
    );
  }
}