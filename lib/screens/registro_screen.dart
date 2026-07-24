import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class PantallaRegistro extends StatefulWidget {
  const PantallaRegistro({super.key});

  @override
  State<PantallaRegistro> createState() => _PantallaRegistroState();
}

class _PantallaRegistroState extends State<PantallaRegistro> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _curpController = TextEditingController();
  bool _cargando = false;

  void _mostrarError(String mensaje) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensaje), backgroundColor: Colors.redAccent, behavior: SnackBarBehavior.floating),
    );
  }

  bool _validarFormatoCorreo(String correo) {
    final regex = RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');
    return regex.hasMatch(correo);
  }

  bool _validarCURP(String curp) {
    if (curp.length != 18) return false;
    RegExp regex = RegExp(r'^[A-Z]{4}\d{6}[HM][A-Z]{5}[A-Z0-9]\d$');
    return regex.hasMatch(curp);
  }

  Future<void> _registrar() async {
    String email = _emailController.text.trim();
    String password = _passwordController.text.trim();
    String curp = _curpController.text.trim().toUpperCase();

    if (email.isEmpty || password.isEmpty || curp.isEmpty) {
      _mostrarError('Por favor, llena todos los campos.');
      return;
    }

    if (!_validarFormatoCorreo(email)) {
      _mostrarError('Ingresa un correo electrónico válido.');
      return;
    }

    if (password.length < 6) {
      _mostrarError('La contraseña debe tener al menos 6 caracteres.');
      return;
    }

    if (!_validarCURP(curp)) {
      _mostrarError('CURP inválida. Debe tener 18 caracteres y un formato válido.');
      return;
    }

    setState(() => _cargando = true);
    try {
      UserCredential userCredential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      await FirebaseFirestore.instance.collection('vendedores').doc(userCredential.user!.uid).set({
        'email': email,
        'curp': curp,
        'fechaRegistro': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('¡Cuenta creada con éxito!'), backgroundColor: Colors.green),
        );
        Navigator.pop(context);
      }
    } on FirebaseAuthException catch (e) {
      String errorMensaje = 'Error al crear la cuenta.';
      if (e.code == 'email-already-in-use') {
        errorMensaje = 'Este correo ya está registrado. Intenta iniciar sesión.';
      }
      _mostrarError(errorMensaje);
    }
    if (mounted) setState(() => _cargando = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Crear Cuenta'), backgroundColor: const Color(0xFF1E293B), foregroundColor: Colors.white, elevation: 0),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        // ✨ ANIMACIÓN: Fade & Slide hacia arriba (igual que en Login)
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0.0, end: 1.0),
          duration: const Duration(milliseconds: 700),
          curve: Curves.easeOutCubic,
          builder: (context, value, child) {
            return Opacity(
              opacity: value,
              child: Transform.translate(
                offset: Offset(0, 40 * (1 - value)),
                child: child,
              ),
            );
          },
          child: Column(
            children: [
              const Icon(Icons.person_add_alt_1_rounded, size: 60, color: Color(0xFF2563EB)),
              const SizedBox(height: 15),
              const Text('Completa tus datos para activar tu Punto de Venta.', textAlign: TextAlign.center, style: TextStyle(fontSize: 16, color: Colors.black87)),
              const SizedBox(height: 30),
              TextField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(labelText: 'Correo Electrónico', prefixIcon: const Icon(Icons.email), border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)))
              ),
              const SizedBox(height: 15),
              TextField(
                  controller: _passwordController,
                  obscureText: true,
                  decoration: InputDecoration(labelText: 'Contraseña (mínimo 6 letras)', prefixIcon: const Icon(Icons.lock), border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)))
              ),
              const SizedBox(height: 15),
              TextField(
                  controller: _curpController,
                  textCapitalization: TextCapitalization.characters,
                  maxLength: 18,
                  decoration: InputDecoration(labelText: 'CURP (18 caracteres)', prefixIcon: const Icon(Icons.badge), border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)), helperText: 'Validación requerida para recibir pagos')
              ),
              const SizedBox(height: 30),
              SizedBox(
                width: double.infinity, height: 55,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF2563EB), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)), elevation: 2),
                  onPressed: _cargando ? null : _registrar,
                  child: _cargando ? const CircularProgressIndicator(color: Colors.white) : const Text('Registrarse y Validar', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}