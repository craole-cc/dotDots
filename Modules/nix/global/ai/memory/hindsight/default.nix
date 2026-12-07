{__, ...} @ args:
__.attrsets.aggregation.mkShellFragments {
  dirs = [
    ./environment
    ./packages
    ./hooks
  ];
  args = args // {env = args.env or {};};
}
