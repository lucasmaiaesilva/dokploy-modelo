ARG IMAGEM_BUILD=alpine:3.23
ARG IMAGEM_RUNTIME=python:3.13-alpine
FROM ${IMAGEM_BUILD} AS pagina

ARG BUILD_COMMIT
ENV BUILD_COMMIT=${BUILD_COMMIT}
COPY index.html /tmp/index.html

# O contexto do Dokploy é um clone local. Use o HEAD desse clone.
RUN --mount=type=bind,target=/repo \
    set -eu; \
    commit="$BUILD_COMMIT"; \
    if [ -z "$commit" ] && [ -f /repo/.git/HEAD ]; then \
        IFS= read -r head < /repo/.git/HEAD; \
        case "$head" in \
            'ref: refs/heads/'*) \
                ref="${head#ref: }"; \
                if [ -f "/repo/.git/$ref" ]; then \
                    IFS= read -r commit < "/repo/.git/$ref"; \
                elif [ -f /repo/.git/packed-refs ]; then \
                    while IFS=' ' read -r hash nome; do \
                        if [ "$nome" = "$ref" ]; then \
                            commit="$hash"; \
                            break; \
                        fi; \
                    done < /repo/.git/packed-refs; \
                fi ;; \
            *) commit="$head" ;; \
        esac; \
    fi; \
    commit="${commit:-local-sem-commit}"; \
    case "$commit" in *[!a-zA-Z0-9-]*) exit 1 ;; esac; \
    mkdir -p /site; \
    sed "s/@BUILD_COMMIT@/$commit/" /tmp/index.html > /site/index.html

FROM ${IMAGEM_RUNTIME}
ENV PORT=8080
WORKDIR /site
COPY --from=pagina /site/index.html .
USER 65534:65534
EXPOSE 8080
HEALTHCHECK --interval=10s --timeout=3s --start-period=5s \
    CMD python3 -c 'import os, urllib.request; urllib.request.urlopen("http://127.0.0.1:" + os.environ["PORT"] + "/index.html", timeout=2).close()'
ENTRYPOINT ["sh", "-c", "exec python3 -m http.server \"$PORT\" --directory /site"]
