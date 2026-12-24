import 'dart:math';

import 'package:domino_pr/engine/pr_domino_engine.dart';
import 'package:domino_pr/models/domino_tile.dart';
import 'package:domino_pr/models/game_state.dart';
import 'package:domino_pr/models/pr_rules.dart';
import 'package:domino_pr/network/local_client.dart';
import 'package:domino_pr/network/local_host_server.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('LocalHostServer and LocalDominoClient sync Android/iPhone lobby and turns', () async {
    final host = LocalHostServer(
      engine: PRDominoEngine(random: Random(7)),
      botThinkDelay: const Duration(milliseconds: 20),
    );
    final client = LocalDominoClient();

    addTearDown(() async {
      await client.dispose();
      await host.dispose();
    });

    await host.start(
      hostName: 'AndroidHost',
      rules: PRRulesConfig.clasico200(),
      port: 0, // Ephemeral OS-assigned port for isolated testing
      enableBroadcast: false,
    );

    final welcomeFuture = client.welcomeStream.first;
    final states = <DominoGameState>[];
    final stateSub = client.stateStream.listen(states.add);
    addTearDown(stateSub.cancel);

    await client.connect(
      hostIp: '127.0.0.1',
      port: host.port,
      playerName: 'iPhoneAmigo',
    );

    final welcome = await welcomeFuture.timeout(const Duration(seconds: 3));
    expect(welcome.assignedSeat, 2); // Default partner seat first

    // Switch seat in lobby from 2 -> 3 (opponents team)
    final switchedWelcome = client.welcomeStream.first;
    client.selectSeat(3);
    final updatedWelcome =
        await switchedWelcome.timeout(const Duration(seconds: 3));
    expect(updatedWelcome.assignedSeat, 3);

    // Build deterministic deck so Seat 0 (Host) holds 6-6 and Seat 3 (Client) plays next.
    final deck = DominoTile.fullDoubleSixSet();
    final idx66 = deck.indexOf(const DominoTile(6, 6));
    final tmp0 = deck[0];
    deck[0] = deck[idx66];
    deck[idx66] = tmp0;

    // Ensure Seat 3 (indices 21..27) has tile (6, 5) so client has a legal play!
    final idx65 = deck.indexOf(const DominoTile(5, 6));
    final tmp21 = deck[21];
    deck[21] = deck[idx65];
    deck[idx65] = tmp21;

    final playingFuture = client.stateStream
        .firstWhere((s) => s.phase == MatchPhase.playing && s.handNumber == 1);
    host.startMatch(predeterminedDeck: deck);

    final clientPlayingState =
        await playingFuture.timeout(const Duration(seconds: 3));

    // Verify privacy: client sees its own 7 tiles, and 0 tiles for Host/bots.
    expect(clientPlayingState.seats[3].hand.length, 7);
    expect(clientPlayingState.seats[0].hand, isEmpty);
    expect(clientPlayingState.seats[0].tileCount, 7);
    expect(clientPlayingState.currentTurnSeat, 0);

    // Host plays 6-6 -> turn passes counter-clockwise to Seat 3 (the Client!).
    final clientTurnFuture =
        client.stateStream.firstWhere((s) => s.currentTurnSeat == 3);
    host.hostPlayTile(const DominoTile(6, 6), BoardEnd.right);
    final onClientTurn =
        await clientTurnFuture.timeout(const Duration(seconds: 3));
    expect(onClientTurn.board.length, 1);

    // Client plays 5-6 on right end -> board grows to 2 tiles!
    final afterClientPlayFuture =
        client.stateStream.firstWhere((s) => s.board.length >= 2);
    client.playTile(const DominoTile(5, 6), BoardEnd.right);
    final afterClientPlay =
        await afterClientPlayFuture.timeout(const Duration(seconds: 3));
    expect(afterClientPlay.board.length, greaterThanOrEqualTo(2));
  });
}
