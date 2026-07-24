import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'registro_screen.dart';

class PantallaLogin extends StatefulWidget {
  const PantallaLogin({super.key});

  @override
  State<PantallaLogin> createState() => _PantallaLoginState();
}

class _PantallaLoginState extends State<PantallaLogin> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _cargando = false;

  bool _validarFormatoCorreo(String correo) {
    final regex = RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');
    return regex.hasMatch(correo);
  }

  void _mostrarError(String mensaje) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensaje), backgroundColor: Colors.redAccent, behavior: SnackBarBehavior.floating),
    );
  }

  Future<void> _iniciarSesion() async {
    String email = _emailController.text.trim();
    String password = _passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      _mostrarError('Por favor, llena todos los campos.');
      return;
    }
    if (!_validarFormatoCorreo(email)) {
      _mostrarError('Ingresa un correo electrónico válido.');
      return;
    }

    setState(() => _cargando = true);
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      String errorMensaje = 'Ocurrió un error al iniciar sesión.';
      if (e.code == 'user-not-found') {
        errorMensaje = 'No existe una cuenta con este correo.';
      } else if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        errorMensaje = 'La contraseña o el correo son incorrectos.';
      }
      _mostrarError(errorMensaje);
    }
    if (mounted) setState(() => _cargando = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1E293B),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          // ✨ ANIMACIÓN: Fade & Slide hacia arriba
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0.0, end: 1.0),
            duration: const Duration(milliseconds: 800), // Duración suave
            curve: Curves.easeOutCubic, // Curva de desaceleración elegante
            builder: (context, value, child) {
              return Opacity(
                opacity: value, // Va de 0 (invisible) a 1 (visible)
                child: Transform.translate(
                  offset: Offset(0, 50 * (1 - value)), // Flota 50 pixeles hacia arriba
                  child: child,
                ),
              );
            },
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 20, offset: const Offset(0, 10))]),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.storefront_rounded, size: 80, color: Color(0xFF1E293B)),
                  const SizedBox(height: 10),
                  const Text('Crypto POS', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
                  const SizedBox(height: 30),
                  TextField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(labelText: 'Correo Electrónico', prefixIcon: Icon(Icons.email), border: OutlineInputBorder())
                  ),
                  const SizedBox(height: 15),
                  TextField(
                      controller: _passwordController,
                      obscureText: true,
                      decoration: const InputDecoration(labelText: 'Contraseña', prefixIcon: Icon(Icons.lock), border: OutlineInputBorder())
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity, height: 50,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00B060), foregroundColor: Colors.white, elevation: 2, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
                      onPressed: _cargando ? null : _iniciarSesion,
                      child: _cargando ? const CircularProgressIndicator(color: Colors.white) : const Text('Iniciar Sesión', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextButton(
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const PantallaRegistro())),
                    child: const Text('¿No tienes cuenta? Regístrate aquí'),
                  )
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}