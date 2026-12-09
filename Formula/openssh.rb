class Openssh < Formula
  desc "OpenBSD freely-licensed SSH connectivity tools"
  homepage "https://www.openssh.com/"
  url "https://cdn.openbsd.org/pub/OpenBSD/OpenSSH/portable/openssh-10.6p2.tar.gz"
  mirror "https://cloudflare.cdn.openbsd.org/pub/OpenBSD/OpenSSH/portable/openssh-10.6p2.tar.gz"
  version "10.6p2"
  sha256 "9ae44872090cf2f06b3cf9ff147e7f16f309671340763ed2f99248398ae29d5b"
  license "SSH-OpenSSH"

  # Upstream portable master builds mldsa87-p384 (USE_MLDSA + WITH_OPENSSL).
  # There is no release tag yet, so HEAD is the only way to get it.
  head do
    url "https://github.com/openssh/openssh-portable.git", branch: "master"
    depends_on "autoconf" => :build
    depends_on "automake" => :build
  end

  depends_on "pkgconf" => :build
  depends_on "ldns"
  depends_on "libfido2"
  depends_on "openssl@4"

  uses_from_macos "mandoc" => :build
  uses_from_macos "lsof" => :test
  uses_from_macos "krb5"
  uses_from_macos "libedit"
  uses_from_macos "libxcrypt"

  on_linux do
    depends_on "linux-pam"
    depends_on "zlib-ng-compat"
  end

  resource "com.openssh.sshd.sb" do
    url "https://raw.githubusercontent.com/apple-oss-distributions/OpenSSH/OpenSSH-268.100.4/com.openssh.sshd.sb"
    sha256 "a273f86360ea5da3910cfa4c118be931d10904267605cdd4b2055ced3a829774"
  end

  def install
    # A git checkout lacks the generated configure script.
    system "autoreconf", "-fiv" if build.head?

    ENV.append "CPPFLAGS", "-D__APPLE_SANDBOX_NAMED_EXTERNAL__" if OS.mac?

    openssl_prefix = dep("openssl").opt_prefix
    args = %W[
      --sysconfdir=#{etc}/ssh
      --with-ldns
      --with-libedit
      --with-kerberos5
      --with-pam
      --with-ssl-dir=#{openssl_prefix}
      --with-security-key-builtin
    ]

    args << "--with-privsep-path=#{var}/lib/sshd" if OS.linux?

    system "./configure", *args, *std_configure_args
    system "make"
    ENV.deparallelize
    system "make", "install-nokeys"

    # Recreate slogin; upstream removed it but scripts may rely on it.
    bin.install_symlink bin/"ssh" => "slogin"

    buildpath.install resource("com.openssh.sshd.sb")
    (etc/"ssh").install "com.openssh.sshd.sb" => "org.openssh.sshd.sb"

    # Upstream HEAD may not embed the Cellar prefix; only rewrite when present.
    sshd_config = etc/"ssh/sshd_config"
    inreplace sshd_config, prefix, opt_prefix if sshd_config.read.include?(prefix)
  end

  post_install_steps do
    unless_path_exists "lib/openssh/host-keys-migrated-v1", base: :var do
      mkdir_p "lib/openssh/host-keys-backup", base: :var
      set_permissions "lib/openssh/host-keys-backup", "0700", base: :var, recursive: false
      %w[
        ssh_host_dsa_key ssh_host_ecdsa_key ssh_host_ed25519_key
        ssh_host_mldsa44_ed25519_key ssh_host_rsa_key
      ].each do |name|
        [name, "#{name}.pub"].each do |filename|
          if_path_exists "ssh/#{filename}", base: :etc do
            move "ssh/#{filename}", "lib/openssh/host-keys-backup",
                 source_base: :etc, target_base: :var, overwrite: false
          end
        end
      end
      touch "lib/openssh/host-keys-migrated-v1", base: :var
    end

    run "ssh-keygen", args: ["-A"], base: :bin
  end

  def caveats
    <<~EOS
      Default host keys in #{etc}/ssh are regenerated once to replace keys
      previously distributed in bottles. This also replaces locally generated keys.

      Previous host keys are backed up in:
        #{var}/lib/openssh/host-keys-backup
      Restore them only if you generated them yourself.

      Restart any running Homebrew sshd to use the new host keys.
      SSH clients may report changed host keys. Verify the new fingerprints
      before updating their known_hosts entries.
    EOS
  end

  test do
    assert_match "OpenSSH_", shell_output("#{bin}/ssh -V 2>&1")
  end
end
