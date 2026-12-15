/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

/// Only explicit self-hosted endpoints are allowed. In particular, a missing
/// endpoint would silently select the upstream service in Core.
String requireSyncEndpoint(String? value) {
  const invalid = FormatException('Choose a self-hosted HTTPS sync server.');
  if (value == null || value.contains(RegExp(r'[\s\\%]'))) throw invalid;
  final uri = Uri.tryParse(value);
  if (uri == null ||
      !uri.hasAuthority ||
      uri.host.isEmpty ||
      uri.userInfo.isNotEmpty ||
      uri.authority.contains('@') ||
      uri.hasQuery ||
      uri.hasFragment ||
      uri.port < 1 ||
      uri.port > 65535) {
    throw invalid;
  }
  final host = uri.host;
  if (!RegExp(r'^[a-z0-9.-]+$').hasMatch(host) && host != '::1') throw invalid;
  if (host.endsWith('.') || host.contains('..')) throw invalid;
  for (final domain in [
    'ankiweb.net',
    'ankiuser.net',
    'ankisrs.net',
    'ankiweb.com',
    'anki.net',
  ]) {
    if (host == domain || host.endsWith('.$domain')) throw invalid;
  }
  if (uri.scheme != 'https' &&
      !(uri.scheme == 'http' &&
          const {'127.0.0.1', '::1', 'localhost'}.contains(host))) {
    throw invalid;
  }
  return uri
      .replace(path: uri.path.endsWith('/') ? uri.path : '${uri.path}/')
      .toString();
}

void checkServerResponse(String original, String returned) {
  if (returned.isNotEmpty &&
      requireSyncEndpoint(returned) != requireSyncEndpoint(original)) {
    throw StateError('Sync server changes require a new login.');
  }
}
