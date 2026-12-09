{__ ? (import ../../.. {}).libraries.default}: let
  inherit (__) lib;
  inherit (__.attrsets.access) attrNames;
  inherit (__.attrsets.construction) listToAttrs;
  inherit (__.attrsets.transformation) mapAttrsToList;
  inherit (__.lists.access) elemAt head length;
  inherit (__.lists.construction) concatLists;
  inherit (__.lists.transformation) imap0;
  inherit (__.strings.construction) concatStringsSep splitString toJSON;
  inherit (__.strings.predicates) hasInfix;

  # Keys, modifiers and package order come from the actual API declaration.
  user = import ../../../API/nix/users/craole;
  declared = (__.schema.io.normalizeKeyboard user.interface.keyboard).bindings;
  keyboard = __.schema.io.mkKeyboard {
    host = {};
    inherit user;
  };
  apps = __.schema.applications.mkApplications {
    host = {};
    inherit user;
  };
  lua = import ../../../Modules/nix/home/interface/manager/hyprland/applications.nix {
    inherit apps __;
    inherit (keyboard) scratchpads;
  };
  # Check each keyboard category against its own declared package group.
  groups = {
    editor = {
      workspace = "editor";
      packages = apps.editor;
    };
    ide = {
      workspace = "ide";
      packages = apps.ide;
    };
    agent = {
      workspace = "ai";
      packages = apps.ai-agent;
    };
  };
  ranks = ["primary" "secondary" "tertiary"];
  primaryTerminal = head apps.terminal;
  terminalHost.interface.windowManager = "hyprland";
  terminalLua = terminals: let
    requested = user // {packages = user.packages // {terminal = terminals;};};
    interface = __.schema.ui.mkUI {
      host = terminalHost;
      user = requested;
    };
    keyboard = __.modules.home.control.mkKeyboard {
      host = terminalHost;
      user = requested // {inherit interface;};
    };
  in
    import ../../../Modules/nix/home/interface/manager/hyprland/bindings.nix {
      inherit keyboard __;
    };
  terminalChord = binding: concatStringsSep " + " ((splitString " " binding.mod) ++ [binding.key]);
  terminalChecks = listToAttrs (imap0 (index: binding: {
      name = "testTerminalOpen${toString (index + 1)}";
      value = {
        expr = hasInfix ''hl.bind(${toJSON (terminalChord binding)}, hl.dsp.exec_cmd(${toJSON (elemAt apps.terminal index).command})'' (terminalLua user.packages.terminal);
        expected = true;
      };
    })
    declared.terminalOpen);
  checks = listToAttrs (concatLists (mapAttrsToList (group: spec:
    concatLists (imap0 (index: binding: let
        suffix =
          if index < length ranks
          then elemAt ranks index
          else toString (index + 1);
        workspace = "${spec.workspace}-${suffix}";
        chord = concatStringsSep " + " ((splitString " " binding.mod) ++ [binding.key]);
        entry =
          if index < length spec.packages
          then elemAt spec.packages index
          else null;
        command =
          if entry == null
          then null
          else entry.launch.scratchpad or entry.command;
        wrapped =
          if entry == null
          then null
          else if entry.needsTerminal
          then "${primaryTerminal.command} ${primaryTerminal.wrap.execFlag or "-e"} ${command}"
          else command;
      in [
        {
          name = "test${group}Chord${toString (index + 1)}";
          value = {
            expr = hasInfix ''hl.bind(${toJSON chord}, hl.dsp.workspace.toggle_special(${toJSON workspace})'' lua;
            expected = entry != null;
          };
        }
        {
          name = "test${group}Selection${toString (index + 1)}";
          value = {
            expr = hasInfix ''workspace = ${toJSON "special:${workspace}"}, on_created_empty = ${toJSON wrapped}'' lua;
            expected = entry != null;
          };
        }
      ])
      declared.${group}))
  groups));
  tests =
    checks
    // terminalChecks
    // {
      testGhosttyQuickTerminalUsesSharedBinding = {
        expr = __.lists.predicates.elem "global:shift+f12=toggle_quick_terminal" ((import ../../../Modules/nix/home/terminal/core/ghostty/input.nix {
          inherit __;
          keyboard.bindings.ghosttyQuickTerminal = {
            mod = "SHIFT";
            key = "F12";
          };
        }).keybind);
        expected = true;
      };
      testGhosttyQuickTerminalDisabled = {
        expr = __.lists.predicates.any (binding: hasInfix "toggle_quick_terminal" binding) ((import ../../../Modules/nix/home/terminal/core/ghostty/input.nix {
          inherit __;
          keyboard.bindings.ghosttyQuickTerminal = {
            mod = "ALT";
            key = "grave";
            enable = false;
          };
        }).keybind);
        expected = false;
      };
      testHyprlandDoesNotReserveGhosttyShortcut = {
        expr = hasInfix ''hl.dsp.global("com.mitchellh.ghostty:ALT+grave")'' (terminalLua user.packages.terminal);
        expected = false;
      };
      testTerminalOpenMissingSecondaryIsOmitted = {
        expr = hasInfix ''hl.bind(${toJSON (terminalChord (elemAt declared.terminalOpen 1))},'' (terminalLua [(head user.packages.terminal)]);
        expected = false;
      };
      testLegacyVisualUsesGuiSelection = {
        expr =
          (import ../../../Modules/nix/home/interface/manager/hyprland/settings/core.nix {
            inherit apps;
            keyboard.mod = keyboard.modifier;
          })."$VISUAL";
        expected = (head apps.ide).command;
      };
    };
in {
  total = length (attrNames tests);
  failures = lib.runTests tests;
}
