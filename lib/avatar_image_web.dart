import 'package:flutter/widgets.dart';

ImageProvider<Object>? avatarImage(String path) =>
    path.isEmpty ? null : NetworkImage(path);
