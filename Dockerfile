# ---------- Stage 1: build ----------
# This stage has the whole Go toolchain. It is only used to compile; it is not shipped.
# Keep this version in line with the "go" line in your go.mod.
FROM golang:1.26 AS builder

WORKDIR /src

# Copy ONLY the dependency files first and download dependencies.
# Docker caches each step: as long as go.mod/go.sum don't change,
# this slow step is skipped on later builds.
COPY go.mod go.sum ./
RUN go mod download

# Now copy the rest of the source code (changes often, so it comes after).
COPY . .

# CGO_ENABLED=0 produces a fully static binary with no system library dependencies,
# so it runs on a tiny Alpine image that has no glibc.
RUN CGO_ENABLED=0 go build -o /out/api ./cmd/api

# ---------- Stage 2: run ----------
# A tiny image (a few MB). Nothing from stage 1 is here except what we copy in.
FROM alpine:3

# Don't run as root inside the container.
RUN adduser -D -u 10001 app

COPY --from=builder /out/api /usr/local/bin/api

USER app
EXPOSE 8080

HEALTHCHECK --interval=10s --timeout=3s --start-period=5s --retries=3 \
  CMD wget -q -O /dev/null http://127.0.0.1:8080/healthz || exit 1

ENTRYPOINT ["api"]