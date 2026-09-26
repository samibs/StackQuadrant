# Copilot Instructions — SkillFoundry Integration

This project uses SkillFoundry via an MCP server. When the user asks you to forge, build, test, or run any SkillFoundry workflow, use the MCP tools. Do NOT try to run these as shell commands.

## Key MCP Tools

| User Says | MCP Tool | Description |
|-----------|----------|-------------|
| `/forge <prd>` | `sf_forge` | Full pipeline: validate, implement, test, audit |
| `/go <prd>` | `sf_go` | PRD-first orchestrator |
| `/prd "idea"` | `sf_prd` | Generate Product Requirements Document |
| `/review` | `sf_review` | Code review |
| `/architect` | `sf_architect` | Architecture design |
| `/tester` | `sf_tester` | Test generation |
| `/security` | `sf_security` | Security audit |

## Tool Agents

`sf_build`, `sf_run_tests`, `sf_typecheck`, `sf_lint`, `sf_git_status`, `sf_git_commit`,
`sf_check_deps`, `sf_check_env`, `sf_migrate`, `sf_verify`, `sf_verify_auth`,
`sf_security_scan`, `sf_lighthouse`, `sf_docker_build`, `sf_nginx_config`, `sf_assign_port`

All tools require `projectPath` (use workspace root). Workflow tools accept optional `args`.
If MCP server is down, tell the user: `pm2 start skillfoundry-mcp`
