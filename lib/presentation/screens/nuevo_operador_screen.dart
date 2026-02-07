import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:inventario_app/models/operador.dart';
import 'package:firebase_core/firebase_core.dart';


class NuevoOperadorScreen extends StatefulWidget {
  final Operador? operador; // null = crear, no null = editar

  const NuevoOperadorScreen({
    super.key,
    this.operador,
  });

  @override
  State<NuevoOperadorScreen> createState() => _NuevoOperadorScreenState();
}

class _NuevoOperadorScreenState extends State<NuevoOperadorScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nombreCtrl = TextEditingController();
  final _rutCtrl = TextEditingController();
  final _cargoCtrl = TextEditingController();
  final _areaCtrl = TextEditingController();
  final _empresaCtrl = TextEditingController(text: "Besalco");
  final _telefonoCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();

  // Nuevos campos
  final _especialidadCtrl = TextEditingController();
  final _licMunicipalCtrl = TextEditingController();
  final _licInternaCtrl = TextEditingController();

  DateTime? _licMunicipalVence;
  DateTime? _licInternaVence;

  bool _saving = false;

  // ROL DEL USUARIO
  String _rolUsuario = "operador";

  @override
  void initState() {
    super.initState();

    if (widget.operador != null) {
      final op = widget.operador!;
      _nombreCtrl.text = op.nombreCompleto;
      _rutCtrl.text = op.rut;
      _cargoCtrl.text = op.cargo;
      _areaCtrl.text = op.areaTrabajo;
      _empresaCtrl.text = op.empresa;
      _telefonoCtrl.text = op.telefono ?? "";
      _emailCtrl.text = op.email ?? "";

      _especialidadCtrl.text = op.especialidad ?? "";
      _licMunicipalCtrl.text = op.licenciaMunicipal ?? "";
      _licInternaCtrl.text = op.licenciaInterna ?? "";
      _licMunicipalVence = op.licenciaMunicipalVencimiento;
      _licInternaVence = op.licenciaInternaVencimiento;
    }
  }

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _rutCtrl.dispose();
    _cargoCtrl.dispose();
    _areaCtrl.dispose();
    _empresaCtrl.dispose();
    _telefonoCtrl.dispose();
    _emailCtrl.dispose();
    _especialidadCtrl.dispose();
    _licMunicipalCtrl.dispose();
    _licInternaCtrl.dispose();
    super.dispose();
  }

  // ----------------------------------------------------------
  // 🔥 GENERAR PASSWORD
  // ----------------------------------------------------------
  String generarPassword(String nombre, String rut) {
    final primeraLetra =
        nombre.trim().isEmpty ? "X" : nombre.trim()[0].toUpperCase();

    final numeros = rut.replaceAll(RegExp(r'[^0-9]'), '');
    final primerosCinco =
        numeros.length >= 5 ? numeros.substring(0, 5) : numeros;

    return "$primeraLetra$primerosCinco";
  }

  // ----------------------------------------------------------
  // 🔥 CREAR OPERADOR + USUARIO AUTH + USER DOC
  // ----------------------------------------------------------
      // 🔥 CREAR OPERADOR + USUARIO AUTH + USER DOC
  Future<String> crearOperador() async {
    final email = _emailCtrl.text.trim();
    if (email.isEmpty) throw "El operador debe tener un correo.";

    final password = generarPassword(
      _nombreCtrl.text.trim(),
      _rutCtrl.text.trim(),
    );

    // 👉 Usar un FirebaseApp secundario para no tocar tu sesión actual
    final defaultApp = Firebase.app(); // app principal ya inicializada en main()
    final secondaryApp = await Firebase.initializeApp(
      name: 'secondaryApp',
      options: defaultApp.options,
    );

    final secondaryAuth = FirebaseAuth.instanceFor(app: secondaryApp);

    // 1) Crear usuario Auth en el app secundario
    final cred = await secondaryAuth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );

    final uidAuth = cred.user!.uid;
    final now = DateTime.now();

    // (opcional pero limpio) cerramos el app secundario
    await secondaryApp.delete();

    // 2) Guardar en colección `operadores`
    final dataOperador = Operador(
  id: "",
  uidAuth: uidAuth,
  nombreCompleto: _nombreCtrl.text.trim(),
  rut: _rutCtrl.text.trim(),
  cargo: _cargoCtrl.text.trim(),
  areaTrabajo: _areaCtrl.text.trim(),
  empresa: _empresaCtrl.text.trim(),
  telefono: _telefonoCtrl.text.trim().isEmpty ? null : _telefonoCtrl.text.trim(),
  email: email,
  especialidad: _especialidadCtrl.text.trim().isEmpty
      ? null
      : _especialidadCtrl.text.trim(),
  licenciaMunicipal: _licMunicipalCtrl.text.trim().isEmpty
      ? null
      : _licMunicipalCtrl.text.trim(),
  licenciaMunicipalVencimiento: _licMunicipalVence,
  licenciaInterna: _licInternaCtrl.text.trim().isEmpty
      ? null
      : _licInternaCtrl.text.trim(),
  licenciaInternaVencimiento: _licInternaVence,
  activo: true,
  createdAt: now,
  updatedAt: now,

  /// ⭐⭐⭐ ESTE CAMPO FALTABA
  equiposAsignados: const [],
);


    final docRef =
        await FirebaseFirestore.instance.collection("operadores").add(
              dataOperador.toMap(),
            );

    final operadorId = docRef.id;

    // 3) Guardar en colección `users` (en la app principal, tu sesión sigue igual)
    await FirebaseFirestore.instance.collection("users").doc(uidAuth).set({
      "nombre": _nombreCtrl.text.trim(),
      "email": email,
      "role": _rolUsuario, // operador / supervisor
      "operadorId": operadorId,
      "createdAt": Timestamp.fromDate(now),
      "rut": _rutCtrl.text.trim(),

    });

    // 👉 Devolvemos la contraseña generada para mostrarla afuera
    return password;
  }



  // ----------------------------------------------------------
  // 🔥 GUARDAR (EDITAR O CREAR)
  // ----------------------------------------------------------
   Future<void> _guardar() async {
  if (!_formKey.currentState!.validate()) return;

  setState(() => _saving = true);

  try {
    if (widget.operador == null) {
      // Creamos operador (si quieres puedes usar el password para otra cosa)
      await crearOperador();

      if (!mounted) return;
      setState(() => _saving = false);

      // 🔔 Aviso abajo tipo "toast"
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Usuario registrado con éxito'),
          duration: Duration(seconds: 3),
        ),
      );

      // Volver a la pantalla anterior
      Navigator.of(context).pop();
    } else {
      throw "Actualmente solo modifiqué la creación.\nPuedo integrar la edición después si quieres.";
    }
  } catch (e) {
    if (mounted) {
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );
    }
  }
}


  // ----------------------------------------------------------
  // UI
  // ----------------------------------------------------------
  String _formatDate(DateTime? d) {
    if (d == null) return "No definida";
    return "${d.day.toString().padLeft(2, '0')}-"
        "${d.month.toString().padLeft(2, '0')}-${d.year}";
  }

  Future<void> _pickDate(bool municipal) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: municipal
          ? (_licMunicipalVence ?? now)
          : (_licInternaVence ?? now),
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 10),
    );

    if (picked != null) {
      setState(() {
        if (municipal) {
          _licMunicipalVence = picked;
        } else {
          _licInternaVence = picked;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final editMode = widget.operador != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(editMode ? "Editar operador" : "Nuevo operador"),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              // Nombre
              TextFormField(
                controller: _nombreCtrl,
                decoration: const InputDecoration(labelText: "Nombre completo"),
                validator: (v) =>
                    v == null || v.isEmpty ? "Campo obligatorio" : null,
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _rutCtrl,
                decoration: const InputDecoration(labelText: "RUT"),
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _cargoCtrl,
                decoration: const InputDecoration(labelText: "Cargo"),
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _areaCtrl,
                decoration: const InputDecoration(labelText: "Área de trabajo"),
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _empresaCtrl,
                decoration: const InputDecoration(labelText: "Empresa"),
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _telefonoCtrl,
                decoration: const InputDecoration(labelText: "Teléfono"),
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _emailCtrl,
                decoration: const InputDecoration(labelText: "Correo"),
                validator: (v) =>
                    v == null || v.isEmpty ? "Obligatorio" : null,
              ),

              const SizedBox(height: 16),

              // 🔥 Selector de ROL
              DropdownButtonFormField<String>(
                value: _rolUsuario,
                items: const [
                  DropdownMenuItem(
                      value: "operador", child: Text("Operador")),
                  DropdownMenuItem(
                      value: "supervisor", child: Text("Supervisor")),
                ],
                onChanged: (v) => setState(() => _rolUsuario = v!),
                decoration: const InputDecoration(labelText: "Rol del usuario"),
              ),

              const SizedBox(height: 20),

              // Especialidad
              TextFormField(
                controller: _especialidadCtrl,
                decoration:
                    const InputDecoration(labelText: "Especialidad (optional)"),
              ),
              const SizedBox(height: 20),

              // ---- LICENCIA MUNICIPAL ----
              const Text("Licencia municipal",
                  style: TextStyle(fontWeight: FontWeight.bold)),
              TextFormField(
                controller: _licMunicipalCtrl,
                decoration: const InputDecoration(labelText: "Municipal"),
              ),
              Row(
                children: [
                  Expanded(
                    child: Text("Vence: ${_formatDate(_licMunicipalVence)}"),
                  ),
                  TextButton(
                    onPressed: () => _pickDate(true),
                    child: const Text("Seleccionar fecha"),
                  )
                ],
              ),

              const SizedBox(height: 20),

              // ---- LICENCIA INTERNA ----
              const Text("Licencia interna",
                  style: TextStyle(fontWeight: FontWeight.bold)),
              TextFormField(
                controller: _licInternaCtrl,
                decoration: const InputDecoration(labelText: "Interna"),
              ),
              Row(
                children: [
                  Expanded(
                    child: Text("Vence: ${_formatDate(_licInternaVence)}"),
                  ),
                  TextButton(
                    onPressed: () => _pickDate(false),
                    child: const Text("Seleccionar fecha"),
                  )
                ],
              ),

              const SizedBox(height: 30),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _saving ? null : _guardar,
                  child:
                      Text(editMode ? "Guardar cambios" : "Crear operador"),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
