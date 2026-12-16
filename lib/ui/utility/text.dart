import 'package:material_ui/material_ui.dart';

Widget basicTextForm(
  String label,
  String hint,
  String? Function(String?)? validator,
  TextEditingController? controller,
) {
  return TextFormField(
    decoration: InputDecoration(labelText: label, hintText: hint),
    validator: validator,
    controller: controller,
  );
}
