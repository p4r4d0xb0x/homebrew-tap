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
