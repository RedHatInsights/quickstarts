FROM registry.access.redhat.com/hi/go:latest-fips-builder@sha256:7b3cbc98f4c75f1c55f63e947fbbf43cb42ec9fae1db40d7adc2119c7a89195c AS builder
USER 0
WORKDIR /workspace
COPY go.mod go.mod
COPY go.sum go.sum
COPY Makefile Makefile
COPY oapi-codegen.yaml oapi-codegen.yaml
COPY main.go main.go
COPY spec spec
COPY pkg pkg
COPY cmd cmd
COPY config config
COPY docs docs
ENV GO111MODULE=on
ENV GOTOOLCHAIN=local
RUN make generate
RUN make validate-api
RUN make openapi-json
RUN make validate
RUN make test
RUN CGO_ENABLED=1 go build -buildvcs=false -o /workspace/quickstarts

# Build the migration binary.
RUN CGO_ENABLED=1 go build -o /workspace/quickstarts-migrate cmd/migrate/migrate.go

FROM registry.access.redhat.com/hi/go:latest-fips@sha256:63fce3167608bd89f010d081244e98560794c531ba1bd26967d2d6f9af6e5bbf

COPY --from=builder /workspace/quickstarts /usr/bin/quickstarts
COPY --from=builder /workspace/quickstarts-migrate /usr/bin/quickstarts-migrate
COPY --from=builder /workspace/spec/openapi.json /var/tmp/openapi.json
COPY --from=builder /workspace/docs /docs

ENV QUICKSTARTS_CONTENT_DIR=/docs

USER 1001


CMD ["quickstarts"]
EXPOSE 8000
