FROM registry.access.redhat.com/hi/go:latest-fips-builder@sha256:e7aac04242bff407464f1458ab77edf1ba582f07c6a6505fe7cd34556290da27 AS builder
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

FROM registry.access.redhat.com/hi/go:latest-fips@sha256:7d1a3ba53fcdae6bd780409158a12fac79ff504126b70d8ec920f9635d5df5e1

COPY --from=builder /workspace/quickstarts /usr/bin/quickstarts
COPY --from=builder /workspace/quickstarts-migrate /usr/bin/quickstarts-migrate
COPY --from=builder /workspace/spec/openapi.json /var/tmp/openapi.json
COPY --from=builder /workspace/docs /docs

ENV QUICKSTARTS_CONTENT_DIR=/docs

USER 1001


CMD ["quickstarts"]
EXPOSE 8000
