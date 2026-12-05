// Dart imports:
import 'dart:io';

// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';

typedef HostLookup = Future<List<InternetAddress>> Function(String host);

bool isLocalAddress(InternetAddress address) {
  final b = address.rawAddress;

  return switch (address.type) {
    InternetAddressType.IPv4 => switch (b) {
      [10, ...] => true,
      [172, final x, ...] when x >= 16 && x <= 31 => true,
      [192, 168, ...] => true,
      [169, 254, ...] => true,
      [100, final x, ...] when x >= 64 && x <= 127 => true,
      [final x, ...] when x >= 224 && x <= 239 => true,
      [255, 255, 255, 255] => true,
      _ => false,
    },
    InternetAddressType.IPv6 => switch (b) {
      [0xfe, final x, ...] when x & 0xc0 == 0x80 => true,
      [final x, ...] when x & 0xfe == 0xfc => true,
      [0xff, ...] => true,
      [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0xff, 0xff, ...] => isLocalAddress(
        InternetAddress.fromRawAddress(
          b.sublist(12),
          type: InternetAddressType.IPv4,
        ),
      ),
      _ => false,
    },
    _ => false,
  };
}

Future<bool> isLocalHost(String host, {required HostLookup lookup}) async {
  final normalized = host.toLowerCase();

  if (normalized.endsWith('.local')) return true;

  if (InternetAddress.tryParse(normalized) case final address?) {
    return isLocalAddress(address);
  }

  try {
    final addresses = await lookup(normalized);
    return addresses.any(isLocalAddress);
  } catch (_) {
    return false;
  }
}

final hostLookupProvider = Provider<HostLookup>(
  (_) => InternetAddress.lookup,
  name: 'hostLookupProvider',
);
