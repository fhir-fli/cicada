// CDC's IIS SOAP web service in front of the forecaster, for AIRA's connector
// and any IIS client: POST a SOAP 1.2 envelope (connectivityTest or
// submitSingleMessage); GET with ?wsdl for CDC's WSDL.
//
//   dart run bin/server.dart [port]      (default 8081, or $PORT)
//
// The store of VXU messages lives only as long as the process.
import 'dart:convert';
import 'dart:io';

import 'package:cicada_v2/src/adapter/soap.dart';
import 'package:cicada_v2/src/adapter/v2_service.dart';

Future<void> main(List<String> args) async {
  final port = int.parse(
    Platform.environment['PORT'] ?? (args.isEmpty ? '8081' : args.first),
  );
  final wsdl = File.fromUri(
    Platform.script.resolve('../third_party/cdc-iis-2011/cdc.wsdl'),
  );
  final service = V2Service();
  final server = await HttpServer.bind(InternetAddress.anyIPv4, port);
  stdout.writeln('cicada version 2 service listening on port ${server.port}');
  await for (final request in server) {
    try {
      if (request.method == 'GET' &&
          request.uri.queryParameters.containsKey('wsdl')) {
        request.response.headers.contentType = ContentType(
          'text',
          'xml',
          charset: 'utf-8',
        );
        request.response.write(await wsdl.readAsString());
      } else if (request.method == 'POST') {
        final body = await utf8.decoder.bind(request).join();
        final reply = handleSoap(body, service);
        request.response
          ..statusCode = reply.status
          ..headers.set(HttpHeaders.contentTypeHeader, reply.contentType)
          ..write(reply.body);
      } else {
        request.response
          ..statusCode = HttpStatus.methodNotAllowed
          ..write('POST a SOAP 1.2 envelope, or GET ?wsdl.');
      }
    } on FormatException catch (e) {
      // A body that is not UTF-8 is the client's fault.
      request.response
        ..statusCode = HttpStatus.badRequest
        ..write('The body is not UTF-8: ${e.message}');
    } on Object catch (e) {
      // Anything else is ours; one bad request never stops the service.
      stderr.writeln('request failed: $e');
      request.response.statusCode = HttpStatus.internalServerError;
    }
    await request.response.close();
  }
}
