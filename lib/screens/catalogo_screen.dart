import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/item_cuenta.dart';
import 'cobro_screen.dart';
import 'perfil_screen.dart';

class CatalogoProductos extends StatefulWidget {
  const CatalogoProductos({super.key});
  @override
  State<CatalogoProductos> createState() => _CatalogoProductosState();
}

class _CatalogoProductosState extends State<CatalogoProductos> {
  final TextEditingController _nombreController = TextEditingController();
  final TextEditingController _descripcionController = TextEditingController();
  final TextEditingController _precioController = TextEditingController();
  final CollectionReference _coleccionProductos = FirebaseFirestore.instance.collection('productos');

  List<ItemCuenta> _cuentaActual = [];

  void _agregarALaCuenta(String id, String nombre, double precio) {
    HapticFeedback.lightImpact(); // 🔥 Micro-interacción táctil
    setState(() {
      int index = _cuentaActual.indexWhere((item) => item.id == id);
      if (index != -1) {
        _cuentaActual[index].cantidad++;
      } else {
        _cuentaActual.add(ItemCuenta(id: id, nombre: nombre, precio: precio));
      }
    });
  }

  // 🔥 NUEVA FUNCIÓN: Para poder restar items si te equivocas
  void _restarDeLaCuenta(String id) {
    HapticFeedback.lightImpact();
    setState(() {
      int index = _cuentaActual.indexWhere((item) => item.id == id);
      if (index != -1) {
        if (_cuentaActual[index].cantidad > 1) {
          _cuentaActual[index].cantidad--;
        } else {
          _cuentaActual.removeAt(index);
        }
      }
    });
  }

  double _calcularTotalCuenta() {
    double total = 0;
    for (var item in _cuentaActual) {
      total += (item.precio * item.cantidad);
    }
    return total;
  }

  void _limpiarCuenta() {
    HapticFeedback.mediumImpact();
    setState(() => _cuentaActual.clear());
  }

