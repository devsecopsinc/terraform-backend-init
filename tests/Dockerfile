FROM hashicorp/terraform:1.17.3 AS terraform
# The last Terraform minor release with its own backend endpoint options, and no native S3 locking
FROM hashicorp/terraform:1.5.7 AS terraform-old

# 2023-minimal
FROM public.ecr.aws/amazonlinux/amazonlinux@sha256:115cd96018a95d1e173735e9f947986b0fe2bd6015e4e3f6e9dea9130f303c65
RUN microdnf install -y awscli-2 diffutils findutils git jq tar && microdnf clean all
ARG EMULATOR_VERSION=1.0.1332
RUN curl -fsSL -o /tmp/emulator.rpm "https://downloads.aws.com/aws-emulator/packages/aws-emulator/LTS/aws-emulator-$EMULATOR_VERSION-1-$(uname -m).rpm" \
  && rpm -i /tmp/emulator.rpm && rm /tmp/emulator.rpm
COPY --from=terraform /bin/terraform /usr/local/bin/terraform
COPY --from=terraform-old /bin/terraform /opt/terraform-old/terraform
# Terraform looks for providers here before the registry
COPY example/main.tf /tmp/example/
RUN terraform -chdir=/tmp/example providers mirror /usr/share/terraform/plugins
ENTRYPOINT ["bash"]
