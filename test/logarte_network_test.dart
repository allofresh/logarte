import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logarte/logarte.dart';

class _Body {
  int formatted = 0;

  Map<String, Object?> toJson() {
    formatted++;
    return {'id': 1};
  }
}

/// Answers every call with [body] instead of using the network.
class _Answer extends Interceptor {
  _Answer(this.body, {required this.fails});

  final _Body body;
  final bool fails;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final response = Response<Object?>(
      requestOptions: options,
      statusCode: fails ? 500 : 200,
      data: body,
    );
    if (fails) {
      handler.reject(
        DioException.badResponse(
          statusCode: 500,
          requestOptions: options,
          response: response,
        ),
        true,
      );
    } else {
      handler.resolve(response, true);
    }
  }
}

void main() {
  void send(Logarte logarte, _Body body, {required bool write}) {
    logarte.network(
      request: NetworkRequestLogarteEntry(
        url: 'https://example.com/items',
        method: 'POST',
        headers: {'x-item': body},
        body: body,
      ),
      response: NetworkResponseLogarteEntry(
        statusCode: 200,
        headers: const {'content-type': 'application/json'},
        body: body,
      ),
      write: write,
    );
  }

  test(
    'given the console output is off and the text log is not written '
    'when a call is logged '
    'then nothing in it is formatted and the call is still listed',
    () {
      final logarte = Logarte(disableDebugConsoleLogs: true);
      final body = _Body();

      send(logarte, body, write: false);

      expect(body.formatted, 0);
      final entry = logarte.logs.value.single as NetworkLogarteEntry;
      expect(entry.response.body, same(body));
    },
  );

  test(
    'given the text log is written '
    'when a call is logged '
    'then the formatted call is in it',
    () {
      final logarte = Logarte(disableDebugConsoleLogs: true);
      final body = _Body();

      send(logarte, body, write: true);

      expect(body.formatted, 3);
      expect(
        logarte.logs.value.whereType<PlainLogarteEntry>().map((e) => e.message),
        contains('RESPONSE BODY: {\n  "id": 1\n}'),
      );
    },
  );

  test(
    'given the console output is on '
    'when a call is logged '
    'then it is formatted for the console',
    () {
      final logarte = Logarte();
      final body = _Body();

      send(logarte, body, write: false);

      expect(body.formatted, 3);
    },
  );

  for (final fails in [false, true]) {
    test(
      'given an app that logs its calls with the interceptor '
      'when a call ${fails ? 'fails' : 'succeeds'} '
      'then its response is not formatted and the call is listed',
      () async {
        final logarte = Logarte(disableDebugConsoleLogs: true);
        final body = _Body();
        final dio = Dio()
          ..interceptors.addAll([
            LogarteDioInterceptor(logarte),
            _Answer(body, fails: fails),
          ]);

        final call = dio.get<Object?>('https://example.com/items');
        await (fails ? expectLater(call, throwsA(isA<DioException>())) : call);

        expect(body.formatted, 0);
        final entry = logarte.logs.value.single as NetworkLogarteEntry;
        expect(entry.response.body, same(body));
      },
    );
  }
}
