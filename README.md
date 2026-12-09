# p4r4d0xb0x homebrew-tap

Personal Homebrew tap. Provides an `openssh` formula that builds OpenSSH from
upstream portable `master`, so post-quantum key types such as `mldsa87-p384`
(available on master only; no release tag yet) can be used.

## Install

```sh
brew tap p4r4d0xb0x/tap
brew install --HEAD p4r4d0xb0x/tap/openssh
```

## Update to the latest upstream master

```sh
brew update
brew upgrade --fetch-HEAD p4r4d0xb0x/tap/openssh
```

## Notes

- The formula keeps upstream's OpenSSL/ldns/libfido2/PAM/kerberos configure
  flags, so ML-DSA (`USE_MLDSA`) and `WITH_OPENSSL` stay enabled.
- HEAD builds run `autoreconf -fiv` before `configure`.
- Then `ssh-keygen -t mldsa87-p384 -f ~/.ssh/id_mldsa87` works.

## Automation

`.github/workflows/openssh.yml` runs about every 3 days (and on demand via
`workflow_dispatch`):

- **sync** regenerates `Formula/openssh.rb` from homebrew-core's `openssh.rb`
  with `scripts/sync_formula.py`, so stable deps/flags follow core while the
  `head` block, `autoreconf`, and sshd_config guard are re-applied. If the
  transform cannot apply cleanly the job fails instead of committing a
  half-updated formula.
- **build** taps this repo on a macOS arm64 (`macos-15`) runner, runs
  `brew install --HEAD --build-from-source p4r4d0xb0x/tap/openssh`, and asserts
  `mldsa87-p384` is available (`ssh -Q key`, `ssh-keygen -t mldsa87-p384`).
