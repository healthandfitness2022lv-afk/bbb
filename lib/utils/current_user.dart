class CurrentUser {
  // Singleton
  static final CurrentUser _instance = CurrentUser._internal();
  factory CurrentUser() => _instance;
  CurrentUser._internal();

  /// Datos del usuario
  String? uid;
  String? name;
  String? role;        // administrador / supervisor / operador
  String? email;
  String? bodega;

  /// Permisos simples (si lo necesitas luego)
  Map<String, bool> permisos = {};

  /// Seteo rápido
  void setUser({
    required String uid,
    required String name,
    required String role,
    required String email,
    String? bodega,
  }) {
    this.uid = uid;
    this.name = name;
    this.role = role;
    this.email = email;
    this.bodega = bodega;
  }

  /// Permiso básico según rol
  bool tienePermiso(String permiso) {
    // Si tienes permisos avanzados, usa el mapa.
    if (permisos.containsKey(permiso)) {
      return permisos[permiso] == true;
    }

    // Si no, aplicamos permisos simples según rol
    switch (role) {
      case 'administrador':
        return true; // acceso completo
      case 'supervisor':
        return permiso != "crearUsuario"; // Ejemplo
      case 'operador':
        return permiso == "crearChecklist" || permiso == "crearReporte";
      default:
        return false;
    }
  }

  /// Reset al cerrar sesión
  void reset() {
    uid = null;
    name = null;
    role = null;
    email = null;
    bodega = null;
    permisos.clear();
  }

  /// 🔧 Stub para compatibilidad con código antiguo
  /// Antes cargabas permisos desde Firestore aquí.
  /// Por ahora no hace nada, solo evita errores en login_screen.
  Future<void> cargarPermisosDesdeFirestore() async {
    // Si más adelante quieres permisos por usuario, puedes:
    //  - leer Firestore,
    //  - llenar el mapa `permisos`,
    //  - y usarlos en tienePermiso().
    return;
  }
}
