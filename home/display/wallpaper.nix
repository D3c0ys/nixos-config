{ lib, ... }:
# Wallpapers, declaratively: every image in ./wallpapers (next to this file)
# goes into the Nix store, and their paths are listed in
# ~/.local/share/wallpapers.json, which the Quickshell wallpaper picker reads.
#
# To add one: drop the image into home/display/wallpapers/, `git add` it
# (flakes only see files git knows about), and rebuild.
let
  dir = ./wallpapers;

  imageExtensions = [ ".png" ".jpg" ".jpeg" ".webp" ".gif" ".bmp" ];
  isImage = name: type:
    type == "regular" && lib.any (ext: lib.hasSuffix ext (lib.toLower name)) imageExtensions;

  # File names, sorted, or none if the folder doesn't exist yet.
  names =
    if builtins.pathExists dir
    then lib.sort lib.lessThan (lib.attrNames (lib.filterAttrs isImage (builtins.readDir dir)))
    else [ ];

  # "${dir}" copies the whole folder into the store once; each wallpaper's
  # path is inside that copy, e.g. /nix/store/…-wallpapers/foo.png.
  wallpapers = map (name: "${dir}/${name}") names;
in
{
  xdg.dataFile."wallpapers.json".text = builtins.toJSON wallpapers;
}
