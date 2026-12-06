import 'package:flutter/foundation.dart';

typedef ProjectAddress = ({String street, String zip, String city});

class ProjectLocation extends ValueNotifier<ProjectAddress?> {
  ProjectLocation() : super(null);
}
