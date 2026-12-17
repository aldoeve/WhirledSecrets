import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:whirled_secrets/consts/app_colors.dart';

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

Widget basicCopyableText(String text, BuildContext context) {
  return InkWell(
    onTap: () async {
      await Clipboard.setData(ClipboardData(text: text));
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Copied to clipboard')));
    },
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.orange),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(text),
    ),
  );
}
