# Bayline Composio bridge agent

A Mistral Agents SDK agent that binds the workspace's Composio connector
(`composio_9e86`) so Bayline development can reach 500+ SaaS toolkits through
one named agent (`bayline-composio-bridge`).

Validated locally with `uv run agents info` (connector loads, entrypoint resolves).

## Deploy (one-time, needs YOUR Mistral API key)

The sandbox has no Mistral API key, so the final deploy step runs on your machine:

```bash
pip install mistral-cli          # or: uv tool install mistral-cli
export MISTRAL_API_KEY="<key with Workflows access>"   # Developer/Contributor role
cd automation/composio-bridge
mistral agents deploy            # uses the committed Dockerfile; hardened by default
```

The agent uses connectors (on-behalf-of identity), so the deployment is hardened
by default — keep it that way.

## Use it

- Chat: `mistral agents chat bayline-composio-bridge`
- Code: `agents.Agent.load_from(agent_name="bayline-composio-bridge")`
- Vibe Code Web: https://chat.mistral.ai/managed-agents/bayline-composio-bridge

Ask it things like "search Composio for X" or "connect toolkit Y". Note:
Composio is SaaS automation — it has no Blender 3D-generation or AI-video
(Higgsfield/Seedance) toolkits.
