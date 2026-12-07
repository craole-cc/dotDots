{__, ...} @ args:
__.attrsets.aggregation.mkShellFragments {
  dirs = [
    ./environment
    ./packages/tools
    ./middleware
    ./packages/scripts
    ./hooks
  ];
  args = args // {env = args.env or {};};
}
