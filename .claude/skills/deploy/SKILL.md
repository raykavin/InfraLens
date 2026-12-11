---
name: deploy
description: Builds and pushes the production Docker images of this project (backend API and frontend web) with the make targets, after validation and pre-flight checks. Use only when the user explicitly asks to build or publish the production images.
disable-model-invocation: true
argument-hint: "[api|web|both] [version, e.g. 1.2.0]"
---

# Build and publish the production images

Request: $ARGUMENTS

Image details, variables and known issues: [deploy-config.md](deploy-config.md).

## Steps

1. **Environment.** Docker is required and is not available inside the dev
   container. If `docker version` fails, stop and give the user the exact
   commands to run on the host.
2. **Scope and version.** Images (`api`, `web` or both) and version from the
   request above; ask for whatever is missing. Never reuse a tag that was
   already pushed.
3. **Validation.** Run `/validate` for the side(s) being built (`all` for
   both); stop on any failure.
4. **Pre-flight.** Check every item under "Pre-flight checks" in
   `deploy-config.md` that applies; stop and report if one fails. For the
   web image, confirm the production `VITE_API_BASE_URL` with the user.
5. **Build.** API: `make back-build VERSION=<version> PROJECT_NAME=<name>`.
   Web: `docker build -f frontend/Dockerfile --build-arg PROJECT_NAME=<name>
   --build-arg VITE_API_BASE_URL=<origin> -t <name>-web:<version> frontend/`
   (or `make front-build-image` when the default origin is intended). Each
   build asks for permission. Report the resulting tags.
6. **Push.** Confirm the target registry and tags with the user, tag the
   images for the registry if needed, then `make back-deploy
   VERSION=<version> PROJECT_NAME=<name>` / `docker push <registry>/<image>:<version>`.
7. **Report.** Image references, digests (`docker inspect --format
   '{{index .RepoDigests 0}}'`), validation results, and anything skipped.

Never change the production Dockerfiles, nginx configuration, scripts or
pipeline as part of a deploy without approval (`AGENTS.md`).
