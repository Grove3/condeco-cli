# syntax=docker/dockerfile:1

# ---------------------------------------------------------------------------
# Stage 1: Build a self-contained, single-file linux-x64 binary from source.
# The SDK tag must match the project's TargetFramework (net10.0).
# ---------------------------------------------------------------------------
FROM mcr.microsoft.com/dotnet/sdk:10.0 AS build

WORKDIR /src

# Restore as a distinct, cacheable layer: only the solution + project files
# are copied first, so `dotnet restore` is re-run only when dependencies change.
COPY *.sln .
COPY condeco-cli/*.csproj condeco-cli/
COPY libCondeco/*.csproj libCondeco/
RUN dotnet restore condeco-cli/condeco-cli.csproj -r linux-x64

# Copy the rest of the source and publish.
COPY . .
RUN dotnet publish condeco-cli/condeco-cli.csproj \
        -c Release \
        -r linux-x64 \
        --self-contained true \
        --no-restore \
        -p:PublishSingleFile=true \
        -o /out \
    && mv /out/condeco-cli /out/condeco-cli-linux-x64 \
    && chmod +x /out/condeco-cli-linux-x64

# ---------------------------------------------------------------------------
# Stage 2: Runtime image.
# runtime-deps already bundles the native dependencies a self-contained .NET
# app needs (ca-certificates, ICU, libstdc++, etc.) — so HTTPS to Condeco and
# globalization work without hand-pinning package versions. We add cron/tzdata.
# ---------------------------------------------------------------------------
FROM mcr.microsoft.com/dotnet/runtime-deps:10.0 AS final

WORKDIR /app

# cron  -> scheduled autobook / check-in (see entrypoint.sh)
# tzdata -> lets TZ resolve to a real zoneinfo file
RUN apt-get update \
    && apt-get install -y --no-install-recommends cron tzdata \
    && rm -rf /var/lib/apt/lists/*

COPY --from=build /out/condeco-cli-linux-x64 .
COPY entrypoint.sh /app/entrypoint.sh
RUN chmod +x /app/entrypoint.sh

ENTRYPOINT ["/app/entrypoint.sh"]
