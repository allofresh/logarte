import 'package:flutter_test/flutter_test.dart';
import 'package:logarte/logarte.dart';

class _Body {
  int formatted = 0;

  Map<String, Object?> toJson() {
    formatted++;
    return {'id': 1};
  }
}

void main() {
  void send(Logarte logarte, _Body body, {required bool write}) {
    logarte.network(
      request: NetworkRequestLogarteEntry(
        url: 'https://example.com/items',
        method: 'POST',
        headers: const {'accept': 'application/json'},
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
    'then its bodies are not formatted and the call is still listed',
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
    'then the formatted bodies are in it',
    () {
      final logarte = Logarte(disableDebugConsoleLogs: true);
      final body = _Body();

      send(logarte, body, write: true);

      expect(body.formatted, 2);
      expect(
        logarte.logs.value.whereType<PlainLogarteEntry>().map((e) => e.message),
        contains('RESPONSE BODY: {\n  "id": 1\n}'),
      );
    },
  );

  test(
    'given the console output is on '
    'when a call is logged '
    'then its bodies are formatted for the console',
    () {
      final logarte = Logarte();
      final body = _Body();

      send(logarte, body, write: false);

      expect(body.formatted, 2);
    },
  );
}
