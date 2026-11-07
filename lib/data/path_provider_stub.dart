import 'dart:io' show Directory;

Future<Directory> getApplicationSupportDirectory() async =>
    Directory('app_support');
