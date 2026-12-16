{ config, ... }:
# Virtual machines: QEMU/KVM managed by libvirt (system side).
#
# This file is what has to be system-wide: the libvirt daemon, KVM access,
# your user's group, the VM network and the firewall. The GUI (virt-manager)
# and its settings are in home/virtualisation.nix (Home Manager).
#
# After the first rebuild, log out and back in once: joining the `libvirtd`
# group only takes effect in a new login session.
let
  libvirt = config.virtualisation.libvirtd.package;
in
{
  virtualisation.libvirtd = {
    enable = true; # libvirtd + QEMU with KVM acceleration (kvm-intel is loaded in hardware-configuration.nix)

    qemu = {
      # Run guests as an unprivileged user instead of root.
      runAsRoot = false;
      # Software TPM 2.0 for guests (Windows 11 requires one).
      # (UEFI firmware, OVMF, ships with QEMU itself now; nothing to enable.)
      swtpm.enable = true;
    };

    # Shut guests down cleanly when the laptop powers off, instead of
    # suspending their state to disk.
    onShutdown = "shutdown";
  };

  # Lets a guest take over a USB device plugged into the laptop (virt-manager:
  # Virtual Machine → Redirect USB device), through SPICE.
  virtualisation.spiceUSBRedirection.enable = true;

  # Manage VMs without sudo: the `libvirtd` group may talk to the system
  # libvirt (qemu:///system), the connection virt-manager uses.
  users.users.gene.extraGroups = [ "libvirtd" "vboxusers" ];

  # virt-manager keeps its settings in dconf (see home/virtualisation.nix).
  programs.dconf.enable = true;

  # ------------------I enabled this for 42 proj---------------
  virtualisation.virtualbox.host.enable = true;
  # counted the vboxusers group above
  boot.kernelParams = [ "kvm.enable_virt_at_load=0" ];
  # -----------------------------------------------------------

  # The "default" NAT network (bridge virbr0, 192.168.122.0/24) that new VMs
  # get internet through. libvirt doesn't start it by itself on NixOS, and the
  # usual `virsh net-autostart default` is a one-off manual step, so this
  # does it on every boot: define it if missing, mark it autostart, start it.
  # Safe to run again and again.
  systemd.services.libvirt-default-network = {
    description = "libvirt default NAT network (virbr0)";
    after = [ "libvirtd.service" ];
    requires = [ "libvirtd.service" ];
    wantedBy = [ "multi-user.target" ];
    path = [ libvirt ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      virsh --connect qemu:///system net-info default >/dev/null 2>&1 \
        || virsh --connect qemu:///system net-define ${libvirt}/var/lib/libvirt/qemu/networks/default.xml
      virsh --connect qemu:///system net-autostart default
      virsh --connect qemu:///system net-info default | grep -q '^Active:.*yes' \
        || virsh --connect qemu:///system net-start default
    '';
  };

  # Let guests reach the host's DHCP and DNS (dnsmasq on virbr0) through the
  # NixOS firewall. Only the VM bridge is trusted, not your real network.
  networking.firewall.trustedInterfaces = [ "virbr0" ];
}
