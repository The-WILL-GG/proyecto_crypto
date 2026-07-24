import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class PantallaPerfil extends StatefulWidget {
  const PantallaPerfil({super.key});

  @override
  State<PantallaPerfil> createState() => _PantallaPerfilState();
}

class _PantallaPerfilState extends State<PantallaPerfil> {
  final _btcLightningController = TextEditingController();
  final _evmL2Controller = TextEditingController();

  bool _cargando = true;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    _cargarWallets();
  }

  Future<void> _cargarWallets() async {
    User? usuario = FirebaseAuth.instance.currentUser;
    if (usuario != null) {
      try {
        DocumentSnapshot doc = await FirebaseFirestore.instance.collection('vendedores').doc(usuario.uid).get();
        if (doc.exists) {
          var datos = doc.data() as Map<String, dynamic>;
          setState(() {
            _btcLightningController.text = datos['wallet_lightning'] ?? '';
            _evmL2Controller.text = datos['wallet_evm_l2'] ?? '';
          });
        }
      } catch (e) {
        debugPrint('Error al cargar wallets: $e');
      }
    }
    setState(() => _cargando = false);
  }

  // Función auxiliar para mostrar errores
  void _mostrarError(String mensaje) {
    HapticFeedback.vibrate();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: Colors.white),
            const SizedBox(width: 10),
            Expanded(child: Text(mensaje, style: const TextStyle(fontWeight: FontWeight.bold))),
          ],
        ),
        backgroundColor: Colors.redAccent,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        margin: const EdgeInsets.all(20),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  Future<void> _guardarWallets() async {
    String evmText = _evmL2Controller.text.trim();
    String btcText = _btcLightningController.text.trim();

    // 🔥 VALIDACIÓN EVM (Capa 2)
    // Permite estar vacía. Si tiene texto, debe empezar con 0x y tener 40 caracteres hexadecimales más.
    if (evmText.isNotEmpty) {
      final evmRegex = RegExp(r'^0x[a-fA-F0-9]{40}$');
      if (!evmRegex.hasMatch(evmText)) {
        _mostrarError('La dirección EVM es inválida. Debe empezar con "0x" y tener 42 caracteres.');
        return; // Detenemos el guardado
      }
    }

    // 🔥 VALIDACIÓN BITCOIN LIGHTNING
    // Permite estar vacía. Si tiene texto, debe ser un LNURL o un Lightning Address (tipo correo).
    if (btcText.isNotEmpty) {
      final lnRegex = RegExp(r'^(lnurl1[a-z0-9]+)|([a-zA-Z0-9_.-]+@[a-zA-Z0-9-]+\.[a-zA-Z0-9-.]+)$', caseSensitive: false);
      if (!lnRegex.hasMatch(btcText)) {
        _mostrarError('La dirección Bitcoin es inválida. Ingresa un LNURL o una Lightning Address.');
        return; // Detenemos el guardado
      }
    }

    // Si pasa las validaciones, procedemos a guardar
    HapticFeedback.mediumImpact();
    setState(() => _guardando = true);
    User? usuario = FirebaseAuth.instance.currentUser;

    if (usuario != null) {
      try {
        await FirebaseFirestore.instance.collection('vendedores').doc(usuario.uid).set({
          'wallet_lightning': btcText,
          'wallet_evm_l2': evmText,
        }, SetOptions(merge: true));

        if (mounted) {
          HapticFeedback.heavyImpact();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Row(
                children: [
                  Icon(Icons.check_circle_rounded, color: Colors.white),
                  SizedBox(width: 10),
                  Text('Billeteras guardadas correctamente', style: TextStyle(fontWeight: FontWeight.bold)),
                ],
              ),
              backgroundColor: const Color(0xFF00B060),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              margin: const EdgeInsets.all(20),
            ),
          );
          Navigator.pop(context);
        }
      } catch (e) {
        if (mounted) _mostrarError('Error de red al guardar en la nube. Intenta de nuevo.');
      }
    }
    setState(() => _guardando = false);
  }

  void _pegarTexto(TextEditingController controlador) async {
    ClipboardData? datos = await Clipboard.getData(Clipboard.kTextPlain);
    if (datos != null && datos.text != null) {
      HapticFeedback.lightImpact();
      setState(() {
        controlador.text = datos.text!.trim(); // Agregamos .trim() al pegar para evitar espacios accidentales
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Dirección pegada', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
              backgroundColor: const Color(0xFF1E293B),
              duration: const Duration(seconds: 1),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              margin: const EdgeInsets.only(bottom: 20, left: 20, right: 20),
            )
        );
      }
    }
  }

  Widget _buildConfigField({
    required TextEditingController controlador,
    required String titulo,
    required String subtitulo,
    required IconData icono,
    required Color colorIcono,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 15, offset: const Offset(0, 5))],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: colorIcono.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                child: Icon(icono, color: colorIcono, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(titulo, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
                    Text(subtitulo, style: TextStyle(fontSize: 12, color: Colors.grey[500])),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: controlador,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, letterSpacing: 0.5),
            decoration: InputDecoration(
              hintText: 'Pega tu dirección aquí...',
              hintStyle: TextStyle(color: Colors.grey[400]),
              filled: true,
              fillColor: const Color(0xFFF8FAFC),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              suffixIcon: IconButton(
                icon: const Icon(Icons.content_paste_rounded, color: Color(0xFF2563EB)),
                onPressed: () => _pegarTexto(controlador),
                tooltip: 'Pegar',
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Configurar Wallets', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 0.5)),
        backgroundColor: const Color(0xFF1E293B),
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF00B060)))
          : SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0.0, end: 1.0),
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeOutCubic,
          builder: (context, value, child) {
            return Opacity(
              opacity: value,
              child: Transform.translate(offset: Offset(0, 20 * (1 - value)), child: child),
            );
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: const Color(0xFF00B060).withOpacity(0.2), blurRadius: 30, offset: const Offset(0, 10))],
                ),
                child: const Icon(Icons.account_balance_wallet_rounded, size: 60, color: Color(0xFF00B060)),
              ),
              const SizedBox(height: 30),

              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF2563EB).withOpacity(0.05),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFF2563EB).withOpacity(0.15)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline_rounded, color: Color(0xFF2563EB)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Coloca las direcciones públicas de tus billeteras para recibir pagos. Se recomienda usar redes Capa 2 para evitar comisiones altas.',
                        style: TextStyle(color: Colors.blueGrey[700], fontSize: 13, height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 30),

              _buildConfigField(
                controlador: _btcLightningController,
                titulo: 'Bitcoin (Lightning Network)',
                subtitulo: 'Dirección LNURL o Lightning Address',
                icono: Icons.flash_on_rounded,
                colorIcono: Colors.orange,
              ),

              const SizedBox(height: 20),

              _buildConfigField(
                controlador: _evmL2Controller,
                titulo: 'Dirección EVM (Polygon, Base...)',
                subtitulo: 'Empieza con 0x',
                icono: Icons.layers_rounded,
                colorIcono: Colors.purple,
              ),

              const SizedBox(height: 40),

              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00B060),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 0,
                  ),
                  onPressed: _guardando ? null : _guardarWallets,
                  icon: _guardando ? const SizedBox.shrink() : const Icon(Icons.save_rounded),
                  label: _guardando
                      ? const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3))
                      : const Text('Guardar Billeteras', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}