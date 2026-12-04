{
  mkPlugin,
  fakeHash,
  ...
}:
mkPlugin {
  name = "pi-durable-harness";
  scope = "harrarz";
  version = "0.1.0";
  #TODO Replace with the hash from the first `nix build`.
  hash = fakeHash;
  meta.description = "Crash recovery harness for Pi.";
}
