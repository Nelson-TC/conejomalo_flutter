import 'package:dio/dio.dart';
import 'package:dio/browser.dart';

HttpClientAdapter createAdapter() {
  final adapter = BrowserHttpClientAdapter();
  adapter.withCredentials = true; // allow cross-origin cookies
  return adapter;
}
