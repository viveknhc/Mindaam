import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindaam/core/network/api_client.dart';
import 'package:mindaam/core/network/api_exception.dart';

class CoinPack {
  const CoinPack({
    required this.id,
    required this.name,
    required this.coins,
    required this.pricePaise,
    required this.appleProductId,
    required this.googleProductId,
    this.highlighted = false,
  });

  factory CoinPack.fromJson(Map<String, dynamic> j) => CoinPack(
    id: j['id'] as String,
    name: j['name'] as String? ?? '',
    coins: (j['coins'] as num).toInt(),
    pricePaise: (j['pricePaise'] as num).toInt(),
    appleProductId: j['appleProductId'] as String,
    googleProductId: j['googleProductId'] as String,
    highlighted: j['highlighted'] == true,
  );

  final String id;
  final String name;
  final int coins;
  final int pricePaise;
  final String appleProductId;
  final String googleProductId;
  final bool highlighted;
}

class WalletSummary {
  const WalletSummary({required this.coinBalance, required this.packs});

  factory WalletSummary.fromJson(Map<String, dynamic> j) => WalletSummary(
    coinBalance: (j['coinBalance'] as num?)?.toInt() ?? 0,
    packs: [
      for (final p in (j['packs'] as List? ?? const []))
        CoinPack.fromJson(Map<String, dynamic>.from(p as Map)),
    ],
  );

  final int coinBalance;
  final List<CoinPack> packs;
}

/// Calls the `/wallet` endpoints.
class WalletRepository {
  WalletRepository(this._dio, {Random? random})
    : _random = random ?? Random.secure();
  final Dio _dio;
  final Random _random;

  Future<WalletSummary> summary() => guardApi(() async {
    final res = await _dio.get<Map<String, dynamic>>('/wallet');
    return WalletSummary.fromJson(res.data!);
  });

  /// Development only: the API runs with `IAP_VERIFY_MODE=fake` and credits
  /// any `fake:<id>` proof. Real purchases go through the App Store and Play
  /// (module 8). Returns the new coin balance.
  Future<int> buyWithTestPurchase(CoinPack pack) => guardApi(() async {
    final apple = defaultTargetPlatform == TargetPlatform.iOS;
    final id = List.generate(
      16,
      (_) => _random.nextInt(36).toRadixString(36),
    ).join();
    final res = await _dio.post<Map<String, dynamic>>(
      '/wallet/purchases',
      data: {
        'store': apple ? 'APPLE' : 'GOOGLE',
        'productId': apple ? pack.appleProductId : pack.googleProductId,
        'proof': 'fake:dev$id',
      },
    );
    return (res.data!['coinBalance'] as num).toInt();
  });
}

final walletRepositoryProvider = Provider<WalletRepository>(
  (ref) => WalletRepository(ref.watch(dioProvider)),
);
