/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'package:url_launcher/url_launcher.dart';

/// Only explicit, user-confirmed HTTP(S) links can leave the reviewer.
enum ReviewerLinkKind { audio, anchor, external, blocked }

typedef ReviewerLinkLauncher = Future<bool> Function(Uri uri);

final class ReviewerLinkTarget {
  const ReviewerLinkTarget(this.kind, {this.fragment, this.uri});

  final ReviewerLinkKind kind;
  final String? fragment;
  final Uri? uri;
}

/// Classifies the exact rendered href without resolving relative URLs against
/// a collection path or executing any card-provided script.
ReviewerLinkTarget classifyReviewerLink(String? href) {
  const blocked = ReviewerLinkTarget(ReviewerLinkKind.blocked);
  // Keep the original reviewer audio route and its own validation unchanged.
  if (href?.startsWith('playsound:') ?? false) {
    return const ReviewerLinkTarget(ReviewerLinkKind.audio);
  }
  if (href == null ||
      href.isEmpty ||
      href.length > 8192 ||
      RegExp(r'[\x00-\x20\x7f-\x9f\\]').hasMatch(href) ||
      RegExp(r'\s').hasMatch(href) ||
      RegExp(r'[\u200b-\u200f\u202a-\u202e\u2060-\u206f\ufeff]')
          .hasMatch(href)) {
    return blocked;
  }
  if (href.startsWith('#')) {
    // Flutter HTML's pinned anchor contract uses the exact literal ID, not
    // a decoded CSS selector or document URL.
    final fragment = href.substring(1);
    return fragment.isEmpty
        ? blocked
        : ReviewerLinkTarget(ReviewerLinkKind.anchor, fragment: fragment);
  }
  final authorityMatch = RegExp(
    r'^https?://([^/?#]+)',
    caseSensitive: false,
  ).firstMatch(href);
  if (authorityMatch == null ||
      RegExp(r'%(?![0-9a-fA-F]{2})').hasMatch(href) ||
      RegExp(
        r'%(?:0[0-9a-f]|1[0-9a-f]|7f|5c)',
        caseSensitive: false,
      ).hasMatch(href)) {
    return blocked;
  }
  final authority = authorityMatch.group(1)!;
  if (authority.contains('@') ||
      authority.contains('%') ||
      RegExp(r'[^\x21-\x7e]').hasMatch(authority) ||
      authority.endsWith(':')) {
    return blocked;
  }
  try {
    final uri = Uri.parse(href);
    if ((uri.scheme != 'http' && uri.scheme != 'https') ||
        !uri.hasAuthority ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        (uri.hasPort && (uri.port < 1 || uri.port > 65535))) {
      return blocked;
    }
    // Do not reinterpret percent-encoded or Unicode authority text as a
    // different host. URI parsing validates bracketed IPv6 literals.
    if (!authority.startsWith('[')) {
      final host = uri.host.endsWith('.')
          ? uri.host.substring(0, uri.host.length - 1)
          : uri.host;
      final labels = host.split('.');
      // Browsers can reinterpret noncanonical numeric hosts as IPv4.
      // Admit a numeric final label only as an exact decimal IPv4 quartet.
      if (RegExp(r'^(?:[0-9]+|0[xX][0-9a-fA-F]+)$').hasMatch(labels.last) &&
          (labels.length != 4 ||
              !labels.every(
                (part) =>
                    RegExp(r'^(?:0|[1-9][0-9]{0,2})$').hasMatch(part) &&
                    int.parse(part) <= 255,
              ))) {
        return blocked;
      }
      if (host.length > 253 ||
          !labels.every(
            (part) =>
                RegExp(r'^[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?$')
                    .hasMatch(part),
          )) {
        return blocked;
      }
    }
    return ReviewerLinkTarget(ReviewerLinkKind.external, uri: uri);
  } on FormatException {
    return blocked;
  }
}

Future<bool> launchReviewerExternalLink(Uri uri) => launchUrl(
  uri,
  mode: LaunchMode.externalApplication,
  webOnlyWindowName: '_blank',
);
