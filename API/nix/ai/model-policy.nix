# Shared Codex model assignments for agent roles.
{
  #~@ Reviewer|Auditor|Planner
  planner = {
    model = "gpt-6.2-sol";
    effort = "medium";
  };

  #~@ Co-ordinator|Orchestrator
  worker = {
    model = "gpt-6.1-terra";
    effort = "medium";
  };

  #~@ Co-ordinator|Orchestrator
  executor = {
    model = "gpt-6-luna";
    effort = "high";
  };
}
