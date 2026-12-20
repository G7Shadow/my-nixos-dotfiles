{ self, ... }: {
  # Vaultwarden (Bitwarden-compatible password manager) in rootless Podman,
  # following the same pattern as Pi-hole and Nextcloud: the container is
  # defined here, its data lives under ~/vaultwarden (persisted by
  # impermanence), and the admin token comes from a sops-managed env file.
  #
  # Hardened deliberately, since this holds credentials:
  #  - loopback-only publish, so Caddy is the only thing that can talk to it
  #  - read-only root filesystem, all capabilities dropped, no privilege
  #    escalation, memory and pid limits
  #  - pinned by tag *and* digest, so the same image bytes are used every
  #    start and a re-pushed tag cannot change what runs
  #  - signups, invitations, Send, emergency access and password hints off
  #  - admin token stored only as an argon2id hash; the plaintext lives in
  #    the sops key `vaultwarden_admin_token` for when /admin is needed
  flake.modules.nixos.vaultwarden =
    { config, ... }:
    let
      user = config.preferences.user.name;
      home = config.users.users.${user}.home;

      # Loopback only: Caddy is the single entry point, so neither the LAN nor
      # the tailnet can reach the container directly, and no firewall rule is
      # needed for it.
      port = 8222;

      # Inside the container it listens on an unprivileged port, which is what
      # lets --cap-drop=ALL below work without granting NET_BIND_SERVICE.
      containerPort = 8080;
    in
    {
      imports = [ self.modules.nixos.sops ];

      virtualisation.oci-containers.containers.vaultwarden = {
        # Tag *and* digest: the tag says what it is, the digest guarantees the
        # exact image. Update both together (podman pull, then read the digest
        # back with `podman image inspect --format '{{.Digest}}'`).
        image =
          "docker.io/vaultwarden/server:1.37.5-alpine"
          + "@sha256:bda2ee084beddcb179ca433a2c24a548205fef9d3807319e3d27aed02eeed3ce";

        ports = [ "127.0.0.1:${toString port}:${toString containerPort}/tcp" ];
        volumes = [ "${home}/vaultwarden:/data" ];

        environment = {
          TZ = config.time.timeZone;
          ROCKET_PORT = toString containerPort;

          # What clients are configured with; also the base of the links the
          # web vault generates. Change this together with the Caddy site.
          DOMAIN = "https://vaultwarden.omega";

          # Single-user instance: nobody can register from the login page or
          # be invited. To create an account without SMTP, set this to "true"
          # temporarily, register, then back to "false" and switch again
          # (there is no invite link to click when mail is disabled).
          SIGNUPS_ALLOWED = "false";
          INVITATIONS_ALLOWED = "false";

          # Features that widen the attack surface or depend on email, which
          # this host does not send.
          SENDS_ALLOWED = "false";
          EMERGENCY_ACCESS_ALLOWED = "false";

          # Hints leak information about the master password; keep them off.
          PASSWORD_HINTS_ALLOWED = "false";
          SHOW_PASSWORD_HINT = "false";

          # Server-side default KDF work factor for accounts created from now
          # on (the client stores its own setting, so existing accounts keep
          # theirs).
          PASSWORD_ITERATIONS = "1000000";

          # Tighter than the defaults (10 per 60s) for both the login form and
          # the admin panel.
          LOGIN_RATELIMIT_MAX_BURST = "5";
          LOGIN_RATELIMIT_SECONDS = "60";

          # Caddy sets X-Forwarded-For. The default header (X-Real-IP) is not
          # set by Caddy, so every client would appear as 127.0.0.1.
          IP_HEADER = "X-Forwarded-For";
        };

        # Contains ADMIN_TOKEN=$argon2id$..., decrypted by sops-nix at boot to
        # /run/secrets/vaultwarden-env owned by the rootless user. Only the
        # hash is in the environment, never the token itself.
        environmentFiles = [ config.sops.secrets."vaultwarden-env".path ];

        podman.user = user;
        autoStart = true;

        extraOptions = [
          # Nothing outside /data needs to be writable.
          "--read-only"
          "--tmpfs=/tmp:rw,noexec,nosuid,size=64m"

          # The process needs no capabilities at all, and must not be able to
          # gain any through setuid binaries.
          "--cap-drop=ALL"
          "--security-opt=no-new-privileges"

          # Bounds on resource use if it is ever compromised (it runs in the
          # tens of MB normally).
          "--pids-limit=200"
          "--memory=512m"

          # Healthcheck for Beszel/Podman status.
          "--health-cmd=/healthcheck.sh"
          "--health-interval=30s"
          "--health-timeout=10s"
          "--health-retries=3"
          "--health-start-period=30s"
        ];
      };

      sops.secrets."vaultwarden-env" = {
        key = "vaultwarden_env";
        owner = user;
        group = "users";

        # Changing the token restarts the container so /admin keeps working
        # instead of waiting for the next reboot.
        restartUnits = [ "podman-vaultwarden.service" ];
      };

      persistance.data.directories = [ "vaultwarden" ];

      # Podman does not create missing bind-mount sources. The container runs
      # as root inside its own user namespace, which maps to the host user,
      # so the data directory only has to be private to that user.
      #
      # The second rule drops a runtime config.json: the admin panel's Save
      # button writes one there, and Vaultwarden lets that file override the
      # environment variables set above. Configuration belongs in this module,
      # so any such file is discarded whenever tmpfiles runs.
      systemd.tmpfiles.rules = [
        "d ${home}/vaultwarden 0700 ${user} users -"
        "R ${home}/vaultwarden/config.json"
      ];
    };
}
