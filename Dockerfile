# Swift 6 on Linux. The process reads PORT and HOST from the environment (Fly sets PORT).
FROM swift:6.0 AS build
WORKDIR /src
COPY Packages/LoungeCore Packages/LoungeCore
COPY Server Server
WORKDIR /src/Server
RUN swift build -c release --product Run \
    && mkdir -p /out \
    && cp "$(swift build -c release --show-bin-path --product Run)/Run" /out/Run

FROM swift:6.0
RUN useradd --user-group --create-home --system --home-dir /app lounge
WORKDIR /app
COPY --from=build --chown=lounge:lounge /out/Run /app/Run
USER lounge
EXPOSE 8080
ENTRYPOINT ["/app/Run"]
CMD ["serve"]
