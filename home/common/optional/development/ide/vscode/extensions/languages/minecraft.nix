{pkgs, ...}: {
  userSettings = {
    "[snbt]" = {
      "editor.defaultFormatter" = "Tnze.snbt";
    };
  };

  extensions = with pkgs.vscode-marketplace; [
    tnze.snbt # highlights SNBT, Minecraft's text form of its NBT data
    spgoding.datapack-language-server # Datapack Helper Plus by Spyglass: command completion and diagnostics
    chencmd.mc-datapack-utility # datapack utility features
    hujohner.mc-datapack # datapack creation helper
    exatom.better-datapack # datapack quality-of-life tweaks
    minecraftcommands.syntax-mcfunction # .mcfunction highlighting, required by Spyglass
    misodee.vscode-nbt # viewer for .litematic, .nbt and .dat files
  ];
}
