{ inputs, ... }: {
  imports = [
    inputs.flake-parts.flakeModules.modules
    inputs.wrapper-modules.flakeModules.wrappers
  ];

  config.systems = [
    "x86_64-linux"
  ];
}
