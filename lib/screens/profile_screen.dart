import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:resq_operador_ambulancia/providers/auth_provider.dart';
import 'package:resq_operador_ambulancia/services/api_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nombreController = TextEditingController();
  final _nombre2Controller = TextEditingController();
  final _apellidoController = TextEditingController();
  final _apellido2Controller = TextEditingController();
  final _licenciaController = TextEditingController();
  
  bool _isEditing = false;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  @override
  void dispose() {
    _nombreController.dispose();
    _nombre2Controller.dispose();
    _apellidoController.dispose();
    _apellido2Controller.dispose();
    _licenciaController.dispose();
    super.dispose();
  }

  void _loadUserData() {
    final user = context.read<AuthProvider>().user;
    if (user != null) {
      _nombreController.text = user.nombre ?? '';
      _nombre2Controller.text = user.nombre2 ?? '';
      _apellidoController.text = user.apellido ?? '';
      _apellido2Controller.text = user.apellido2 ?? '';
      _licenciaController.text = user.licencia ?? '';
    }
  }

  Future<void> _updateProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final authProvider = context.read<AuthProvider>();
      final userId = authProvider.user?.id;

      if (userId == null) {
        throw Exception('No se pudo obtener el ID del usuario');
      }

      // Preparar datos para actualizar
      final updates = <String, dynamic>{};
      
      if (_nombreController.text.isNotEmpty) {
        updates['nombre'] = _nombreController.text.trim();
      }
      if (_nombre2Controller.text.isNotEmpty) {
        updates['nombre2'] = _nombre2Controller.text.trim();
      }
      if (_apellidoController.text.isNotEmpty) {
        updates['apellido'] = _apellidoController.text.trim();
      }
      if (_apellido2Controller.text.isNotEmpty) {
        updates['apellido2'] = _apellido2Controller.text.trim();
      }
      if (_licenciaController.text.isNotEmpty) {
        updates['licencia'] = _licenciaController.text.trim();
      }

      // TODO: Llamar al endpoint de actualización cuando esté disponible
      // Por ahora solo simulamos la actualización
      await Future.delayed(const Duration(seconds: 1));

      if (mounted) {
        setState(() {
          _isEditing = false;
          _isLoading = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Perfil actualizado exitosamente'),
            backgroundColor: Colors.green,
          ),
        );

        // Recargar el perfil
        await authProvider.initialize();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al actualizar perfil: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final user = authProvider.user;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mi Perfil'),
        backgroundColor: Colors.deepOrange,
        foregroundColor: Colors.white,
        actions: [
          if (!_isEditing)
            IconButton(
              icon: const Icon(Icons.edit),
              onPressed: () {
                setState(() {
                  _isEditing = true;
                });
              },
            )
          else
            TextButton(
              onPressed: () {
                setState(() {
                  _isEditing = false;
                  _loadUserData(); // Recargar datos originales
                });
              },
              child: const Text(
                'Cancelar',
                style: TextStyle(color: Colors.white),
              ),
            ),
        ],
      ),
      body: user == null
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Avatar
                    Center(
                      child: Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.deepOrange.shade100,
                        ),
                        child: Icon(
                          Icons.person,
                          size: 60,
                          color: Colors.deepOrange.shade700,
                        ),
                      ),
                    ),

                    const SizedBox(height: 30),

                    // Información Personal
                    const Text(
                      'Información Personal',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.deepOrange,
                      ),
                    ),
                    const Divider(),
                    const SizedBox(height: 16),

                    // Primer Nombre
                    TextFormField(
                      controller: _nombreController,
                      enabled: _isEditing,
                      decoration: InputDecoration(
                        labelText: 'Primer Nombre',
                        prefixIcon: const Icon(Icons.person_outline),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        filled: !_isEditing,
                        fillColor: _isEditing ? null : Colors.grey.shade100,
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'El nombre es requerido';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

                    // Segundo Nombre
                    TextFormField(
                      controller: _nombre2Controller,
                      enabled: _isEditing,
                      decoration: InputDecoration(
                        labelText: 'Segundo Nombre (Opcional)',
                        prefixIcon: const Icon(Icons.person_outline),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        filled: !_isEditing,
                        fillColor: _isEditing ? null : Colors.grey.shade100,
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Primer Apellido
                    TextFormField(
                      controller: _apellidoController,
                      enabled: _isEditing,
                      decoration: InputDecoration(
                        labelText: 'Primer Apellido',
                        prefixIcon: const Icon(Icons.person_outline),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        filled: !_isEditing,
                        fillColor: _isEditing ? null : Colors.grey.shade100,
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'El apellido es requerido';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

                    // Segundo Apellido
                    TextFormField(
                      controller: _apellido2Controller,
                      enabled: _isEditing,
                      decoration: InputDecoration(
                        labelText: 'Segundo Apellido (Opcional)',
                        prefixIcon: const Icon(Icons.person_outline),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        filled: !_isEditing,
                        fillColor: _isEditing ? null : Colors.grey.shade100,
                      ),
                    ),

                    const SizedBox(height: 30),

                    // Información Laboral
                    const Text(
                      'Información Laboral',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.deepOrange,
                      ),
                    ),
                    const Divider(),
                    const SizedBox(height: 16),

                    // Licencia
                    TextFormField(
                      controller: _licenciaController,
                      enabled: _isEditing,
                      decoration: InputDecoration(
                        labelText: 'Número de Licencia',
                        prefixIcon: const Icon(Icons.credit_card),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        filled: !_isEditing,
                        fillColor: _isEditing ? null : Colors.grey.shade100,
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'La licencia es requerida';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 30),

                    // Información de Documento (No editable)
                    const Text(
                      'Documento de Identidad',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.deepOrange,
                      ),
                    ),
                    const Divider(),
                    const SizedBox(height: 16),

                    _buildInfoCard(
                      icon: Icons.badge,
                      title: 'Tipo de Documento',
                      value: user.tipoDocumento ?? 'No especificado',
                    ),

                    const SizedBox(height: 12),

                    _buildInfoCard(
                      icon: Icons.numbers,
                      title: 'Número de Documento',
                      value: user.numeroDocumento ?? 'No especificado',
                    ),

                    const SizedBox(height: 12),

                    _buildInfoCard(
                      icon: Icons.cake,
                      title: 'Fecha de Nacimiento',
                      value: user.fechaNacimiento != null
                          ? '${user.fechaNacimiento!.day}/${user.fechaNacimiento!.month}/${user.fechaNacimiento!.year}'
                          : 'No especificado',
                    ),

                    const SizedBox(height: 30),

                    // Ambulancia Asignada
                    if (user.ambulancia != null) ...[
                      const Text(
                        'Ambulancia Asignada',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.deepOrange,
                        ),
                      ),
                      const Divider(),
                      const SizedBox(height: 16),

                      _buildInfoCard(
                        icon: Icons.local_hospital,
                        title: 'Placa',
                        value: user.ambulancia!['placa'] ?? 'No asignada',
                      ),

                      const SizedBox(height: 12),

                      _buildInfoCard(
                        icon: Icons.category,
                        title: 'Tipo',
                        value: user.ambulancia!['tipoAmbulancia'] ?? 'No especificado',
                      ),
                    ],

                    const SizedBox(height: 30),

                    // Botón de guardar (solo visible en modo edición)
                    if (_isEditing)
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _updateProfile,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.deepOrange,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: _isLoading
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text(
                                  'Guardar Cambios',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildInfoCard({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.deepOrange),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
