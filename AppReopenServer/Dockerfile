FROM golang:1.22-alpine AS builder

WORKDIR /app
RUN apk add --no-cache git

COPY go.mod go.sum ./
RUN go mod download

COPY . .
RUN CGO_ENABLED=0 GOOS=linux go build -o /license-server ./cmd/server
RUN CGO_ENABLED=0 GOOS=linux go build -o /generate-code ./cmd/generate-code

FROM alpine:3.20

WORKDIR /app
RUN apk add --no-cache ca-certificates

COPY --from=builder /license-server /app/license-server
COPY --from=builder /generate-code /app/generate-code
COPY keys ./keys

RUN mkdir -p data

ENV PORT=8787
EXPOSE 8787

CMD ["/app/license-server"]
