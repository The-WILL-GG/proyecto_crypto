class ItemCuenta {
  final String id;
  final String nombre;
  final double precio;
  int cantidad;

  ItemCuenta({
    required this.id,
    required this.nombre,
    required this.precio,
    this.cantidad = 1
  });
}