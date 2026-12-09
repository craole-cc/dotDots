{__, ...}: let
  e = __.lists.enums;
  inherit (__.attrsets.access) attrNames;
  inherit (__.attrsets.predicates) hasAttrByPath;
  inherit (__.lists.access) length;
  inherit (__.lists.predicates) isList;

  /**
      Enum aggregator - provides flat access to all enums.

      # Access Patterns
  ```nix
      # Via namespace
      __.lists.enums.__.languages.values

      # Via root alias (recommended)
      enums.developmentLanguages.values
      enums.developmentLanguages.validator.check "rust"

      # Convenient list-only access
      __.devLanguagesList
  ```

      # Available Enums
      - Development: languages
      - GUI: bootLoaders, displayProtocols, displayManagers, desktopEnvironments, windowManagers, waylandSupport
      - Hardware: functionalities, cpuBrands, cpuPowerModes, gpuBrands
      - TUI: shells
      - User: roles, capabilities
  */
  enums = {
    inherit
      (e.gui)
      bootLoaders
      displayProtocols
      displayManagers
      desktopEnvironments
      windowManagers
      waylandSupport
      ;
    inherit (e.hardware) cpuBrands cpuPowerModes gpuBrands;
    inherit (e.tui) shells;
    developmentLanguages = e.development.languages;
    userRoles = e.user.roles;
    userCapabilities = e.user.capabilities;
    hostFunctionalities = e.hardware.functionalities;
  };
in
  enums
  // {
    __rootAliases = {inherit enums;};
    __tests = let
      inherit (__.debug.assertions) mkTest;
      inherit (__.debug.runners) runTests;
    in
      runTests {
        enums = {
          #? Test structure exists
          hasValues = mkTest {
            desired = true;
            outcome = hasAttrByPath ["developmentLanguages" "values"] enums;
          };
          hasValidator = mkTest {
            desired = true;
            outcome = hasAttrByPath ["developmentLanguages" "validator"] enums;
          };
          hasRootAlias = mkTest {
            desired = true;
            outcome = hasAttrByPath ["developmentLanguages"] enums;
          };

          #? Test actual functionality
          validatorWorks = mkTest {
            desired = true;
            outcome = enums.developmentLanguages.validator.check "rust";
          };
          valuesIsList = mkTest {
            desired = true;
            outcome = isList (enums.developmentLanguages.values or null);
          };

          #? Test multiple enums exist
          hasAllCategories = mkTest {
            desired = true;
            outcome =
              true
              && hasAttrByPath ["developmentLanguages"] enums
              && hasAttrByPath ["hostFunctionalities"] enums
              && hasAttrByPath ["userRoles"] enums
              && hasAttrByPath ["bootLoaders"] enums
              && hasAttrByPath ["shells"] enums;
          };

          # Test enum count
          hasExpectedEnumCount = mkTest {
            desired = 14;
            outcome = length (attrNames enums);
          };
        };
      };
  }
