#!/usr/bin/env python3
"""Regenerate this tap's openssh.rb from homebrew-core's openssh.rb.

Keeps the tap-specific HEAD support (upstream openssh-portable master, which
builds mldsa87-p384) deterministically on top of the current core formula:
  - remove the core bottle block (this tap has no bottles),
  - add a `head` block with autoconf/automake build deps,
  - run `autoreconf -fiv` before configure on HEAD,
  - only inreplace sshd_config's Cellar prefix when it is actually present.
If any anchor is missing (core formula restructured), fail instead of writing a
half-applied formula.
"""
import re
import sys
import urllib.request

CORE_URL = "https://raw.githubusercontent.com/Homebrew/homebrew-core/HEAD/Formula/o/openssh.rb"

HEAD_BLOCK = [
    '  # Upstream portable master builds mldsa87-p384 (USE_MLDSA + WITH_OPENSSL).',
    '  # There is no release tag yet, so HEAD is the only way to get it.',
    '  head do',
    '    url "https://github.com/openssh/openssh-portable.git", branch: "master"',
    '    depends_on "autoconf" => :build',
    '    depends_on "automake" => :build',
    '  end',
]


def transform(text):
    lines = text.splitlines()

    if any(l.strip() == 'head do' for l in lines):
        raise SystemExit('sync: core formula unexpectedly already has a head block')

    # Drop the core bottle block (no bottles are published for this tap).
    out, i = [], 0
    while i < len(lines):
        if lines[i].rstrip() == '  bottle do':
            i += 1
            while i < len(lines) and lines[i].rstrip() != '  end':
                i += 1
            i += 1
            continue
        out.append(lines[i])
        i += 1
    lines = out

    # Insert the head block right after the license line.
    for idx, l in enumerate(lines):
        if re.match(r'\s*license\s+"', l):
            lines[idx + 1:idx + 1] = HEAD_BLOCK
            break
    else:
        raise SystemExit('sync: license anchor not found')

    # Run autoreconf before configure for a git checkout.
    for idx, l in enumerate(lines):
        if l.strip() == 'def install':
            lines[idx + 1:idx + 1] = [
                '    # A git checkout lacks the generated configure script.',
                '    system "autoreconf", "-fiv" if build.head?',
                '',
            ]
            break
    else:
        raise SystemExit('sync: def install anchor not found')

    # Guard the sshd_config prefix rewrite to when the prefix exists.
    for idx, l in enumerate(lines):
        if l.rstrip() == '    inreplace etc/"ssh/sshd_config", prefix, opt_prefix':
            lines[idx:idx + 1] = [
                '    # Upstream HEAD may not embed the Cellar prefix; only rewrite when present.',
                '    sshd_config = etc/"ssh/sshd_config"',
                '    inreplace sshd_config, prefix, opt_prefix if sshd_config.read.include?(prefix)',
            ]
            break
    else:
        raise SystemExit('sync: sshd_config inreplace anchor not found')

    return '\n'.join(lines) + '\n'


def main():
    src = sys.argv[1] if len(sys.argv) > 1 else CORE_URL
    if src.startswith(('http://', 'https://')):
        with urllib.request.urlopen(src) as resp:
            text = resp.read().decode()
    else:
        with open(src, encoding='utf-8') as fh:
            text = fh.read()
    sys.stdout.write(transform(text))


if __name__ == '__main__':
    main()
