# InfraLens

Agentless monitoring for Linux servers. InfraLens connects to each host over
SSH and reads `/proc`, `df` and, when enabled, the Docker Engine API. It turns
those readings into health states, alerts, incidents and notifications. You
don't install anything on the monitored servers.

![Overview](docs/screenshots/overview.png)

> The screenshots show a demo fleet with mocked data: simulated SSH hosts
> answered the real collector, and the API, database and UI were the
> unchanged platform.

## Features

- **Agentless collection over SSH.** CPU, iowait, load, memory, swap,
  filesystems, inodes, disk I/O and network, without changing the remote
  SSH daemon.
- **Health states, alerts and incidents.** Thresholds with hysteresis and
  confirmation. Incidents open after consecutive failures and close after
  confirmed recovery.
- **Docker, read-only.** Container inventory, state, health checks and
  resource usage. InfraLens never starts, stops or execs into a container.
- **NOC wall.** Shows the most urgent servers first, in cards or a table,
  with a fullscreen mode that keeps the screen awake.
- **Notifications.** Rules send alert transitions to signed webhooks and to
  users' browsers through push, with retries, backoff and a storm guard per
  destination.
- **Settings in the UI.** Collection and alert parameters are set globally
  or per server and apply without a restart. Every change is audited.
- **SSO.** Sign-in uses OpenID Connect (BFF pattern: the browser only holds
  an HttpOnly session cookie). Three built-in profiles cover every route.
- **SSH key management.** Generate, import, install and rotate keys. Private
  keys are encrypted with a master key and are never returned.

## Repository layout

This repository ties the platform together with Git submodules:

| Path | Repository | Content |
| --- | --- | --- |
| `backend/` | [InfraLens-api](https://github.com/raykavin/InfraLens-api) | Go REST API with the built-in collector (hexagonal architecture, PostgreSQL) |
| `frontend/` | [InfraLens-web](https://github.com/raykavin/InfraLens-web) | React + TypeScript single-page application (Vite) |
| `deploy/` | [InfraLens-deploy](https://github.com/raykavin/InfraLens-deploy) | Docker Compose install for a server (PostgreSQL, API and web) |

The root also holds the dev container (`.devcontainer/`), the `Makefile`
that runs tasks for both sides, and the instructions for AI coding agents
(`AGENTS.md`, `CLAUDE.md`, `.claude/`).

```sh
git clone --recurse-submodules https://github.com/raykavin/InfraLens.git
# already cloned without submodules:
git submodule update --init --recursive
```

## Getting started

Open the repository in the dev container (VS Code, "Reopen in Container").
It provides Go, Node.js and a PostgreSQL service. Then:

```sh
make dev-local   # API + UI without SSO, local state in .dev/
```

The UI runs on <http://localhost:8080> and the API on port 3000. With no SSO
configured, every visitor is signed in as the built-in administrator. Use
that mode only for evaluation or for a single trusted operator.

Common tasks:

| Task | Command |
| --- | --- |
| API and UI (with your own config) | `make dev` |
| Tests, both sides | `make test` |
| Lint, both sides | `make lint` |
| Frontend type check / build | `make front-typecheck` · `make front-build` |
| Swagger docs | `make back-swagger` |

To install InfraLens on a server, see
[`deploy/docker/README.md`](https://github.com/raykavin/InfraLens-deploy/blob/main/docker/README.md).

## Screenshots

### Operations

| Overview (light theme) | NOC wall |
| --- | --- |
| ![Overview in the light theme](docs/screenshots/overview-light.png) | ![NOC wall with servers ordered by urgency](docs/screenshots/platform.png) |

| Platform health | Alerts |
| --- | --- |
| ![Health of the platform's own components](docs/screenshots/platform-health.png) | ![Open alerts](docs/screenshots/alerts.png) |

| Incidents | |
| --- | --- |
| ![Incidents](docs/screenshots/incidents.png) | |

### Servers

| Server list | Server summary |
| --- | --- |
| ![Server list](docs/screenshots/servers.png) | ![Server summary with gauges](docs/screenshots/server-detail.png) |

| Metrics over 24 hours | SSH credentials |
| --- | --- |
| ![CPU, memory, load and disk I/O over 24 hours](docs/screenshots/server-metrics.png) | ![SSH credentials](docs/screenshots/credentials.png) |

### Docker

| Containers | Container detail |
| --- | --- |
| ![Container list](docs/screenshots/containers.png) | ![Unhealthy container detail](docs/screenshots/container-detail.png) |

### Notifications and settings

| Rules | Deliveries |
| --- | --- |
| ![Notification rules](docs/screenshots/rules.png) | ![Delivery history](docs/screenshots/deliveries.png) |

| Webhooks | General settings |
| --- | --- |
| ![Webhooks](docs/screenshots/webhooks.png) | ![General settings](docs/screenshots/settings.png) |

## Security

- Private keys, webhook secrets and push tokens are encrypted with a master
  key that comes from the environment or a secret file, never from the
  database or the repository.
- Provider tokens never reach the browser or the logs. Sessions live in
  PostgreSQL.
- Outgoing webhook requests go through an SSRF-checked client: no
  redirects, and private networks only when you allow them explicitly.
- The collector doesn't depend on a user session or on the SSO being
  reachable.
