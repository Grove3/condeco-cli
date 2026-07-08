# Stage 1: Build the application
FROM mcr.microsoft.com/dotnet/sdk:8.0 AS build

WORKDIR /app

# Copy csproj and restore as distinct layers
COPY *.sln .
COPY condeco-cli/*.csproj condeco-cli/
COPY libCondeco/*.csproj libCondeco/
RUN dotnet restore

# Copy everything else and build
COPY . .
# Build for linux-x64
RUN dotnet publish condeco-cli/condeco-cli.csproj -c Release -o out -r linux-x64 --self-contained true /p:PublishSingleFile=true

# Rename the output file to match your desired name
RUN mv /app/out/condeco-cli /app/out/condeco-cli-linux-x64
RUN chmod +x /app/out/condeco-cli-linux-x64

# Stage 2: Run the application
FROM debian:12-slim AS final

WORKDIR /app

COPY --from=build /app/out/condeco-cli-linux-x64 .
# COPY --from=build /app/condeco-cli-linux-x64-bak .
COPY entrypoint.sh /app/entrypoint.sh

RUN chmod +x /app/entrypoint.sh

# Install cron
RUN apt-get update && apt-get install -y \
    cron \
    tzdata \
    libicu72 \
    && rm -rf /var/lib/apt/lists/*

RUN touch cron.log

ENTRYPOINT ["/app/entrypoint.sh"]
