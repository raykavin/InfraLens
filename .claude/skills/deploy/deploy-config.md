# Deploy configuration

Both images are built on the host (Docker is not available inside the dev
container). Each Dockerfile's build context is its own folder.

## Make targets

| Target | Runs | Variables |
| --- | --- | --- |
| `make back-build` | `docker build -f backend/Dockerfile --build-arg APP_NAME=$(PROJECT_NAME) -t $(PROJECT_NAME)-api:$(VERSION) backend/` | `PROJECT_NAME` (default `my-app`), `VERSION` (default `1.0.0`) |
| `make back-deploy` | `backend/scripts/sh/deploy.sh $(PROJECT_NAME)-api $(VERSION)` → `docker push <image>:<version>` | same |
| `make front-build-image` | `docker build -f frontend/Dockerfile --build-arg PROJECT_NAME=$(PROJECT_NAME) -t $(PROJECT_NAME)-web:$(VERSION) frontend/` | same; `VITE_API_BASE_URL` is **not** passed (see below) |

There is no `front-deploy` target: push the web image with
`docker push $(PROJECT_NAME)-web:$(VERSION)` (or a registry-prefixed tag).
`backend/scripts/sh/build.sh <image> <version>` is an equivalent standalone
backend build.

## Backend image (`backend/Dockerfile`)

- Build stage `golang:1.27-alpine3.23`, `CGO_ENABLED=1` (needed by the SQLite
  driver), entrypoint `cmd/api/main.go` (`GO_BUILD_ENTRYPOINT`), extra flags
  via `GO_BUILD_FLAGS`.
- Runtime stage `alpine:3.23`, non-root user `APP_NAME` (uid/gid 1001),
  timezone from `TZ`, logs in `/var/log/<APP_NAME>`.
- Starts `/usr/local/bin/<APP_NAME> -config <APP_HOME>/config.yml`: mount the
  real config file at `/<APP_NAME>/config.yml`; it is never baked into the
  image.
- `HEALTHCHECK` runs `scripts/sh/healthcheck.sh` (`wget` on
  `http://localhost:${HEALTH_SERVER_LISTEN_PORT:-3001}/healthz`), which
  matches `health_server_listen_port: 3001` in `configs/api.example.yml`.

## Frontend image (`frontend/Dockerfile`)

- Build stage `node:24-trixie-slim` (`NODE_BUILD_BASE_IMAGE`), pnpm through
  corepack, `pnpm install --frozen-lockfile`, `pnpm run build`.
- `VITE_API_BASE_URL` build argument, default `https://api.example.com`;
  it is compiled into the public bundle. Empty means same origin.
- Runtime stage `nginx:alpine` serving `dist/` on port 80, `HEALTHCHECK`
  with `curl -f http://localhost/`.

## Registry naming

`deploy.sh` pushes `<PROJECT_NAME>-api:<VERSION>` exactly as built, which
targets Docker Hub. To push elsewhere, tag first and push the tagged name:

```sh
docker tag my-app-api:1.2.0 registry.example.com/team/my-app-api:1.2.0
docker push registry.example.com/team/my-app-api:1.2.0
```

Don't put the registry into `PROJECT_NAME`: it is also the binary and user
name inside the backend image.

## Pre-flight checks

- [ ] `/validate all` passed for the commit being built; working tree clean.
- [ ] Every `COPY` source exists in its build context.
- [ ] **Frontend lockfile:** `frontend/pnpm-lock.yaml` is committed (the
      template ships none; the first `pnpm install` in the dev container
      creates it). Without it `--frozen-lockfile` fails. If the project uses
      npm, the Dockerfile must be adapted first (approval).
- [ ] **API origin:** decide the production `VITE_API_BASE_URL` and build
      with `docker build -f frontend/Dockerfile --build-arg
      VITE_API_BASE_URL=<origin or empty> ...`, since `make
      front-build-image` uses the Dockerfile's placeholder default.
- [ ] **No secrets in the build contexts** (known template issue): neither
      `backend/` nor `frontend/` has a `.dockerignore`, and the root one
      does not apply to them. `COPY . .` sends `backend/configs/*.yml` into
      the backend build stage and `frontend/.env*` files into the frontend
      build, where Vite reads `.env.local`/`.env.production*` and embeds
      their `VITE_*` values. Check that those files are absent or harmless,
      or add context `.dockerignore` files (requires approval: it changes the
      build).
- [ ] The version tag was never pushed before.
