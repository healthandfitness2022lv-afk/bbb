import 'dart:ui';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:inventario_app/utils/current_user.dart';
import 'package:inventario_app/presentation/checklists/my_checklists_screen.dart';
import 'package:inventario_app/presentation/checklists/checklist_templates_list_screen.dart';
import 'package:inventario_app/presentation/checklists/checklist_templates_admin_screen.dart';
import 'package:inventario_app/presentation/plotter/plotter_jobs_list_screen.dart';
import 'package:inventario_app/presentation/screens/profile_screen.dart';
import 'package:inventario_app/presentation/screens/notifications_screen.dart';



class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  String? _selectedOption;
  String userName = "Usuario";
  late AnimationController _logoController;

  // 👇 Contador para taps en el logo
  int _logoTapCount = 0;
  DateTime? _lastLogoTapTime;

  @override
  void initState() {
    super.initState();
    _logoController = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    )..repeat(reverse: true);
    _loadUserName();
  }

  Future<void> _loadUserName() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final doc =
          await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      final data = doc.data();

      if (data != null) {
        setState(() {
          userName = data["Nombre"] ?? data["nombre"] ?? "Usuario";
        });
      }
    }
  }

  @override
  void dispose() {
    _logoController.dispose();
    super.dispose();
  }

  OverlayEntry? _notificationsOverlay;

void _showNotifications(BuildContext context) {
  // si ya está abierto, cerrarlo
  if (_notificationsOverlay != null) {
    _hideNotifications();
    return;
  }

  final overlay = Overlay.of(context);

  _notificationsOverlay = OverlayEntry(
    builder: (context) => Stack(
      children: [
        // 🔥 tocar fuera cierra
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: _hideNotifications,
          ),
        ),

        // 🔔 ventanita
        Positioned(
          top: 80,
          right: 16,
          child: Material(
            elevation: 8,
            borderRadius: BorderRadius.circular(12),
            child: NotificationsDropdown(
  onClose: _hideNotifications,
),

          ),
        ),
      ],
    ),
  );

  overlay.insert(_notificationsOverlay!);
}

