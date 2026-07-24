import 'dart:convert';
import 'package:http/http.dart' as http;

class BitsoApiService {
  //
  Future<double> obtenerPrecio(String book) async {
    try {
      //
      final url = Uri.parse('https://api.bitso.com/v3/ticker/?book=$book');
      final response = await http.get(url);

      // conexion fue un exito
      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        if (json['success'] == true) {
          //
          return double.parse(json['payload']['last']);
        }
      }
      return 0.0;
    } catch (e) {
      print('Error al conectar con Bitso: $e');
      return 0.0;
    }
  }
}