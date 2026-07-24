import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../bitso_api_service.dart';

class PantallaCobro extends StatefulWidget {
  final double totalMXN;
  final String resumenCuenta;
  const PantallaCobro({super.key, required this.totalMXN, required this.resumenCuenta});

  @override
  State<PantallaCobro> createState() => _PantallaCobroState();
}

class _PantallaCobroState extends State<PantallaCobro> {
  String? _opcionSeleccionada;

  // 🔥 LÓGICA NUEVA: Mapa dinámico [Moneda, Red]
  final Map<String, List<String>> _opcionesDisponibles = {};

  bool _calculandoPrecio = false;
  bool _cargandoWallets = true;
  double _montoCrypto = 0.0;
  String _datosQR = '';

  String _walletLightning = '';
  String _walletEVML2 = '';

  final BitsoApiService _bitsoApi = BitsoApiService();

  @override
  void initState() {
    super.initState();
    _cargarWalletsYPrecio();
  }

  Future<void> _cargarWalletsYPrecio() async {
    User? usuario = FirebaseAuth.instance.currentUser;
    if (usuario != null) {
      try {
        DocumentSnapshot doc = await FirebaseFirestore.instance.collection('vendedores').doc(usuario.uid).get();
        if (doc.exists) {
          var datos = doc.data() as Map<String, dynamic>;
          _walletLightning = datos['wallet_lightning'] ?? '';
          _walletEVML2 = datos['wallet_evm_l2'] ?? '';
        }
      } catch (e) {
        debugPrint('Error al cargar wallets: $e');
      }
    }

    _opcionesDisponibles.clear();

    if (_walletLightning.isNotEmpty) {
      _opcionesDisponibles['BTC (Lightning)'] = ['btc', 'Lightning'];
    }

    if (_walletEVML2.isNotEmpty) {
      // Opciones de Stablecoin (El precio en cripto será similar entre ellas)
      _opcionesDisponibles['USDT (Polygon)'] = ['usdt', 'Polygon'];
      _opcionesDisponibles['USDT (Arbitrum)'] = ['usdt', 'Arbitrum'];
      _opcionesDisponibles['USDT (Base)'] = ['usdt', 'Base'];
      _opcionesDisponibles['USDT (Optimism)'] = ['usdt', 'Optimism'];

      // 🔥 NUEVO: Opciones de Ethereum (Aquí SÍ verás cambiar el precio drásticamente)
      _opcionesDisponibles['ETH (Arbitrum)'] = ['eth', 'Arbitrum'];
      _opcionesDisponibles['ETH (Base)'] = ['eth', 'Base'];
      _opcionesDisponibles['ETH (Optimism)'] = ['eth', 'Optimism'];
    }

    if (mounted) {
      setState(() {
        _cargandoWallets = false;
        if (_opcionesDisponibles.isNotEmpty) {
          _opcionSeleccionada = _opcionesDisponibles.keys.first;
          _generarCobroL2();
        } else {
          _datosQR = 'FALTA_WALLET';
        }
      });
    }
  }

  Future<void> _generarCobroL2() async {
    if (_opcionSeleccionada == null || !_opcionesDisponibles.containsKey(_opcionSeleccionada)) return;

    HapticFeedback.lightImpact();
    setState(() => _calculandoPrecio = true);

    try {
      // Extraemos la moneda y la red de nuestra opción seleccionada
      String asset = _opcionesDisponibles[_opcionSeleccionada!]![0];
      String red = _opcionesDisponibles[_opcionSeleccionada!]![1];

      // Armamos el par comercial dinámicamente para Bitso (ej: btc_mxn, usdt_mxn, eth_mxn)
      String parComercial = '${asset}_mxn';

      double tipoDeCambioActual = await _bitsoApi.obtenerPrecio(parComercial);
      String walletDestino = red == 'Lightning' ? _walletLightning : _walletEVML2;

      if (mounted) {
        setState(() {
          _calculandoPrecio = false;

          if (walletDestino.isEmpty) {
            _datosQR = 'FALTA_WALLET';
            _montoCrypto = 0.0;
          } else if (tipoDeCambioActual > 0) {
            _montoCrypto = widget.totalMXN / tipoDeCambioActual;

            if (red == 'Lightning') {
              _datosQR = 'lightning:$walletDestino?amount=${_montoCrypto.toStringAsFixed(6)}';
            } else {
              _datosQR = walletDestino;
            }
          } else {
            _datosQR = 'Error';
            _montoCrypto = 0.0;
          }
        });
      }
    } catch (e) {
      if (mounted) setState(() { _calculandoPrecio = false; _datosQR = 'Error'; _montoCrypto = 0.0; });
    }
  }

