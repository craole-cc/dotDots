{
  mkPlugin,
  fakeHash,
  ...
}:
mkPlugin {
  name = "remote-pi";
  version = "0.7.0";
  #TODO Replace with the hash from the first `nix build`.
  hash = fakeHash;
  meta.description = "Mobile remote access for Pi through a relay.";
}
