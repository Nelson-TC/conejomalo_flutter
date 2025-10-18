import 'package:dio/dio.dart';

// Default (non-web) returns null to let Dio choose the platform adapter.
HttpClientAdapter? createAdapter() => null;
