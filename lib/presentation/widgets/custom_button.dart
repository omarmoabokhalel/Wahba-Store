import 'package:flutter/material.dart';

class CustomButton extends StatelessWidget {
  const CustomButton({super.key,required this.title ,required this.onPressed });
  final String title;
  final void Function()? onPressed;

  @override
  Widget build(BuildContext context) {
    return MaterialButton(
      onPressed: onPressed,
      color: Colors.black,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(19)),
      minWidth: double.infinity,
      height: 60,
      child: Text(
        title,
        style: TextStyle(fontSize: 18, color: Color(0xffFFF9FF)),
      ),
    );
  }
}
