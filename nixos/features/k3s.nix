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
          # Root-only: kubeconfig can contain cluster-admin credentials.
          "--write-kubeconfig-mode=0600"
          # Caddy owns 80/443 on Beta; k3s's bundled Traefik would conflict.
          "--disable=traefik"
          # Stable cluster node name (Kubernetes names are lowercase DNS labels).
          "--node-name=beta-01"
        ];
      };

      # Kubernetes API for kubectl/helm from LAN or the NetBird tailnet.
      # Exposed on all interfaces; restrict this further if remote API access
      # is narrowed to a specific interface.
      networking.firewall.allowedTCPPorts = [ 6443 ];
    };
}
