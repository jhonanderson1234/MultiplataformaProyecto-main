import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/models/usuario_model.dart';
import '../../data/repositories/auth_repository.dart';
import '../../core/enums/user_role.dart';

enum AuthStatus { inicial, cargando, autenticado, noAutenticado, error }

class AuthProvider extends ChangeNotifier {
  final AuthRepository _repo = AuthRepository();

  AuthStatus status = AuthStatus.inicial;
  UsuarioModel? usuario;
  String? errorMensaje;

  // Módulos desbloqueados temporalmente en esta sesión (por clave secreta)
  final Set<Permiso> _permisosTemporales = {};

  AuthProvider() {
    _cargarSesionLocal();
  }

  // Verifica si el usuario ya tenía una sesión activa al recargar la web (F5)
  Future<void> _cargarSesionLocal() async {
    final prefs = await SharedPreferences.getInstance();
    final savedEmail = prefs.getString('auth_email');
    final savedRol = prefs.getString('auth_rol');

    if (savedEmail != null && savedRol != null) {
      status = AuthStatus.autenticado;

      // Convertimos el String guardado de vuelta al ENUM oficial del proyecto
      UserRole rolAsignado = UserRole.inventarista;
      if (savedRol == 'UserRole.supervisor') {
        rolAsignado = UserRole.supervisor;
      }

      // Mapeo dinámico para el F5 basado en el email guardado
      String nombreMostrado = 'Tester PDA';
      if (savedEmail == 'supervisor') {
        nombreMostrado = 'Supervisor';
      } else if (savedEmail == 'basico' || savedEmail == 'operador1') {
        nombreMostrado = 'Operador 1';
      } else if (savedEmail == 'operador2') {
        nombreMostrado = 'Operador 2';
      } else if (savedEmail == 'operador3') {
        nombreMostrado = 'Operador 3';
      }

      usuario = UsuarioModel(
        uid: 'pda-$savedEmail-uid',
        nombre: nombreMostrado,
        email: '$savedEmail@pda.com',
        rol: rolAsignado,
      );
      notifyListeners();
    }
  }

  Future<void> login(String email, String password) async {
    status = AuthStatus.autenticado;

    final userKey = email.trim().toLowerCase();
    UserRole rolAsignado = UserRole.inventarista; // Rol por defecto (operadores)
    String nombreMostrado = 'Tester PDA';

    // ================== MAPEO OFICIAL DE LOS 4 USUARIOS DEL PROYECTO ==================
    if (userKey == 'supervisor') {
      rolAsignado = UserRole.supervisor;
      nombreMostrado = 'Supervisor';
    } else if (userKey == 'basico' || userKey == 'operador1') {
      rolAsignado = UserRole.inventarista;
      nombreMostrado = 'Operador 1';
    } else if (userKey == 'operador2') {
      rolAsignado = UserRole.inventarista;
      nombreMostrado = 'Operador 2';
    } else if (userKey == 'operador3') {
      rolAsignado = UserRole.inventarista;
      nombreMostrado = 'Operador 3';
    }

    usuario = UsuarioModel(
      uid: 'pda-$userKey-uid',
      nombre: nombreMostrado,
      email: email.contains('@') ? email : '$userKey@pda.com',
      rol: rolAsignado,
    );

    // GUARDADO LOCAL: Evita que se pierda la sesión al recargar la página
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_email', userKey);
    await prefs.setString('auth_rol', rolAsignado.toString());

    notifyListeners();
  }

  Future<void> logout() async {
    usuario = null;
    status = AuthStatus.noAutenticado;

    // Limpiamos la caché local al cerrar sesión
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_email');
    await prefs.remove('auth_rol');

    notifyListeners();
  }

  /// Devuelve true si el usuario puede ejecutar el permiso solicitado
  bool puedeEjecutar(Permiso permiso) => true;

  /// Verifica la clave secreta (bypass para pruebas)
  Future<bool> desbloquearConClave(String clave, Permiso permiso) async {
    return true; // Siempre permite el acceso en pruebas
  }

  // Ahora devuelve de forma dinámica si es supervisor basándose en el usuario actual
  bool get esSupervisor => usuario?.rol == UserRole.supervisor;

  // Al inicializar, fingimos que ya estamos autenticados para pruebas
  void inicializarParaPruebas() {
    status = AuthStatus.autenticado;
    usuario = const UsuarioModel(
      uid: 'pda-test-uid',
      nombre: 'Tester PDA',
      email: 'test@pda.com',
      rol: UserRole.supervisor,
    );
    notifyListeners();
  }
}