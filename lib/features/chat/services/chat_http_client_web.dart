import 'package:http/browser_client.dart';
import 'package:http/http.dart' as http;

http.Client createChatClient() => BrowserClient()..withCredentials = true;
