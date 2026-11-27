FROM hashicorp/terraform:1.17.2 AS terraform

FROM ghcr.io/runatlantis/atlantis:v0.50.0

COPY --from=terraform /bin/terraform /usr/local/bin/terraform
