// SPDX-FileCopyrightText: 2019-Present, 2020 Famedly GmbH
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:matrix/matrix.dart';
import 'package:vodozemac/vodozemac.dart' as vod;

import 'fake_database.dart';

const ssssPassphrase = 'nae7ahDiequ7ohniufah3ieS2je1thohX4xeeka7aixohsho9O';
const ssssKey = 'EsT9 RzbW VhPW yqNp cC7j ViiW 5TZB LuY4 ryyv 9guN Ysmr WDPH';

// key @test:fakeServer.notExisting
const pickledOlmAccount =
    'huxcPifHlyiQsX7cZeMMITbka3hLeUT3ss6DLL6dV7knaD4wgAYK6gcWknkixnX8C5KMIyxzytxiNqAOhDFRE5NsET8hr2dQ8OvXX7M95eQ7/3dPi7FkPUIbvneTSGgJYNDxJdHsDJ8OBHZ3BoqUJFDbTzFfVJjEzN4G9XQwPDafZ2p5WyerOK8Twj/rvk5N+ERmkt1XgVLQl66we/BO1ugTeM3YpDHm5lTzFUitJGTIuuONsKG9mmzdAmVUJ9YIrSxwmOBdegbGA+LAl5acg5VOol3KxRgZUMJQRQ58zpBAs72oauHizv1QVoQ7uIUiCUeb9lym+TEjmApvhru/1CPHU90K5jHNZ57wb/4V9VsqBWuoNibzDWG35YTFLcx0o+1lrCIjm1QjuC0777G+L1HNw5wnppV3z/k0YujjuPS3wvOA30TjHg';

Future? vodInit;

// The first sync returns before its device-key query finishes. Tests that
// replace the master key must not race that query.
class _FixtureClient extends Client {
  _FixtureClient(
    super.clientName, {
    required super.database,
    super.httpClient,
    super.logLevel,
    super.onSoftLogout,
    super.sendTimelineEventTimeout,
  });

  Future<void>? deviceKeysUpdate;

  @override
  Future<void> updateUserDeviceKeys({Set<String>? additionalUsers}) =>
      deviceKeysUpdate = super.updateUserDeviceKeys(
        additionalUsers: additionalUsers,
      );
}

/// only use `path` if you explicitly if you need a db on path instead of in mem
Future<Client> getClient({
  Duration sendTimelineEventTimeout = const Duration(minutes: 1),
  String? databasePath,
}) async {
  try {
    vodInit ??= vod.init(
      wasmPath: './pkg/',
      libraryPath: './rust/target/debug/',
    );
    await vodInit;
  } catch (_) {
    Logs().d('Encryption via Vodozemac not enabled');
  }
  final client = _FixtureClient(
    logLevel: Level.verbose,
    'testclient',
    httpClient: FakeMatrixApi(),
    database: await getDatabase(databasePath: databasePath),
    onSoftLogout: (client) => client.refreshAccessToken(),
    sendTimelineEventTimeout: sendTimelineEventTimeout,
  );
  FakeMatrixApi.client = client;
  await client.checkHomeserver(
    Uri.parse('https://fakeServer.notExisting'),
    checkWellKnown: false,
  );
  await client.init(
    newToken: 'abcd',
    newRefreshToken: 'refresh_abcd',
    newUserID: UserId('@test:fakeServer.notExisting'),
    newHomeserver: client.homeserver,
    newDeviceName: 'Text Matrix Client',
    newDeviceID: DeviceId('GHTYAJCE'),
    newOlmAccount: pickledOlmAccount,
  );
  await client.deviceKeysUpdate;
  await client.abortSync();
  return client;
}

Future<Client> getOtherClient() async {
  final client = _FixtureClient(
    'othertestclient',
    httpClient: FakeMatrixApi(),
    database: await getDatabase(),
  );
  FakeMatrixApi.client = client;
  await client.checkHomeserver(
    Uri.parse('https://fakeServer.notExisting'),
    checkWellKnown: false,
  );
  await client.init(
    newToken: '1234',
    newUserID: UserId('@test:fakeServer.notExisting'),
    newHomeserver: client.homeserver,
    newDeviceName: 'Text Matrix Client',
    newDeviceID: DeviceId('OTHERDEVICE'),
  );
  await client.deviceKeysUpdate;
  return client;
}
