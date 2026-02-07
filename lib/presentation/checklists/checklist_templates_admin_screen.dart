import 'package:flutter/material.dart';
import 'package:inventario_app/models/checklist_models.dart';
import 'package:inventario_app/presentation/checklists/checklist_templates.dart';
import 'package:inventario_app/presentation/checklists/create_checklist_template_screen.dart';

class ChecklistTemplatesAdminScreen extends StatefulWidget {
  const ChecklistTemplatesAdminScreen({super.key});

  @override
  State<ChecklistTemplatesAdminScreen> createState() =>
      _ChecklistTemplatesAdminScreenState();
}

class _ChecklistTemplatesAdminScreenState
    extends State<ChecklistTemplatesAdminScreen> {
  late Future<List<ChecklistTemplate>> _futureTemplates;

  @override
  void initState() {
    super.initState();
    _futureTemplates = loadAllChecklistTemplatesFromFirestore();
  }

  Future<void> _reload() async {
    setState(() {
      _futureTemplates = loadAllChecklistTemplatesFromFirestore();
    });
  }

  void _goToCreateTemplate() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const CreateChecklistTemplateScreen(),
      ),
    );
    // Al volver, recargamos la lista
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Plantillas de checklist'),
      ),
      body: FutureBuilder<List<ChecklistTemplate>>(
        future: _futureTemplates,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Error al cargar las plantillas'),
                    const SizedBox(height: 8),
                    Text(
                      snapshot.error.toString(),
                      textAlign: TextAlign.center,
                      style:
                          const TextStyle(fontSize: 12, color: Colors.redAccent),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: _reload,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Reintentar'),
                    ),
                  ],
                ),
              ),
            );
          }

          final templates = snapshot.data ?? [];

          if (templates.isEmpty) {
            return RefreshIndicator(
              onRefresh: _reload,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  const SizedBox(height: 40),
                  const Text(
                    'Aún no hay plantillas de checklist.',
                    style: TextStyle(fontSize: 16),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Center(
                    child: OutlinedButton.icon(
                      onPressed: _goToCreateTemplate,
                      icon: const Icon(Icons.add),
                      label: const Text('Crear primera plantilla'),
                    ),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView.separated(
              padding: const EdgeInsets.all(12),
              itemCount: templates.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final template = templates[index];

                final totalQuestions = template.sections.fold<int>(
                  0,
                  (prev, s) => prev + s.questions.length,
                );

                return Card(
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(12),
  ),
  child: ListTile(
    title: Text(template.name),
    subtitle: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (template.empresaMandante != null)
          Text(
            template.empresaMandante!,
            style: const TextStyle(fontSize: 12),
          ),
        if (template.contrato != null)
          Text(
            template.contrato!,
            style: const TextStyle(fontSize: 12),
          ),
        Text(
          '${template.sections.length} apartados · $totalQuestions ítems',
          style: const TextStyle(fontSize: 12),
        ),
      ],
    ),
    onTap: () async {
      // 👉 Editar la plantilla
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => CreateChecklistTemplateScreen(
            initialTemplate: template,
          ),
        ),
      );
      // Al volver, recargamos la lista
      _reload();
    },
  ),
);
              },
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _goToCreateTemplate,
        icon: const Icon(Icons.add),
        label: const Text('Nueva plantilla'),
      ),
    );
  }
}
