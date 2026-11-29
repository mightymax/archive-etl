FROM python:3.12-slim AS base

ARG VCS_REF=local
LABEL org.opencontainers.image.source="https://github.com/knaw-iisg/archive-etl"
LABEL org.opencontainers.image.revision=$VCS_REF

ENV PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1

WORKDIR /app
COPY pyproject.toml ./
COPY archive_etl ./archive_etl
COPY static ./static
# Editable install preserves the CLI's source-relative fixture paths.
RUN python -m pip install --no-cache-dir -e . \
    && mkdir /data && chown 10001:10001 /data

FROM base AS test
RUN python -m pip install --no-cache-dir -e ".[test]"
COPY tests ./tests
USER 10001:10001
RUN --network=none python -m pytest -q -p no:cacheprovider

FROM base AS runtime
USER 10001:10001
ENTRYPOINT ["python", "-m", "archive_etl.cli"]
CMD ["--help"]