void _hideNotifications() {
  _notificationsOverlay?.remove();
  _notificationsOverlay = null;
}



  /// Prioridad de roles para poder filtrar opciones por rol mínimo
  int _rolePriority(String role) {
    switch (role) {
      case 'operador':
        return 0;
      case 'supervisor':
        return 1;
      case 'administrador':
        return 2;
      default:
        return 0;
    }
  }

  bool _hasRoleAtLeast(String minRole) {
    final current = _rolePriority(CurrentUser().role ?? 'operador');
    final required = _rolePriority(minRole);
    return current >= required;
  }

  /// Maneja los taps en el logo (4 taps en menos de 2 segundos)
  void _handleLogoTap() {
    final now = DateTime.now();

    // Si pasó mucho tiempo desde el último tap, reseteamos
    if (_lastLogoTapTime == null ||
        now.difference(_lastLogoTapTime!) > const Duration(seconds: 2)) {
      _logoTapCount = 0;
    }

    _logoTapCount++;
    _lastLogoTapTime = now;

    if (_logoTapCount >= 4) {
      _logoTapCount = 0; // reset para la próxima vez

      Navigator.of(context).push(
  MaterialPageRoute(
    builder: (_) => const PlotterJobsListScreen(),
  ),
);

    }
  }

  /// Opciones del menú lateral según rol
  List<Map<String, dynamic>> _buildOptions() {
    final all = <Map<String, dynamic>>[
      // 🧰 MI TRABAJO DIARIO (OPERADOR)
      {
        "title": "Menú operador",
        "icon": Icons.work_outline,
        "minRole": "operador",
        "submenu": [
          {
            "title": "Mis equipos asignados",
            "route": "/misEquipos",
            "help": "Ver los equipos que tienes asociados.",
            "minRole": "operador",
          },
          {
            "title": "Nuevo checklist",
            // sin route, lo manejas por título en onTap
            "help": "Completar la inspección diaria del equipo asignado.",
            "minRole": "operador",
          },
          {
            "title": "Mis checklists",
            // sin route, lo manejas por título en onTap
            "help": "Ver el historial de checklists enviados.",
            "minRole": "operador",
          },
        ],
      },

      // 🛠️ GESTIÓN Y ADMINISTRACIÓN (SUPERVISOR / ADMIN)
      {
        "title": "Gestión y administración",
        "icon": Icons.dashboard_customize,
        "minRole": "supervisor",
        "submenu": [
          // EQUIPOS
          {
            "title": "Lista de equipos",
            "route": "/equipos",
            "help": "Ver todos los equipos registrados en la faena.",
            "minRole": "supervisor",
          },
          // CHECKLISTS (PLANTILLAS + PANEL)
          {
            "title": "Plantillas de checklist",
            "help":
                "Crear y administrar plantillas que luego llenarán los operadores.",
            "minRole": "supervisor",
            "special": "createTemplate", // lo sigues manejando en onTap
          },
          {
            "title": "Checklists del día",
            "route": "/panel/checklistsDia",
            "help":
                "Revisar los checklists de la jornada por equipo y operador.",
            "minRole": "supervisor",
          },

          // PERSONAS / USUARIOS
          {
            "title": "Gestión de usuarios",
            "route": "/operadores",
            "help": "Ver y registrar usuarios.",
            "minRole": "supervisor",
          },
        ],
      },
    ];

    // Filtrar secciones según rol mínimo
    return all
        .where((opt) {
          final minRole = (opt["minRole"] ?? "operador") as String;
          return _hasRoleAtLeast(minRole);
        })
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final options = _buildOptions();

    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isSmallScreen = constraints.maxWidth < 600;

          return Stack(
            children: [
              // Fondo
              Positioned.fill(
                child: Image.asset(
                  'assets/images/background.jpeg',
                  fit: BoxFit.cover,
                ),
              ),
              Positioned.fill(
                child: Container(color: Colors.black.withOpacity(0.5)),
              ),
              // Logo flotante (ahora con taps ocultos)
              Positioned(
                bottom: 30,
                right: 20,
                child: GestureDetector(
                  onTap: _handleLogoTap,
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.85),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Image.asset(
                      'assets/images/bonatti_logo.jpeg',
                      width: 100,
                    ),
                  ),
                ),
              ),
              // Contenido
              SafeArea(
                child: Column(
                  children: [
                    Expanded(
                      child: isSmallScreen
                          ? Column(
                              children: [
                                Flexible(child: _buildLeftPanel(options)),
                                const Divider(color: Colors.white54),
                                Flexible(child: _buildRightPanel(options)),
                              ],
                            )
                          : Row(
                              children: [
                                _buildLeftPanel(options),
                                _buildRightPanel(options),
                              ],
                            ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildLeftPanel(List<Map<String, dynamic>> options) {
    return ClipRRect(
      borderRadius: const BorderRadius.only(
        topRight: Radius.circular(16),
        bottomRight: Radius.circular(16),
      ),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          width: 230,
          padding: const EdgeInsets.all(16),
          color: Colors.black.withOpacity(0.3),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 60),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      "Hola :z, $userName",
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (CurrentUser().email == 'hecturnicolas@gmail.com')
                    const Padding(
                      padding: EdgeInsets.only(left: 8),
                      child: Tooltip(
                        message: "Super Admin",
                        child: Icon(
                          Icons.shield,
                          color: Colors.amberAccent,
                          size: 23,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              Expanded(
                child: ListView(
                  children: options.map((opt) {
                    return ListTile(
                      leading: Icon(opt["icon"], color: Colors.white),
                      title: Text(
                        opt["title"],
                        style: const TextStyle(color: Colors.white),
                      ),
                      tileColor: _selectedOption == opt["title"]
                          ? Colors.white24
                          : Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      onTap: () {
                        setState(() => _selectedOption = opt["title"]);
                      },
                    );
                  }).toList(),
                ),
              ),
              const Divider(color: Colors.white54),
              Padding(
                padding: const EdgeInsets.only(top: 8.0, bottom: 12.0),
                child: Row(
  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
  children: [
    // 👤 PERFIL
    IconButton(
      icon: const Icon(Icons.person, color: Colors.white),
      tooltip: 'Mi perfil',
      onPressed: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const ProfileScreen(),
          ),
        );
      },
    ),
StreamBuilder<QuerySnapshot>(
  stream: FirebaseFirestore.instance
      .collection("notifications")
      .where("targetRole", isEqualTo: CurrentUser().role)
      .where("read", isEqualTo: false)
      .snapshots(),
  builder: (context, snapshot) {
    final count = snapshot.data?.docs.length ?? 0;

    return Stack(
      children: [
        IconButton(
          icon: const Icon(Icons.notifications),
          color: Colors.white,
          onPressed: () => _showNotifications(context),
        ),

        if (count > 0)
          Positioned(
            right: 6,
            top: 6,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: const BoxDecoration(
                color: Colors.red,
                shape: BoxShape.circle,
              ),
              constraints: const BoxConstraints(
                minWidth: 18,
                minHeight: 18,
              ),
              child: Text(
                count.toString(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
      ],
    );
  },
),




    // 🚪 CERRAR SESIÓN
    IconButton(
      icon: const Icon(Icons.logout, color: Colors.white),
      tooltip: 'Cerrar sesión',
      onPressed: () async {
        await FirebaseAuth.instance.signOut();
        CurrentUser().reset();
        if (mounted) {
          Navigator.pushReplacementNamed(context, '/login');
        }
      },
    ),
  ],
),


              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRightPanel(List<Map<String, dynamic>> options) {
    final section = options.firstWhere(
      (opt) => opt["title"] == _selectedOption,
      orElse: () => {},
    );

    final rawSubmenu = section["submenu"] as List? ?? [];

    // Filtramos cada item del submenu según su minRole
    final List<Map<String, dynamic>> submenu = rawSubmenu
        .cast<Map<String, dynamic>>()
        .where((item) {
          final minRole = (item["minRole"] ?? "operador") as String;
          return _hasRoleAtLeast(minRole);
        })
        .toList();

    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28.0, vertical: 20),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 400),
          transitionBuilder: (child, animation) =>
              FadeTransition(opacity: animation, child: child),
          child: submenu.isNotEmpty
              ? Scrollbar(
                  thumbVisibility: true,
                  child: ListView.separated(
                    key: ValueKey(_selectedOption),
                    padding: EdgeInsets.zero,
                    itemCount: submenu.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final item = submenu[i];
                      return Card(
                        color: Colors.white.withOpacity(0.2),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: ListTile(
                          leading: item["icon"] != null
                              ? Icon(
                                  item["icon"] as IconData,
                                  color: Colors.white,
                                )
                              : null,
                          title: Text(
                            item["title"],
                            style: const TextStyle(color: Colors.white),
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.help_outline,
                                color: Colors.white),
                            onPressed: () {
                              showDialog(
                                context: context,
                                builder: (_) => AlertDialog(
                                  backgroundColor: Colors.grey[900],
                                  title: const Text(
                                    "¿Qué hace esto?",
                                    style: TextStyle(color: Colors.white),
                                  ),
                                  content: Text(
                                    item["help"] ?? '',
                                    style: const TextStyle(
                                        color: Colors.white70),
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () =>
                                          Navigator.pop(context),
                                      child: const Text(
                                        "Cerrar",
                                        style: TextStyle(
                                            color: Colors.redAccent),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                          onTap: () async {
                            final route = item["route"] as String?;
                            final title = item["title"] as String?;
                            final special = item["special"] as String?;

                            // 👉 Nuevo checklist → ir a la lista de plantillas
                            if (title == "Nuevo checklist") {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      const ChecklistTemplatesListScreen(),
                                ),
                              );
                              return;
                            }

                            // 👉 Mis checklists
                            if (title == "Mis checklists") {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const MyChecklistsScreen(),
                                ),
                              );
                              return;
                            }

                            // 👉 Plantillas de checklist (lista + botón agregar nueva)
                            if (special == "createTemplate") {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      const ChecklistTemplatesAdminScreen(),
                                ),
                              );
                              return;
                            }

                            if (route == null || route.isEmpty) return;
                            Navigator.pushNamed(context, route);
                          },
                        ),
                      );
                    },
                  ),
                )
              : const Center(
                  key: ValueKey("empty"),
                  child: Text(
                    "Selecciona una sección en el menú izquierdo",
                    style: TextStyle(color: Colors.white70, fontSize: 18),
                  ),
                ),
        ),
      ),
    );
  }
}