  void _mostrarVentanaFormulario(BuildContext context, [DocumentSnapshot? documentoActual]) {
    HapticFeedback.selectionClick();
    if (documentoActual != null) {
      _nombreController.text = documentoActual['nombre'];
      _descripcionController.text = documentoActual['descripcion'] ?? '';
      _precioController.text = documentoActual['precioMXN'].toString();
    } else {
      _nombreController.clear();
      _descripcionController.clear();
      _precioController.clear();
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom, left: 24, right: 24, top: 15),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(child: Container(width: 50, height: 5, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(10)))),
            const SizedBox(height: 25),
            Text(documentoActual == null ? '✨ Nuevo Producto' : '✏️ Editar Producto', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Color(0xFF1E293B))),
            const SizedBox(height: 25),
            _buildTextField(controlador: _nombreController, etiqueta: 'Nombre del producto', icono: Icons.shopping_bag_rounded),
            const SizedBox(height: 16),
            _buildTextField(controlador: _descripcionController, etiqueta: 'Descripción (Opcional)', icono: Icons.description_rounded, maxLines: 2),
            const SizedBox(height: 16),
            _buildTextField(controlador: _precioController, etiqueta: 'Precio (MXN)', icono: Icons.attach_money_rounded, esNumero: true, colorIcono: const Color(0xFF00B060)),
            const SizedBox(height: 30),
            SizedBox(
              width: double.infinity, height: 60,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: documentoActual == null ? const Color(0xFF00B060) : const Color(0xFF2563EB), foregroundColor: Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18))),
                onPressed: () {
                  _guardarOEditarProducto(documentoActual?.id);
                  Navigator.pop(context);
                },
                child: Text(documentoActual == null ? 'Guardar Producto' : 'Actualizar Cambios', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 35),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({required TextEditingController controlador, required String etiqueta, required IconData icono, bool esNumero = false, int maxLines = 1, Color? colorIcono}) {
    return TextField(
        controller: controlador,
        textCapitalization: esNumero ? TextCapitalization.none : TextCapitalization.sentences,
        keyboardType: esNumero ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: etiqueta, labelStyle: TextStyle(color: Colors.grey[600]), prefixIcon: Icon(icono, color: colorIcono ?? Colors.grey[500]),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none), filled: true, fillColor: Colors.grey[100], contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
        )
    );
  }

  Future<void> _guardarOEditarProducto(String? idDocumento) async {
    if (_nombreController.text.isNotEmpty && _precioController.text.isNotEmpty) {
      double precio = double.tryParse(_precioController.text) ?? 0.0;
      if (precio > 0) {
        if (idDocumento == null) {
          await _coleccionProductos.add({'nombre': _nombreController.text.trim(), 'descripcion': _descripcionController.text.trim(), 'precioMXN': precio, 'fechaCreacion': FieldValue.serverTimestamp()});
        } else {
          await _coleccionProductos.doc(idDocumento).update({'nombre': _nombreController.text.trim(), 'descripcion': _descripcionController.text.trim(), 'precioMXN': precio});
        }
      }
    }
  }

  Future<bool> _confirmarEliminacion(String idDocumento, String nombreProducto) async {
    HapticFeedback.heavyImpact();
    final bool? confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Eliminar producto?', style: TextStyle(fontWeight: FontWeight.bold)),
        content: Text('Estás a punto de eliminar "$nombreProducto". Esta acción no se puede deshacer.'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold))),
          ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))), onPressed: () => Navigator.pop(context, true), child: const Text('Eliminar')),
        ],
      ),
    );
    return confirmar ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Crypto POS', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: -0.5)),
        centerTitle: false,
        backgroundColor: const Color(0xFF1E293B),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(icon: const Icon(Icons.account_balance_wallet_rounded), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const PantallaPerfil())), tooltip: 'Mis Wallets'),
          IconButton(icon: const Icon(Icons.add_circle_rounded, color: Color(0xFF00B060)), onPressed: () => _mostrarVentanaFormulario(context), tooltip: 'Nuevo Producto'),
          IconButton(icon: const Icon(Icons.logout_rounded, size: 20), onPressed: () async => await FirebaseAuth.instance.signOut(), tooltip: 'Cerrar Sesión'),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 🔥 NUEVO ENCABEZADO DE BIENVENIDA
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Hola de nuevo 👋', style: TextStyle(color: Colors.grey[500], fontSize: 16, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                const Text('¿Qué vamos a cobrar hoy?', style: TextStyle(color: Color(0xFF1E293B), fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
              ],
            ),
          ),

          Expanded(
            child: StreamBuilder(
              stream: _coleccionProductos.orderBy('fechaCreacion', descending: true).snapshots(),
              builder: (context, AsyncSnapshot<QuerySnapshot> snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator(color: Color(0xFF00B060)));
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(
                      child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(padding: const EdgeInsets.all(24), decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 20)]), child: Icon(Icons.inventory_2_rounded, size: 80, color: Colors.grey[300])),
                            const SizedBox(height: 24),
                            Text('Tu catálogo está vacío', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.grey[800])),
                            const SizedBox(height: 8),
                            Text('Toca el ícono "+" arriba para comenzar', style: TextStyle(fontSize: 15, color: Colors.grey[500]))
                          ]
                      )
                  );
                }

                return ListView.builder(
                  padding: EdgeInsets.only(left: 16, right: 16, top: 10, bottom: _cuentaActual.isNotEmpty ? 120 : 20),
                  itemCount: snapshot.data!.docs.length,
                  itemBuilder: (context, index) {
                    final documento = snapshot.data!.docs[index];
                    final String nombre = documento['nombre'] ?? '';
                    final double precio = (documento['precioMXN'] ?? 0.0).toDouble();
                    final String id = documento.id;
                    final String inicial = nombre.isNotEmpty ? nombre[0].toUpperCase() : 'P';
                    final itemEnCuenta = _cuentaActual.where((item) => item.id == id).firstOrNull;
                    final int cantidadEnCuenta = itemEnCuenta?.cantidad ?? 0;

                    return TweenAnimationBuilder<double>(
                      tween: Tween<double>(begin: 0.0, end: 1.0),
                      duration: Duration(milliseconds: 300 + (index * 50).clamp(0, 500)),
                      builder: (context, value, child) => Opacity(opacity: value, child: Transform.translate(offset: Offset(0, 20 * (1 - value)), child: child)),
                      child: Dismissible(
                        key: Key(id),
                        direction: DismissDirection.endToStart,
                        confirmDismiss: (direction) async => await _confirmarEliminacion(id, nombre),
                        background: Container(alignment: Alignment.centerRight, padding: const EdgeInsets.only(right: 24), margin: const EdgeInsets.only(bottom: 16), decoration: BoxDecoration(color: Colors.redAccent, borderRadius: BorderRadius.circular(20)), child: const Icon(Icons.delete_sweep_rounded, color: Colors.white, size: 32)),
                        child: ItemProductoAnimado(
                          id: id, nombre: nombre, precio: precio, inicial: inicial, cantidadEnCuenta: cantidadEnCuenta,
                          onAdd: () => _agregarALaCuenta(id, nombre, precio),
                          onRemove: () => _restarDeLaCuenta(id), // 🔥 Pasamos la nueva función
                          onEdit: () => _mostrarVentanaFormulario(context, documento),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),

      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        transitionBuilder: (child, animation) => SlideTransition(position: Tween<Offset>(begin: const Offset(0, 1.5), end: Offset.zero).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutBack)), child: child),
        child: _cuentaActual.isNotEmpty
            ? Container(
          key: const ValueKey('BarraCuenta'),
          margin: const EdgeInsets.symmetric(horizontal: 16),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(color: const Color(0xFF1E293B), borderRadius: BorderRadius.circular(25), boxShadow: [BoxShadow(color: const Color(0xFF00B060).withOpacity(0.4), blurRadius: 20, offset: const Offset(0, 8))]),
          child: SafeArea(
            top: false,
            child: Row(
              children: [
                Container(decoration: BoxDecoration(color: Colors.redAccent.withOpacity(0.2), shape: BoxShape.circle), child: IconButton(icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent), onPressed: _limpiarCuenta, tooltip: 'Vaciar cuenta')),
                const SizedBox(width: 12),
                Expanded(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [Text('${_cuentaActual.fold(0, (sum, item) => sum + item.cantidad)} artículos', style: TextStyle(color: Colors.grey[400], fontSize: 13, fontWeight: FontWeight.w500)), Text('Total: \$${_calcularTotalCuenta().toStringAsFixed(2)}', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold))])),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00B060), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14), elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    Navigator.push(context, MaterialPageRoute(builder: (context) => PantallaCobro(totalMXN: _calcularTotalCuenta(), resumenCuenta: '${_cuentaActual.fold(0, (sum, item) => sum + item.cantidad)} arts'))).then((_) => _limpiarCuenta());
                  },
                  icon: const Icon(Icons.qr_code_rounded, size: 20), label: const Text('Cobrar', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                )
              ],
            ),
          ),
        )
            : const SizedBox.shrink(),
      ),
    );
  }
}

