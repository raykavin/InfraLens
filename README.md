# InfraLens

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/logo-dark.svg">
  <img src="docs/images/logo.svg" alt="InfraLens logo" width="420">
</picture>

[Getting started](#getting-started) | [Screenshots](#screenshots) | [Server install](https://github.com/raykavin/InfraLens-deploy#readme) | [API](https://github.com/raykavin/InfraLens-api) | [Web UI](https://github.com/raykavin/InfraLens-web)

[![Go](https://img.shields.io/badge/Go-1.27-00ADD8?logo=go&logoColor=white)](https://github.com/raykavin/InfraLens-api/blob/main/go.mod)
[![React](https://img.shields.io/badge/React-19-61DAFB?logo=react&logoColor=black)](https://github.com/raykavin/InfraLens-web/blob/main/package.json)
[![TypeScript](https://img.shields.io/badge/TypeScript-6-3178C6?logo=typescript&logoColor=white)](https://github.com/raykavin/InfraLens-web/blob/main/package.json)
[![Vite](https://img.shields.io/badge/Vite-8-646CFF?logo=vite&logoColor=white)](https://github.com/raykavin/InfraLens-web/blob/main/package.json)
[![Tailwind CSS](https://img.shields.io/badge/Tailwind_CSS-4-06B6D4?logo=tailwindcss&logoColor=white)](https://github.com/raykavin/InfraLens-web/blob/main/package.json)
[![PostgreSQL](https://img.shields.io/badge/PostgreSQL-18-4169E1?logo=postgresql&logoColor=white)](https://github.com/raykavin/InfraLens-api/tree/main/migrations)
[![Docker](https://img.shields.io/badge/Docker-Compose-2496ED?logo=docker&logoColor=white)](https://github.com/raykavin/InfraLens-deploy)
[![SSH](https://img.shields.io/badge/SSH-agentless-4D4D4D?logo=openssh&logoColor=white)](https://github.com/raykavin/InfraLens-api/tree/main/internal/adapter/outbound/sshclient)
[![Sign-in](https://img.shields.io/badge/Sign--in-local_accounts-F78C40)](https://github.com/raykavin/InfraLens-api/tree/main/internal/usecase/auth)

Agentless monitoring for **Linux servers** over **SSH**. InfraLens connects to
each host and reads `/proc`, `df` and, when enabled, the **Docker Engine API**.
It turns those readings into health states, alerts, incidents and
notifications. You don't install anything on the monitored servers.

- a **Go API** with a built-in collector, alerts, incidents and a
  notification pipeline (webhooks and browser push);
- a **React web UI** with a NOC wall, 24-hour history and settings that
  apply without a restart;
- sign-in with **local accounts** (username and password), managed by the
  administrators in the UI. All the state lives in **PostgreSQL**.

![Overview: servers, open alerts, containers, the servers that need attention and the resources under the most pressure](docs/screenshots/overview.png)

> [!NOTE]
> The application is only in Brazilian Portuguese for now: the web UI and its
> messages have no English version yet.

> [!TIP]
> The screenshots show a demo fleet with mocked data: simulated SSH hosts
> answered the real collector, and the API, database and UI were the
> unchanged platform.

## Features

- **Agentless collection over SSH.** CPU, iowait, load, memory, swap,
  filesystems, inodes, disk I/O and network, without changing the remote
  SSH daemon. A new connection per collection, or one persistent connection
  per server for intervals down to 5 seconds.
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
- **Local accounts.** Users sign in with a username and password (argon2id
  hashes; repeated wrong passwords lock the account for a while); the
  browser only holds an HttpOnly session cookie. Each account has one of
  three built-in profiles, which cover every route. The first access creates
  the administrator, who manages the other accounts in Acessos.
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
make dev-local   # API + UI, local state in .dev/
```

The UI runs on <http://localhost:8080> and the API on port 3000. The first
access creates the administrator account: whoever opens the UI first
chooses its username and password, so do it before others can reach it.

Common tasks:

| Task | Command |
| --- | --- |
| API and UI (with your own config) | `make dev` |
| Tests, both sides | `make test` |
| Lint, both sides | `make lint` |
| Frontend type check / build | `make front-typecheck` · `make front-build` |
| Swagger docs | `make back-swagger` |

To install InfraLens on a server, see
[`deploy/README.md`](https://github.com/raykavin/InfraLens-deploy#readme).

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
- Passwords are stored only as argon2id hashes and never returned or
  logged. Sessions live in PostgreSQL.
- Outgoing webhook requests go through an SSRF-checked client: no
  redirects, and private networks only when you allow them explicitly.
- The collector doesn't depend on a user session.