  void _copiarAlPortapapeles(String texto, String mensaje) {
    Clipboard.setData(ClipboardData(text: texto));
    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: Colors.white),
            const SizedBox(width: 10),
            Text(mensaje, style: const TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        backgroundColor: const Color(0xFF00B060),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        margin: const EdgeInsets.all(20),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Variable auxiliar para saber qué moneda estamos manejando en el UI
    String assetActual = _opcionesDisponibles[_opcionSeleccionada]?.first ?? 'usdt';

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Cobrar', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 0.5)),
        backgroundColor: const Color(0xFF1E293B),
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      body: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0.0, end: 1.0),
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOutCubic,
        builder: (context, value, child) => Opacity(
          opacity: value,
          child: Transform.translate(offset: Offset(0, 30 * (1 - value)), child: child),
        ),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 20, offset: const Offset(0, 10))],
                  ),
                  child: Column(
                    children: [
                      Text('Total a pagar', style: TextStyle(fontSize: 16, color: Colors.grey[500], fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      Text('\$${widget.totalMXN.toStringAsFixed(2)}', style: const TextStyle(fontSize: 48, color: Color(0xFF1E293B), fontWeight: FontWeight.w900, letterSpacing: -1)),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(color: const Color(0xFF00B060).withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
                        child: Text(widget.resumenCuenta, style: const TextStyle(color: Color(0xFF00B060), fontWeight: FontWeight.bold, fontSize: 13)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 30),

                if (_opcionesDisponibles.isNotEmpty && _opcionSeleccionada != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.grey.shade200),
                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10)],
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _opcionSeleccionada,
                        dropdownColor: Colors.white,
                        style: const TextStyle(color: Color(0xFF1E293B), fontSize: 18, fontWeight: FontWeight.bold),
                        icon: const Icon(Icons.expand_more_rounded, color: Color(0xFF2563EB)),
                        isExpanded: true,
                        items: _opcionesDisponibles.keys.map((String opcion) {
                          String assetLocal = _opcionesDisponibles[opcion]![0];
                          IconData icono = Icons.layers_rounded;
                          Color colorIcono = Colors.purple;

                          if (assetLocal == 'btc') { icono = Icons.flash_on_rounded; colorIcono = Colors.orange; }
                          if (assetLocal == 'eth') { icono = Icons.currency_exchange_rounded; colorIcono = Colors.blueGrey; }

                          return DropdownMenuItem<String>(
                              value: opcion,
                              child: Row(
                                children: [
                                  Icon(icono, color: colorIcono, size: 20),
                                  const SizedBox(width: 12),
                                  Text(opcion),
                                ],
                              )
                          );
                        }).toList(),
                        onChanged: (String? nuevaOpcion) {
                          if (nuevaOpcion != null && nuevaOpcion != _opcionSeleccionada) {
                            setState(() => _opcionSeleccionada = nuevaOpcion);
                            _generarCobroL2();
                          }
                        },
                      ),
                    ),
                  ),
                const SizedBox(height: 25),

                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(color: _calculandoPrecio ? Colors.transparent : const Color(0xFF00B060).withOpacity(0.3), width: 2),
                      boxShadow: [BoxShadow(color: const Color(0xFF00B060).withOpacity(0.15), blurRadius: 30, spreadRadius: 5)]
                  ),
                  child: _cargandoWallets || _calculandoPrecio
                      ? const SizedBox(
                    height: 240, width: double.infinity,
                    child: Center(
                        child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              CircularProgressIndicator(color: Color(0xFF00B060), strokeWidth: 4),
                              SizedBox(height: 24),
                              Text('Conectando Oráculo...', style: TextStyle(color: Color(0xFF1E293B), fontWeight: FontWeight.bold, fontSize: 16))
                            ]
                        )
                    ),
                  )
                      : Column(
                      children: [
                        if (_datosQR == 'FALTA_WALLET' || _opcionesDisponibles.isEmpty)
                          Column(
                            children: [
                              Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: Colors.orange.withOpacity(0.1), shape: BoxShape.circle), child: const Icon(Icons.warning_rounded, size: 60, color: Colors.orange)),
                              const SizedBox(height: 20),
                              const Text('Billetera no configurada', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
                              const SizedBox(height: 8),
                              Text('Ve al menú superior en tu catálogo para guardar tu dirección primero.', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey[600], height: 1.4)),
                            ],
                          )
                        else if (_montoCrypto > 0)
                          Column(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.grey.shade100)),
                                child: QrImageView(data: _datosQR, version: QrVersions.auto, size: 220.0, backgroundColor: Colors.white),
                              ),
                              const SizedBox(height: 24),

                              InkWell(
                                onTap: () => _copiarAlPortapapeles(_montoCrypto.toStringAsFixed(6), 'Monto copiado'),
                                borderRadius: BorderRadius.circular(12),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                          '${_montoCrypto.toStringAsFixed(6)} ${assetActual.toUpperCase()}',
                                          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Color(0xFF1E293B))
                                      ),
                                      const SizedBox(width: 8),
                                      Icon(Icons.copy_rounded, size: 18, color: Colors.grey[400]),
                                    ],
                                  ),
                                ),
                              ),

                              if (assetActual != 'btc') ...[
                                const SizedBox(height: 12),
                                InkWell(
                                  onTap: () => _copiarAlPortapapeles(_walletEVML2, 'Dirección copiada'),
                                  borderRadius: BorderRadius.circular(12),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                    decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade200)),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(Icons.wallet_rounded, size: 16, color: Color(0xFF2563EB)),
                                        const SizedBox(width: 8),
                                        Text(
                                          '${_walletEVML2.substring(0, 6)}...${_walletEVML2.substring(_walletEVML2.length - 4)}',
                                          style: const TextStyle(color: Color(0xFF2563EB), fontWeight: FontWeight.w600, letterSpacing: 0.5),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ]
                            ],
                          )
                        else
                          const Icon(Icons.wifi_off_rounded, size: 80, color: Colors.red),
                      ]
                  ),
                ),
                const SizedBox(height: 24),

                if (_datosQR != 'FALTA_WALLET' && _montoCrypto > 0)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: Colors.blue.withOpacity(0.05), borderRadius: BorderRadius.circular(16)),
                    child: const Row(
                      children: [
                        Icon(Icons.info_outline_rounded, color: Color(0xFF2563EB)),
                        SizedBox(width: 12),
                        Expanded(child: Text('Pídele al cliente que seleccione la red correcta en su Wallet antes de enviar.', style: TextStyle(color: Color(0xFF1E293B), fontSize: 13, height: 1.4))),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}