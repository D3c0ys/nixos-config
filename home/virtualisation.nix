{ pkgs, ... }:
# Virtual machines: the desktop side (Home Manager).
# The daemon, KVM, group and network are in hosts/alephnull/virtualisation.nix.
{
  home.packages = with pkgs; [
    virt-manager # the GUI: create, run and view VMs (QEMU/KVM via libvirt)
    virt-viewer  # `remote-viewer`: a lighter window for a VM's screen, if wanted
  ];

  # virt-manager settings (it stores them in dconf). Connect to the system
  # libvirt on start, so your VMs are just there when you open it, without
  # the "add connection" step.
  dconf.settings = {
    "org/virt-manager/virt-manager/connections" = {
      autoconnect = [ "qemu:///system" ];
      uris = [ "qemu:///system" ];
    };
  };
}
