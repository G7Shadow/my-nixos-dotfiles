{ ... }: {
  # Single-node k3s on Beta (phase 1): bring up a local Kubernetes API without
  # migrating existing Podman/Caddy/Pi-hole services.
  flake.modules.nixos.k3s =
    { ... }:
    {
      services.k3s = {
        enable = true;
        role = "server";
        extraFlags = toString [
          "--write-kubeconfig-mode=0644"
          # Caddy owns 80/443 on Beta; k3s's bundled Traefik would conflict.
          "--disable=traefik"
          # Stable cluster node name (Kubernetes names are lowercase DNS labels).
          "--node-name=beta-01"
        ];
      };

      # Kubernetes API (useful from LAN/tailnet for kubectl/helm).
      networking.firewall.allowedTCPPorts = [ 6443 ];
    };
}
