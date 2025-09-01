import 'dart:math';

import 'package:flutter/cupertino.dart';

double getWindowWidth(BuildContext context) {
  const maxWidth = 320.0;
  return min(MediaQuery.of(context).size.width, maxWidth);
}
