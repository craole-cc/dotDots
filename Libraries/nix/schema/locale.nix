{__, ...}: let
  inherit (__.attrsets.aggregation) recursiveUpdate;
  inherit (__.lists.predicates) elem;

  __exports = {
    internal = {inherit defaults mkLocale;};
    external = {
      defaultLocale = defaults;
      mkSchemaLocale = mkLocale;
    };
  };

  defaults = {
    city = "Mandeville, Jamaica";
    timeZone = "America/Jamaica";
    defaultLocale = "en_US.UTF-8";
    locator = "geoclue2";
    latitude = 18.015;
    longitude = -77.49;
    dualBootWindows = false;
  };

  mkLocale = {
    host,
    user ? {},
  }: let
    merged = recursiveUpdate (host.locale or {}) (user.locale or {});
    fun = host.functionalities or [];
  in
    defaults // merged // {dualBootWindows = elem "dualboot-windows" fun;};
in
  __exports.internal // {__rootAliases = __exports.external;}