class ItemProductoAnimado extends StatefulWidget {
  final String id;
  final String nombre;
  final double precio;
  final String inicial;
  final int cantidadEnCuenta;
  final VoidCallback onAdd;
  final VoidCallback onRemove; // 🔥 Nuevo callback
  final VoidCallback onEdit;

  const ItemProductoAnimado({super.key, required this.id, required this.nombre, required this.precio, required this.inicial, required this.cantidadEnCuenta, required this.onAdd, required this.onRemove, required this.onEdit});

  @override
  State<ItemProductoAnimado> createState() => _ItemProductoAnimadoState();
}

class _ItemProductoAnimadoState extends State<ItemProductoAnimado> {
  double _escala = 1.0;

  void _animarToque(VoidCallback accion) {
    setState(() => _escala = 0.95);
    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted) setState(() => _escala = 1.0);
    });
    accion();
  }

  @override
  Widget build(BuildContext context) {
    final bool seleccionado = widget.cantidadEnCuenta > 0;

    return AnimatedScale(
      scale: _escala,
      duration: const Duration(milliseconds: 150),
      curve: Curves.easeOutBack,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
            color: seleccionado ? const Color(0xFF00B060).withOpacity(0.08) : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: seleccionado ? const Color(0xFF00B060).withOpacity(0.5) : Colors.transparent, width: 2),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))]
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => _animarToque(widget.onAdd),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  // Avatar
                  Container(
                      width: 52, height: 52,
                      decoration: BoxDecoration(color: seleccionado ? const Color(0xFF00B060) : const Color(0xFF1E293B).withOpacity(0.05), borderRadius: BorderRadius.circular(16)),
                      child: Center(child: Text(seleccionado ? '✓' : widget.inicial, style: TextStyle(fontSize: seleccionado ? 24 : 22, fontWeight: FontWeight.bold, color: seleccionado ? Colors.white : const Color(0xFF1E293B))))
                  ),
                  const SizedBox(width: 16),

                  // Textos centrales y 🔥 NUEVO CONTROLES DE CANTIDAD
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(widget.nombre, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
                            const SizedBox(height: 6),

                            if (!seleccionado)
                              Text('Toca para agregar', style: TextStyle(fontSize: 13, color: Colors.grey[500], fontWeight: FontWeight.w500))
                            else
                            // 🔥 Stepper de +/-
                              Row(
                                children: [
                                  GestureDetector(
                                    onTap: () => _animarToque(widget.onRemove),
                                    child: Container(padding: const EdgeInsets.all(4), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.grey.shade300)), child: const Icon(Icons.remove, size: 16, color: Colors.black54)),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 12),
                                    child: Text('${widget.cantidadEnCuenta}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF00B060))),
                                  ),
                                  GestureDetector(
                                    onTap: () => _animarToque(widget.onAdd),
                                    child: Container(padding: const EdgeInsets.all(4), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.grey.shade300)), child: const Icon(Icons.add, size: 16, color: Colors.black54)),
                                  ),
                                ],
                              )
                          ]
                      )
                  ),

                  // Precio y Botón Editar
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('\$${widget.precio.toStringAsFixed(2)}', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: seleccionado ? const Color(0xFF00B060) : const Color(0xFF1E293B))),
                      const SizedBox(height: 4),
                      InkWell(
                        onTap: widget.onEdit,
                        borderRadius: BorderRadius.circular(10),
                        child: Padding(
                          padding: const EdgeInsets.all(4.0),
                          child: Row(
                            children: [
                              Icon(Icons.edit_rounded, size: 14, color: Colors.grey[400]),
                              const SizedBox(width: 4),
                              Text('Editar', style: TextStyle(fontSize: 12, color: Colors.grey[500], fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ),
                      )
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}