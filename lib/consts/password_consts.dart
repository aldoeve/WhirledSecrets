const stdUserPswdLength = 12;
final pswdRe = RegExp(r'[a-zA-Z0-9!@#$%^&*\-_=+?]');

final saltRe = RegExp(r'^[0-9A-F]{4}(-[0-9A-F]{4})*(-[0-9A-F]{2})?$');